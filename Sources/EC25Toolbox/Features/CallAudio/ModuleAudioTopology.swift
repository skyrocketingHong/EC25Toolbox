import Foundation

/// Compatibility with observed numeric UID tails. CoreAudio UIDs are opaque;
/// use registry evidence first, and never infer stream direction from a UID.
struct USBAudioIdentity: Equatable, Sendable {
    var vid: UInt32
    var pid: UInt32
    var location: UInt32
    var interface: UInt32?

    var parentKey: USBAudioParentKey {
        USBAudioParentKey(vid: vid, pid: pid, location: location)
    }

    static func parse(uid: String) -> USBAudioIdentity? {
        guard let fields = fields(uid: uid) else { return nil }
        let tail = fields.dropFirst(2)
        // Two numeric fields can be a serial and an interface, and do not
        // establish a physical location even in the legacy VID/PID format.
        guard (3...4).contains(tail.count) else { return nil }
        let numbers = tail.compactMap(parseNumber)
        guard numbers.count == tail.count,
              (1...UInt32(UInt16.max)).contains(numbers[0]),
              (1...UInt32(UInt16.max)).contains(numbers[1]) else { return nil }
        return USBAudioIdentity(
            vid: numbers[0],
            pid: numbers[1],
            location: numbers[2],
            interface: numbers.count > 3 ? numbers[3] : nil
        )
    }

    static func serialAndInterface(uid: String) -> (serial: String, interface: UInt32)? {
        guard let fields = fields(uid: uid), fields.count == 4, !fields[2].isEmpty,
              let number = UInt8(fields[3]) else { return nil }
        return (String(fields[2]), UInt32(number))
    }

    private static func fields(uid: String) -> [Substring]? {
        let fields = uid.split(separator: ":", omittingEmptySubsequences: false)
        guard fields.first == "AppleUSBAudioEngine" else { return nil }
        return Array(fields.dropFirst())
    }

    private static func parseNumber(_ text: Substring) -> UInt32? {
        if text.hasPrefix("0x") || text.hasPrefix("0X") {
            return UInt32(text.dropFirst(2), radix: 16)
        }
        return UInt32(text, radix: 10)
    }
}

/// Identity of one USB attachment when its location is known.
struct USBAudioParentKey: Equatable, Hashable, Sendable {
    var vid: UInt32
    var pid: UInt32
    var location: UInt32?

    var isSupportedModem: Bool {
        ModuleUSBIdentity(vendorID: Int(vid), productID: Int(pid)) != nil
    }
}

enum ModuleTopologyEvidence: Equatable, Sendable {
    case override
    case usbParentIdentity
    case nameScoreFallback

    var localizationKey: String {
        switch self {
        case .override: "callaudio.topology.override"
        case .usbParentIdentity: "callaudio.topology.usb_parent"
        case .nameScoreFallback: "callaudio.topology.name_fallback"
        }
    }
}

enum ModuleAudioDiscoveryIssue: Equatable, Sendable {
    case missingInput
    case missingOutput
    case ambiguous

    var localizationKey: String {
        switch self {
        case .missingInput: "callaudio.discovery.missing_input"
        case .missingOutput: "callaudio.discovery.missing_output"
        case .ambiguous: "callaudio.discovery.ambiguous"
        }
    }
}

enum ModuleAudioTopology {
    struct Resolution {
        var captureDevice: AudioDeviceSummary?
        var playbackDevice: AudioDeviceSummary?
        var candidates: [AudioDeviceSummary] = []
        var evidence: ModuleTopologyEvidence?
        var issue: ModuleAudioDiscoveryIssue?
        var moduleUIDs: Set<String> = []
    }

    /// Registry entries stay distinct even if their physical location is absent.
    private enum Parent: Equatable {
        case registry(Int)
        case legacy(USBAudioParentKey)

        func key(in registry: [USBAudioRegistryParent]) -> USBAudioParentKey {
            switch self {
            case .registry(let index): registry[index].key
            case .legacy(let key): key
            }
        }
    }

    private struct Endpoint {
        var device: AudioDeviceSummary
        var parents: [Parent]
    }

    static func resolve(
        devices: [AudioDeviceSummary],
        overrideUID: String?,
        registryParents: [USBAudioRegistryParent] = [],
        modem: USBModemDescriptor? = nil
    ) -> Resolution {
        let endpoints = devices
            .filter { $0.isUSB && ($0.hasInput || $0.hasOutput) }
            .sorted { $0.uid < $1.uid }
            .map { Endpoint(device: $0, parents: parents(of: $0.uid, in: registryParents)) }
        let identified = endpoints.filter { endpoint in
            endpoint.parents.contains { $0.key(in: registryParents).isSupportedModem }
        }
        let unverified = endpoints.filter {
            $0.parents.isEmpty && ModuleAudioMatcher.score($0.device) != nil
        }.map(\.device)

        var result: Resolution
        if let modem {
            let targetParents = parents(of: modem, in: registryParents)
            if targetParents.count == 1, let parent = targetParents.first {
                result = resolve(parent: parent, endpoints: endpoints, overrideUID: overrideUID)
            } else {
                result = Resolution(issue: targetParents.isEmpty ? nil : .ambiguous)
            }
        } else {
            result = resolveUnscoped(endpoints: identified, unverified: unverified, overrideUID: overrideUID)
        }
        result.moduleUIDs = Set(identified.map(\.device.uid) + result.candidates.map(\.uid))
        return result
    }

