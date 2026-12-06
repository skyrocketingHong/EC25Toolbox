import XCTest
import CoreAudio
@testable import EC25Toolbox

final class ModuleAudioTopologyTests: XCTestCase {
    private func makeDevice(
        uid: String,
        name: String = "USB Audio",
        manufacturer: String = "",
        usb: Bool = true,
        hasInput: Bool = false,
        hasOutput: Bool = false
    ) -> AudioDeviceSummary {
        AudioDeviceSummary(
            uid: uid,
            name: name,
            manufacturer: manufacturer,
            transportType: usb ? kAudioDeviceTransportTypeUSB : kAudioDeviceTransportTypeBluetooth,
            hasInput: hasInput,
            hasOutput: hasOutput
        )
    }

    private func modem(serial: String? = nil, location: UInt32?) -> USBModemDescriptor {
        USBModemDescriptor(vendorID: 0x2c7c, productID: 0x0125, serialNumber: serial, locationID: location)
    }

    private func parent(
        serial: String,
        location: UInt32,
        interfaces: Set<UInt32> = [6, 7],
        engineUIDs: Set<String> = []
    ) -> USBAudioRegistryParent {
        USBAudioRegistryParent(
            key: USBAudioParentKey(vid: 0x2c7c, pid: 0x0125, location: location),
            serialNumber: serial,
            audioInterfaceNumbers: interfaces,
            engineUIDs: engineUIDs
        )
    }

    private func splitPair(serial: String) -> (capture: AudioDeviceSummary, playback: AudioDeviceSummary) {
        let prefix = "AppleUSBAudioEngine:Android:Android:\(serial)"
        return (
            makeDevice(uid: "\(prefix):6", name: "AC Interface", manufacturer: "Android", hasInput: true),
            makeDevice(uid: "\(prefix):7", name: "AS Interface", manufacturer: "Android", hasOutput: true)
        )
    }

    // MARK: - UID parsing

    func testParseDecimalFields() {
        let identity = USBAudioIdentity.parse(uid: "AppleUSBAudioEngine:Quectel:EC25:11388:33001:272:1")
        XCTAssertNotNil(identity)
        XCTAssertEqual(identity?.vid, 11_388)
        XCTAssertEqual(identity?.pid, 33_001)
        XCTAssertEqual(identity?.location, 272)
        XCTAssertEqual(identity?.interface, 1)
    }

    func testParseHexFields() {
        let identity = USBAudioIdentity.parse(uid: "AppleUSBAudioEngine:ACME:Widget:0x2C7C:0x0125:0x14300000:3")
        XCTAssertEqual(identity?.vid, 0x2c7c)
        XCTAssertEqual(identity?.pid, 0x0125)
        XCTAssertEqual(identity?.location, 0x1430_0000)
        XCTAssertEqual(identity?.interface, 3)
        XCTAssertEqual(identity?.parentKey.isSupportedModem, true)
    }

    func testParseRejectsNonUSBAndUnderSpecifiedUIDs() {
        XCTAssertNil(USBAudioIdentity.parse(uid: "AppleUSBAudioEngine:OnlyOneNumber:1"))
        XCTAssertNil(USBAudioIdentity.parse(uid: "Built-in Microphone"))
    }

    func testParentKeyIgnoresInterface() {
        let a = USBAudioIdentity.parse(uid: "AppleUSBAudioEngine:X:Y:100:200:9:1")
        let b = USBAudioIdentity.parse(uid: "AppleUSBAudioEngine:X:Y:100:200:9:2")
        XCTAssertEqual(a?.parentKey, b?.parentKey)
        XCTAssertNotEqual(a, b)
    }

    // MARK: - Grouping

    func testSidesOfSameParentGroupWithDirectionFromScopes() {
        // The lower interface number is the output side here on purpose:
        // direction must come from stream scopes, never interface numbers.
        let capture = makeDevice(
            uid: "AppleUSBAudioEngine:Baiwang:EC25:11388:293:272:2",
            hasInput: true
        )
        let playback = makeDevice(
            uid: "AppleUSBAudioEngine:Baiwang:EC25:11388:293:272:1",
            hasOutput: true
        )
        let resolution = ModuleAudioTopology.resolve(devices: [capture, playback], overrideUID: nil)
        XCTAssertEqual(resolution.evidence, .usbParentIdentity)
        XCTAssertEqual(resolution.captureDevice, capture)
        XCTAssertEqual(resolution.playbackDevice, playback)
        XCTAssertNil(resolution.issue)
    }

