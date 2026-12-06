import Foundation
import IOKit

/// Audio evidence attached to one physical USB device in the I/O Registry.
struct USBAudioRegistryParent: Equatable, Sendable {
    var key: USBAudioParentKey
    var serialNumber: String?
    var audioInterfaceNumbers: Set<UInt32>
    var engineUIDs: Set<String>
}

enum USBAudioRegistry {
    private static let usbDeviceClass = "IOUSBHostDevice"
    private static let usbInterfaceClass = "IOUSBHostInterface"
    private static let audioInterfaceClass: UInt32 = 1

    static func parents(matching audioUIDs: Set<String>) -> [USBAudioRegistryParent] {
        guard !audioUIDs.isEmpty, let matching = IOServiceMatching(usbDeviceClass) else { return [] }
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iterator) == KERN_SUCCESS else {
            return []
        }
        defer { IOObjectRelease(iterator) }

        var parents: [USBAudioRegistryParent] = []
        while true {
            let device = IOIteratorNext(iterator)
            guard device != 0 else { break }
            defer { IOObjectRelease(device) }
            guard let vid = numberProperty(device, "idVendor").flatMap(UInt16.init(exactly:)),
                  let pid = numberProperty(device, "idProduct").flatMap(UInt16.init(exactly:)) else { continue }

            let descriptor = EC25Transport.deviceDescriptor(for: device, vendorID: Int(vid), productID: Int(pid))
            var parent = USBAudioRegistryParent(
                key: USBAudioParentKey(
                    vid: UInt32(vid),
                    pid: UInt32(pid),
                    location: descriptor?.locationID ?? numberProperty(device, "locationID")
                ),
                serialNumber: descriptor?.serialNumber,
                audioInterfaceNumbers: [],
                engineUIDs: []
            )
            collectAudioEvidence(below: device, matching: audioUIDs, into: &parent)
            let isModem = ModuleUSBIdentity(vendorID: Int(vid), productID: Int(pid)) != nil
            if isModem || !parent.audioInterfaceNumbers.isEmpty || !parent.engineUIDs.isEmpty {
                // Keep separate physical services even when their serial numbers are identical.
                parents.append(parent)
            }
        }
        return parents
    }

    private static func collectAudioEvidence(
        below entry: io_registry_entry_t,
        matching audioUIDs: Set<String>,
        into parent: inout USBAudioRegistryParent
    ) {
        var children: io_iterator_t = 0
        guard IORegistryEntryGetChildIterator(entry, kIOServicePlane, &children) == KERN_SUCCESS else {
            return
        }
        defer { IOObjectRelease(children) }

        while true {
            let child = IOIteratorNext(children)
            guard child != 0 else { break }
            defer { IOObjectRelease(child) }
            // A device behind a hub is its own physical parent.
            guard IOObjectConformsTo(child, usbDeviceClass) == 0 else { continue }
            if IOObjectConformsTo(child, usbInterfaceClass) != 0,
               numberProperty(child, "bInterfaceClass") == audioInterfaceClass,
               let number = numberProperty(child, "bInterfaceNumber") {
                parent.audioInterfaceNumbers.insert(number)
            }
            if let uid = property(child, "IOAudioEngineGlobalUniqueID") as? String,
               audioUIDs.contains(uid) {
                parent.engineUIDs.insert(uid)
            }
            collectAudioEvidence(below: child, matching: audioUIDs, into: &parent)
        }
    }

    private static func property(_ entry: io_registry_entry_t, _ key: String) -> CFTypeRef? {
        IORegistryEntryCreateCFProperty(entry, key as CFString, kCFAllocatorDefault, 0)?
            .takeRetainedValue()
    }

    private static func numberProperty(_ entry: io_registry_entry_t, _ key: String) -> UInt32? {
        let value = property(entry, key)
        if let number = value as? NSNumber { return UInt32(exactly: number.uint64Value) }
        // USB numeric properties can also arrive as packed little-endian data.
        guard let data = value as? Data, (1...4).contains(data.count) else { return nil }
        return data.reversed().reduce(UInt32(0)) { ($0 << 8) | UInt32($1) }
    }
}