    private static func parents(of modem: USBModemDescriptor, in registry: [USBAudioRegistryParent]) -> [Parent] {
        let serialMatches = registry.indices.filter {
            registry[$0].key.vid == modem.vendorID
                && registry[$0].key.pid == modem.productID
                && modem.serialNumber != nil
                && registry[$0].serialNumber == modem.serialNumber
        }.map(Parent.registry)
        // AT transport identifies same-model devices by serial when present.
        // A location alone cannot disambiguate which of those sessions opened.
        if serialMatches.count > 1 { return serialMatches }
        if let key = modem.audioParentKey {
            return parents(matching: key, in: registry).filter {
                guard case .registry(let index) = $0,
                      let expectedSerial = modem.serialNumber,
                      let attachedSerial = registry[index].serialNumber else { return true }
                return attachedSerial == expectedSerial
            }
        }
        return serialMatches
    }

    private static func parents(of uid: String, in registry: [USBAudioRegistryParent]) -> [Parent] {
        let exact = registry.indices.filter { registry[$0].engineUIDs.contains(uid) }
        if !exact.isEmpty { return exact.map(Parent.registry) }

        if let fields = USBAudioIdentity.serialAndInterface(uid: uid) {
            let serialMatches = registry.indices.filter { registry[$0].serialNumber == fields.serial }
            if serialMatches.contains(where: { registry[$0].audioInterfaceNumbers.contains(fields.interface) }) {
                // A matching interface confirms the UID shape. A repeated serial
                // still does not identify the particular physical device.
                return serialMatches.map(Parent.registry)
            }
            if !serialMatches.isEmpty { return [] }
        }

        guard let identity = USBAudioIdentity.parse(uid: uid) else { return [] }
        return parents(matching: identity.parentKey, in: registry)
    }

    private static func parents(
        matching key: USBAudioParentKey,
        in registry: [USBAudioRegistryParent]
    ) -> [Parent] {
        let matches = registry.indices.filter { registry[$0].key == key }
        return matches.isEmpty ? [.legacy(key)] : matches.map(Parent.registry)
    }

    private static func resolve(
        parent: Parent,
        endpoints: [Endpoint],
        overrideUID: String?
    ) -> Resolution {
        let candidates = endpoints.filter { $0.parents == [parent] }.map(\.device)
        let hasAmbiguousEndpoint = endpoints.contains { $0.parents.count > 1 && $0.parents.contains(parent) }
        return select(
            from: candidates, overrideUID: overrideUID, evidence: .usbParentIdentity,
            hasAmbiguousEndpoint: hasAmbiguousEndpoint
        )
    }

    private static func resolveUnscoped(
        endpoints: [Endpoint],
        unverified: [AudioDeviceSummary],
        overrideUID: String?
    ) -> Resolution {
        let identified = endpoints.filter { $0.parents.count == 1 }
        if let overridden = identified.first(where: { $0.device.uid == overrideUID }),
           let parent = overridden.parents.first {
            var result = resolve(parent: parent, endpoints: endpoints, overrideUID: overrideUID)
            result.candidates = identified.map(\.device)
            return result
        }
        if let parent = identified.first?.parents.first,
           endpoints.allSatisfy({ $0.parents == [parent] }) {
            return resolve(parent: parent, endpoints: endpoints, overrideUID: nil)
        }
        if !endpoints.isEmpty {
            return Resolution(candidates: identified.map(\.device), issue: .ambiguous)
        }

        // With no physical group, a legacy name match can select one device
        // only. Separate name-only endpoints cannot establish common ownership.
        if let overridden = unverified.first(where: { $0.uid == overrideUID }) {
            var result = select(from: [overridden], overrideUID: overrideUID, evidence: .nameScoreFallback)
            result.candidates = unverified
            return result
        }
        if unverified.count > 1 {
            return Resolution(candidates: unverified, issue: .ambiguous)
        }
        return select(from: unverified, overrideUID: nil, evidence: .nameScoreFallback)
    }

    private static func select(
        from candidates: [AudioDeviceSummary],
        overrideUID: String?,
        evidence: ModuleTopologyEvidence,
        hasAmbiguousEndpoint: Bool = false
    ) -> Resolution {
        let overridden = candidates.first { $0.uid == overrideUID }
        let inputs = candidates.filter(\.hasInput)
        let outputs = candidates.filter(\.hasOutput)
        let capture = overridden?.hasInput == true ? overridden : (inputs.count == 1 ? inputs.first : nil)
        let playback = overridden?.hasOutput == true ? overridden : (outputs.count == 1 ? outputs.first : nil)
        let issue: ModuleAudioDiscoveryIssue?
        switch (capture, playback) {
        case (.some, .some):
            issue = nil
        case _ where hasAmbiguousEndpoint || (capture == nil && inputs.count > 1)
            || (playback == nil && outputs.count > 1):
            issue = .ambiguous
        case (nil, .some):
            issue = .missingInput
        case (.some, nil):
            issue = .missingOutput
        case (nil, nil):
            issue = nil
        }

        return Resolution(
            captureDevice: capture, playbackDevice: playback, candidates: candidates,
            evidence: overridden != nil ? .override : (candidates.isEmpty ? nil : evidence), issue: issue
        )
    }
}