    func testKnownModemVendorBeatsOtherCompleteGroups() {
        let otherCapture = makeDevice(
            uid: "AppleUSBAudioEngine:ACME:Headset:4660:22136:5:1", hasInput: true
        )
        let otherPlayback = makeDevice(
            uid: "AppleUSBAudioEngine:ACME:Headset:4660:22136:5:2", hasOutput: true
        )
        let modemCapture = makeDevice(
            uid: "AppleUSBAudioEngine:Quectel:EC25:0x2C7C:0x0125:272:2", hasInput: true
        )
        let modemPlayback = makeDevice(
            uid: "AppleUSBAudioEngine:Quectel:EC25:0x2C7C:0x0125:272:1", hasOutput: true
        )
        let resolution = ModuleAudioTopology.resolve(
            devices: [otherCapture, otherPlayback, modemCapture, modemPlayback],
            overrideUID: nil
        )
        XCTAssertEqual(resolution.captureDevice, modemCapture)
        XCTAssertEqual(resolution.playbackDevice, modemPlayback)
    }

    func testControlOnlyGroupIsNotSelectedOverCompleteGroup() {
        // A control-interface-only device parses but exposes no streams;
        // it must not win against a complete group of the same vendor.
        let controlOnly = makeDevice(
            uid: "AppleUSBAudioEngine:Quectel:EC25:0x2C7C:0x0125:272:0"
        )
        let completeCapture = makeDevice(
            uid: "AppleUSBAudioEngine:Quectel:EC25:0x2C7C:0x0125:273:2", hasInput: true
        )
        let completePlayback = makeDevice(
            uid: "AppleUSBAudioEngine:Quectel:EC25:0x2C7C:0x0125:273:1", hasOutput: true
        )
        let resolution = ModuleAudioTopology.resolve(
            devices: [controlOnly, completeCapture, completePlayback],
            overrideUID: nil
        )
        XCTAssertEqual(resolution.captureDevice, completeCapture)
        XCTAssertEqual(resolution.playbackDevice, completePlayback)
    }

    func testOverrideWinsWhenDevicePresent() {
        let overridden = makeDevice(
            uid: "AppleUSBAudioEngine:Quectel:EC25:0x2C7C:0x0125:272:2",
            hasInput: true, hasOutput: true
        )
        let autoCapture = makeDevice(
            uid: "AppleUSBAudioEngine:Quectel:EC25:0x2C7C:0x0125:273:2", hasInput: true
        )
        let autoPlayback = makeDevice(
            uid: "AppleUSBAudioEngine:Quectel:EC25:0x2C7C:0x0125:273:1", hasOutput: true
        )
        let resolution = ModuleAudioTopology.resolve(
            devices: [overridden, autoCapture, autoPlayback],
            overrideUID: overridden.uid
        )
        XCTAssertEqual(resolution.evidence, .override)
        XCTAssertEqual(resolution.captureDevice, overridden)
        XCTAssertEqual(resolution.playbackDevice, overridden)
    }

    func testNameScoreFallbackWithoutUSBIdentities() {
        let duplex = makeDevice(
            uid: "Baiwang-EC25", name: "EC25 Audio", manufacturer: "Baiwang",
            hasInput: true, hasOutput: true
        )
        let resolution = ModuleAudioTopology.resolve(devices: [duplex], overrideUID: nil)
        XCTAssertEqual(resolution.evidence, .nameScoreFallback)
        XCTAssertEqual(resolution.captureDevice, duplex)
        XCTAssertEqual(resolution.playbackDevice, duplex)
    }

    func testNameScoreFallbackDoesNotCombineSeparateUnidentifiedDevices() {
        let capture = makeDevice(uid: "Modem-Capture", name: "EC25 Audio Input", hasInput: true)
        let playback = makeDevice(
            uid: "Other-Modem-Playback", name: "EC25 Audio Output", hasOutput: true
        )
        let resolution = ModuleAudioTopology.resolve(devices: [capture, playback], overrideUID: nil)
        XCTAssertNil(resolution.captureDevice)
        XCTAssertNil(resolution.playbackDevice)
    }

    func testNoModuleReturnsNoEndpointsOrCandidates() {
        let macMic = makeDevice(
            uid: "AppleUSBAudioEngine:Apple:Built-in:1452:33344:0:0",
            usb: false, hasInput: true
        )
        let resolution = ModuleAudioTopology.resolve(devices: [macMic], overrideUID: nil)
        XCTAssertNil(resolution.captureDevice)
        XCTAssertNil(resolution.playbackDevice)
        XCTAssertTrue(resolution.candidates.isEmpty)
    }

    // MARK: - Physical USB evidence

    func testSerialStyleUIDPairsGenericSplitEndpointsWithUniqueUSBParent() {
        // Exercise short, all-numeric and hex-looking serials without treating them as VID/PID.
        for serial in ["A1B2C3D4E5F6A7B8", "A", "12345", "0x2c7c"] {
            let pair = splitPair(serial: serial)
            let headset = makeDevice(
                uid: "AppleUSBAudioEngine:ACME:Headset:4660:22136:18:1",
                hasInput: true, hasOutput: true
            )
            let resolution = ModuleAudioTopology.resolve(
                devices: [headset, pair.capture, pair.playback], overrideUID: nil,
                registryParents: [parent(serial: serial, location: 17)],
                modem: modem(serial: serial, location: nil)
            )

            XCTAssertNil(USBAudioIdentity.parse(uid: pair.capture.uid), serial)
            XCTAssertEqual(resolution.evidence, .usbParentIdentity, serial)
            XCTAssertEqual(resolution.captureDevice, pair.capture, serial)
            XCTAssertEqual(resolution.playbackDevice, pair.playback, serial)
            XCTAssertEqual(Set(resolution.candidates.map(\.uid)), [pair.capture.uid, pair.playback.uid], serial)
            XCTAssertEqual(resolution.moduleUIDs, [pair.capture.uid, pair.playback.uid], serial)
        }
    }

    func testAudioClassInterfaceIsRequiredForSerialMatch() {
        let pair = splitPair(serial: "SERIAL")
        let resolution = ModuleAudioTopology.resolve(
            devices: [pair.capture, pair.playback], overrideUID: pair.capture.uid,
            registryParents: [parent(serial: "SERIAL", location: 17, interfaces: [6])],
            modem: modem(serial: "SERIAL", location: 17)
        )
        XCTAssertEqual(resolution.captureDevice, pair.capture)
        XCTAssertNil(resolution.playbackDevice)
        XCTAssertEqual(resolution.issue, .missingOutput)
    }

    func testSingleEndpointOverrideKeepsSiblingOnSamePhysicalModem() {
        let selected = splitPair(serial: "SELECTED")
        let other = splitPair(serial: "OTHER")
        let resolution = ModuleAudioTopology.resolve(
            devices: [other.capture, other.playback, selected.capture, selected.playback],
            overrideUID: selected.playback.uid,
            registryParents: [parent(serial: "OTHER", location: 18), parent(serial: "SELECTED", location: 17)],
            modem: modem(serial: "SELECTED", location: 17)
        )
        XCTAssertEqual(resolution.evidence, .override)
        XCTAssertEqual(resolution.captureDevice, selected.capture)
        XCTAssertEqual(resolution.playbackDevice, selected.playback)
        XCTAssertEqual(Set(resolution.candidates.map(\.uid)), [selected.capture.uid, selected.playback.uid])
        XCTAssertEqual(resolution.moduleUIDs, [selected.capture.uid, selected.playback.uid, other.capture.uid, other.playback.uid])
    }

    func testForeignAndStaleOverridesFallBackWithinSelectedModem() {
        let selected = splitPair(serial: "SELECTED")
        let other = splitPair(serial: "OTHER")
        for override in [other.playback.uid, "missing-uid"] {
            let resolution = ModuleAudioTopology.resolve(
                devices: [other.capture, other.playback, selected.capture, selected.playback],
                overrideUID: override,
                registryParents: [parent(serial: "OTHER", location: 18), parent(serial: "SELECTED", location: 17)],
                modem: modem(serial: "SELECTED", location: 17)
            )
            XCTAssertEqual(resolution.evidence, .usbParentIdentity)
            XCTAssertEqual(resolution.captureDevice, selected.capture)
            XCTAssertEqual(resolution.playbackDevice, selected.playback)
        }
    }

    func testOtherPhysicalModemDoesNotFillMissingInput() {
        let selected = splitPair(serial: "SELECTED")
        let other = splitPair(serial: "OTHER")
        let resolution = ModuleAudioTopology.resolve(
            devices: [other.capture, other.playback, selected.playback], overrideUID: nil,
            registryParents: [parent(serial: "OTHER", location: 18), parent(serial: "SELECTED", location: 17)],
            modem: modem(serial: "SELECTED", location: 17)
        )

        XCTAssertNil(resolution.captureDevice)
        XCTAssertEqual(resolution.playbackDevice, selected.playback)
        XCTAssertEqual(resolution.issue, .missingInput)
        XCTAssertTrue(resolution.moduleUIDs.contains(other.capture.uid))
    }

    func testSerialStyleUIDIsAmbiguousWhenModemsShareSerial() {
        let pair = splitPair(serial: "DUPLICATE")
        let parents = [parent(serial: "DUPLICATE", location: 17), parent(serial: "DUPLICATE", location: 18)]
        for location: UInt32? in [17, nil] {
            let resolution = ModuleAudioTopology.resolve(
                devices: [pair.capture, pair.playback], overrideUID: pair.capture.uid,
                registryParents: parents,
                modem: modem(serial: "DUPLICATE", location: location)
            )
            XCTAssertNil(resolution.captureDevice)
            XCTAssertNil(resolution.playbackDevice)
            XCTAssertTrue(resolution.candidates.isEmpty)
            XCTAssertEqual(resolution.issue, .ambiguous)
        }
    }

    func testExactRegistryUIDsCannotResolveAmbiguousATSession() {
        let pair = splitPair(serial: "DUPLICATE")
        let parents = [
            parent(serial: "DUPLICATE", location: 17, engineUIDs: [pair.capture.uid, pair.playback.uid]),
            parent(serial: "DUPLICATE", location: 18),
        ]
        for location: UInt32? in [17, nil] {
            let resolution = ModuleAudioTopology.resolve(
                devices: [pair.capture, pair.playback], overrideUID: nil,
                registryParents: parents,
                modem: modem(serial: "DUPLICATE", location: location)
            )
            XCTAssertNil(resolution.captureDevice)
            XCTAssertNil(resolution.playbackDevice)
            XCTAssertEqual(resolution.issue, .ambiguous)
        }
    }

    func testRefreshResolvesNewEngineUIDsForSamePhysicalModem() {
        let selected = modem(serial: "SERIAL", location: 17)
        let oldInput = makeDevice(uid: "USB:Old:Input", hasInput: true)
        let newInput = makeDevice(uid: "USB:New:Input", hasInput: true)
        let newOutput = makeDevice(uid: "USB:New:Output", hasOutput: true)
        let detached = ModuleAudioTopology.resolve(
            devices: [], overrideUID: oldInput.uid, registryParents: [], modem: selected
        )
        let reattached = ModuleAudioTopology.resolve(
            devices: [newInput, newOutput], overrideUID: oldInput.uid,
            registryParents: [parent(serial: "SERIAL", location: 17, engineUIDs: [newInput.uid, newOutput.uid])],
            modem: selected
        )
        XCTAssertNil(detached.captureDevice)
        XCTAssertNil(detached.playbackDevice)
        XCTAssertTrue(detached.candidates.isEmpty)
        XCTAssertEqual(reattached.captureDevice, newInput)
        XCTAssertEqual(reattached.playbackDevice, newOutput)
        XCTAssertEqual(reattached.evidence, .usbParentIdentity)
    }

    func testEvidenceLocalizationKeys() {
        XCTAssertEqual(ModuleTopologyEvidence.override.localizationKey, "callaudio.topology.override")
        XCTAssertEqual(ModuleTopologyEvidence.usbParentIdentity.localizationKey, "callaudio.topology.usb_parent")
        XCTAssertEqual(ModuleTopologyEvidence.nameScoreFallback.localizationKey, "callaudio.topology.name_fallback")
    }
}
