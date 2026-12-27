<p align="center">
  English | <a href="README_ZH.md">简体中文</a>
</p>

<p align="center">
  <img src="Docs/Assets/ec25-toolbox-icon.png" alt="EC25 Toolbox app icon" width="128">
</p>

<h1 align="center">EC25 Toolbox</h1>

<p align="center">
  A native macOS menu bar app for managing EC25-class cellular USB modems, SMS, voice calls, GNSS, networking, eSIMs, and remote access.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-26%2B%20(Apple%20Silicon)-lightgrey" alt="Platform: macOS 26 or later on Apple Silicon">
  <img src="https://img.shields.io/badge/Swift-6.2-orange" alt="Swift 6.2">
  <img src="https://img.shields.io/badge/version-27.2.2-blue" alt="Version 27.2.2">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-AGPL--3.0--only-blue" alt="AGPL-3.0-only license"></a>
</p>

EC25 Toolbox is a native macOS menu bar utility and standalone desktop app for Quectel EC25 and EC21 modules, compatible Baiwang USB modems, and compatible first-generation DJI Cellular Dongle (LTE USB Modem) hardware. Built with SwiftUI, AppKit, IOKit, and IOUSBHost, it communicates directly with your USB modem without Electron, Node.js, or libusb. It brings signal diagnostics, SMS, voice calls, GPS, USB networking, encrypted remote management, eUICC profile tools, and experimental VoWiFi into one native app.

> [!WARNING]
> **eSTK/eUICC, VoWiFi, and the optional QDC507 voice runtime are experimental.** Behavior depends on modem firmware, SIM/eUICC hardware, carriers, and network policies, with no guarantee of reliability, compatibility, availability, or data integrity. Back up important data and keep an independent recovery method before changing eSIM profiles, USB identities, or voice-routing settings. Do not rely on VoWiFi or modem call audio for emergency calling.

## Features

- **Plug-and-Play Multi-Modem Management** — Automatically detects supported USB modems and tracks each physical module by IMEI, keeping notes, selection state, notifications, and hardware settings separate across multiple plugged-in devices.
- **Reversible DJI ↔ EC25 USB Identity Switching** — Lets you switch compatible first-generation DJI Cellular Dongles between their original DJI identity (`2ca3:4006`) and the standard EC25 identity (`2c7c:0125`) after confirmation, with automatic configuration backup, reboot verification, and rollback on failure. This only adjusts USB configuration and never flashes firmware.
- **Messages (SMS)** — Read, send, delete, and search text and multipart SMS messages (GSM 7-bit and UCS2), with automatic verification-code detection and one-click copy, clickable links and phone numbers, local archiving by SIM, and optional iCloud Drive backup.
- **Voice Calls and Native Audio** — Place and receive calls with a built-in dialpad, caller ID and Contacts lookup, call history, DTMF tones, local call recording, and custom ringtones. Handles two-way call audio natively through CoreAudio with microphone/speaker selection, mute, and direct-host System Audio input.
- **Cellular, GNSS, and USB Networking** — Inspect signal quality, serving-cell details, SIM PIN security, and APN profiles; view live GPS/NMEA location and history on Apple Maps; monitor USB network interfaces, traffic history, and DHCP recovery; or run commands directly in the built-in AT terminal.
- **Encrypted Remote Management** — Control a modem plugged into another Mac over a private LAN (port `48525`) or Tailscale (port `48526`) using AES-256-GCM encryption, forwarding modem events, GNSS data, and two-way call audio.
- **Built-in eUICC and Experimental VoWiFi** — Bundles a patched `lpac` 2.3.0 executable for removable eSIM/eUICC management (no separate `lpac` install required), plus an in-app experimental VoWiFi client for receiving IMS SMS.

## Screenshots

<table>
  <tr>
    <td align="center" width="50%">
      <img src="Docs/Assets/ec25-toolbox.png" alt="EC25 Toolbox menu bar popover showing Overview" width="100%">
      <br><sub>Menu bar popover · Overview</sub>
    </td>
    <td align="center" width="50%">
      <img src="Docs/Assets/ec25-toolbox-window.png" alt="EC25 Toolbox standalone window showing Settings" width="100%">
      <br><sub>Standalone window · Settings</sub>
    </td>
  </tr>
</table>

<p align="center">
  <img src="Docs/Assets/call.png" alt="EC25 Toolbox live call surface with audio controls and DTMF keypad" width="54%">
  <br><sub>Live call view · audio controls, recording status, and DTMF keypad</sub>
</p>

<p align="center">
  <img src="Docs/Assets/call-window.png" alt="EC25 Toolbox compact floating live call panel" width="720">
  <br><sub>Floating live call panel</sub>
</p>

## Supported Hardware

| Hardware | USB VID:PID | Support Status |
| :--- | :--- | :--- |
| Quectel EC25 & compatible Baiwang USB modems | `2c7c:0125` | Full feature set (subject to firmware and carrier support) |
| First-generation [DJI Cellular Dongle (LTE USB Modem)](https://store.dji.com/uk/product/dji-cellular-dongle-lte-usb-modem) | `2ca3:4006` / `2c7c:0125` | Recognized natively; supports reversible USB identity switching when the module reports a compatible USB composition |
| Quectel EC21 | `2c7c:0121` | Basic AT queries verified on EC21-EUX; USB identity/interface switches are read-only and module presets are disabled; voice, eUICC, VoWiFi, and USB networking are unverified |

Matching a USB ID alone does not guarantee full compatibility; actual behavior depends on firmware, USB interface layout, and carrier provisioning. DJI Cellular Dongle 2 is not supported.

## Experimental Features

### eSTK and eUICC

Manages removable eUICC/eSIM cards through the bundled patched `lpac` 2.3.0 executable over the modem's AT APDU channel (`AT+CCHO`/`AT+CGLA`/`AT+CCHC`, falling back to `AT+CSIM`). Supports chip inspection, profile listing/switching/deletion, importing activation codes from the clipboard or QR images, SM-DS discovery, default SM-DP+ configuration, and notification handling. Custom labels, phone numbers, and tags are saved locally by EID and ICCID rather than written to the card. See [`Docs/ESTK_FEATURE_PARITY.md`](Docs/ESTK_FEATURE_PARITY.md) for feature details.

### VoWiFi (IMS SMS)

An in-app experimental client that runs USIM/ISIM authentication, IKEv2/EAP-AKA, ESP NAT-T, P-CSCF discovery, and IMS registration to receive SMS over Wi-Fi. It is not macOS system Wi-Fi Calling: it does not create a system VPN, does not route system network traffic, and does not support voice or emergency calls.

### Optional QDC507 Voice Runtime

Some QDC507 modules report support for `AT+QPCMV=?` but reject `AT+QPCMV=1,2` during voice setup. For those modules, Settings offers an opt-in voice backend powered by [MaVo](https://github.com/moluncn/mavo). The runtime files are not bundled in this app; after explicit confirmation, EC25 Toolbox downloads and verifies pinned files into local Application Support and loads them into the directly connected rooted module's temporary memory (Linux `3.18.44` required) without flashing or persisting anything on the modem. Real-device carrier-call verification has not been completed. See [`ThirdParty/MaVo-NOTICE.md`](ThirdParty/MaVo-NOTICE.md) for checksums, licensing, and redistribution terms.

## Requirements and Permissions

**Requirements**

- Apple Silicon Mac (`arm64`) running macOS 26 or later
- Xcode with the macOS 27 SDK and Swift 6.2+ (to build from source)
- A supported USB modem with an accessible EC25-style AT interface

No Homebrew, Node.js, Electron, libusb, Android platform-tools, or separately installed `lpac` binary is required.

**macOS Permissions**

- **Local Network** — Only needed for encrypted remote management over private LAN or Tailscale.
- **Contacts** — Used locally to match caller and sender names/avatars.
- **Notifications** — Requested at launch or in Settings for incoming calls and SMS (never prompted mid-ring).
- **Microphone** — Only requested when using a physical microphone for call audio.
- **System Audio Recording** — Only requested when selecting System Audio as call input on a directly connected Mac (excludes the app's own playback).

## Quick Start

Run all commands from the repository root on an Apple Silicon (`arm64`) Mac.

### Build and Package the App

```bash
./Tools/package_swiftui.sh
```

This compiles the app, the SMAppService system helper (and legacy IKE helper), and the bundled `lpac` binary, packages resources, clears extended attributes, applies ad hoc signing, and outputs:

```text
dist/EC25 Toolbox.app
```

For a separate Beta app, run `FUYAO_BUILD_PHASE=beta ./Tools/package_swiftui.sh`. Beta keeps the SwiftPM Debug configuration and symbols. The default channel uses Release from the same source. The packaging step uses Python 3 to stamp the build number and app identity before signing. Beta uses a `.beta` bundle ID and the name `EC25 Toolbox Beta`. Helpers and archive data remain shared. Do not connect both apps to the same modem at once.

Run `python3 Tools/stamp-build.py --lint` to preview both channels. Minor versions start at 0 for A and continue through Z to AA. Patches retain the train. Beta keeps the last published version. Before publishing, fetch all release tags and run `python3 Tools/stamp-build.py --release`. If the baseline, train, or counter differs, check the previous release bundle’s `Info.plist`.

> [!NOTE]
> Local builds are Apple Silicon (`arm64`) only, ad hoc signed, and not notarized. Features that depend on macOS system-helper approval (`SMAppService`) require a properly signed distribution build for full deployment testing.

### Run Tests

Make sure your active Xcode toolchain provides the macOS 27 SDK before running tests:

```bash
export DEVELOPER_DIR="$(xcode-select -p)"
export MACOS_SDK="$(xcrun --sdk macosx --show-sdk-path)"
case "$MACOS_SDK" in *MacOSX27*.sdk) ;; *) echo "Expected a MacOSX27 SDK, got: $MACOS_SDK" >&2; exit 1;; esac
"$DEVELOPER_DIR/Toolchains/XcodeDefault.xctoolchain/usr/bin/swift" test \
  --disable-sandbox \
  --arch arm64 \
  --sdk "$MACOS_SDK" \
  -Xswiftc -plugin-path \
  -Xswiftc "$DEVELOPER_DIR/Platforms/MacOSX.platform/Developer/usr/lib/swift/host/plugins"
```

To include the bundled `lpac` protocol tests, set `EC25_TEST_LPAC_PATH` to a built `lpac` binary.

### Create Release Archives

After running `./Tools/package_swiftui.sh`:

```bash
swift Tools/ec25.swift release --no-build
```

For a Beta archive, prefix the same command with `FUYAO_BUILD_PHASE=beta`. Generated `.app`, `.dmg`, `.zip`, and SHA-256 files are written to the ignored `dist/` directory.

## Tech Stack

| Area | Technologies |
| :--- | :--- |
| Language & Build | Swift 6.2, Swift Package Manager, macOS 27 SDK, focused C crypto bridge |
| Interface | SwiftUI, AppKit, SF Symbols, MapKit, Charts |
| Hardware & Audio | IOKit, IOUSBHost, CoreAudio, AudioUnit, AVFoundation |
| System Integration | ServiceManagement (`SMAppService`), SystemConfiguration, Contacts, UserNotifications, Keychain |
| Remote Access | Network framework, CryptoKit (AES-256-GCM), private LAN, Tailscale |
| eUICC & VoWiFi | Patched `lpac` 2.3.0, AT APDU transport, IKEv2/EAP-AKA, ESP NAT-T, IMS SIP/SMS |

## Architecture

```mermaid
flowchart TD
    UI["Menu Bar Popover & Standalone Window (SwiftUI + AppKit)"]
    Coord["ModemSessionCoordinator"]
    Store["Per-Modem Session (IMEI-Indexed ModemStore)"]
    Direct["Direct USB Transport (IOKit / IOUSBHost)"]
    Remote["Encrypted Remote v2 (LAN / Tailscale, AES-256-GCM)"]
    Modem["EC25 / EC21 / DJI USB Modem"]
    Audio["Call Audio & Recording (CoreAudio / AudioUnit)"]
    GNSS["USB NMEA & MapKit"]
    APDU["AT / APDU Channel"]
    LPAC["Bundled lpac 2.3.0 (eUICC / eSTK)"]
    VoWiFi["VoWiFi Client (AKA / IKEv2 / ESP NAT-T / IMS SMS)"]
    Helper["SMAppService System Helper (Privileged IKE & Network)"]

    UI --> Coord --> Store
    Store --> Direct --> Modem
    Store --> Remote --> Modem
    Modem --> Audio
    Modem --> GNSS
    Modem --> APDU
    APDU --> LPAC
    APDU --> VoWiFi
    VoWiFi <--> Helper
```

`ModemSessionCoordinator` manages device discovery, multi-modem selection, shared settings, and notification routing, while each physical modem runs in its own isolated `ModemStore` so switching views never interrupts background polling, SMS, or calls on another module. Remote clients connect over protocol v2 (AES-256-GCM, 60-second replay window, Keychain-stored pairing keys) on private LAN (`48525`) or Tailscale (`48526`), and the service never intentionally exposes ports to the public Internet.

## Data and Privacy

- **Local SMS Archive** — Stored at `~/Library/Application Support/EC25 Toolbox/Messages/messages-v3.json`, scoped by SIM (EID/ICCID) so moving a SIM between modems preserves its history.
- **Optional iCloud Drive Backup** — Mergeable SMS backups can be saved under `iCloud Drive/EC25 Toolbox/Backups`.
- **Call Recordings and Ringtones** — Kept strictly in local Application Support and never synced to iCloud or sent over remote management.
- **Secrets and Redaction** — Remote pairing keys and saved SIM PINs are stored in the macOS Keychain. Activation codes, APDUs, PINs, message bodies, and phone numbers are redacted or excluded from diagnostics.
- **Optional QDC507 Cache** — If enabled, downloaded runtime files stay in `~/Library/Application Support/EC25 Toolbox/VoiceRuntime/` and are never uploaded or synced.

## Project Structure

```text
Package.swift                         SwiftPM package definition
Sources/EC25Toolbox/                  Main application and feature modules
Sources/EC25SystemHelper/             SMAppService privileged helper
Sources/EC25SystemHelperProtocol/     XPC boundary for system helper
Sources/EC25IKEHelper/                Legacy privileged IKE helper (fallback)
Sources/EC25IKEHelperProtocol/        Legacy helper protocol
Sources/CVoWiFiCrypto/                C cryptographic bridge for VoWiFi
Tests/EC25ToolboxTests/               XCTest and Swift Testing suites
Resources/                            Info.plist, localizations, and app icon
ThirdParty/lpac/                      Vendored and patched lpac 2.3.0 source
ThirdParty/                           Upstream licenses and attribution notices
Docs/                                 AT command reference, eSTK parity, screenshots
Tools/package_swiftui.sh              Build, package, sign, and verify script
Tools/ec25.swift                      Release archive helper
```

## Related Documentation

- [CHANGELOG.md](CHANGELOG.md) — Version history and net changes
- [Docs/AT_COMMANDS.md](Docs/AT_COMMANDS.md) — AT command reference used by the app
- [Docs/ESTK_FEATURE_PARITY.md](Docs/ESTK_FEATURE_PARITY.md) — eSTK/eUICC capabilities and macOS boundaries
- [ThirdParty/lpac/EC25_PATCHES.md](ThirdParty/lpac/EC25_PATCHES.md) — Patches applied to vendored `lpac` 2.3.0 (`c2fcf5e4b21c712d54e35a11da2ad9ad134fb821`)
- [ThirdParty/MaVo-NOTICE.md](ThirdParty/MaVo-NOTICE.md) — Optional QDC507 voice runtime provenance and GPL-2.0 obligations

## Third-Party Components and References

- [lpac](https://github.com/estkme-group/lpac) — Bundled LPA and eUICC implementation (`v2.3.0`, patched).
- [OpenEUICC](https://github.com/estkme-group/openeuicc) — Reference for eUICC workflows and compatibility.
- [EasyLPAC](https://github.com/creamlike1024/EasyLPAC) — Reference for desktop eUICC metadata and interactions.
- [ec25-manager](https://github.com/Nickspace114514/ec25-manager) — Early inspiration for EC25 macOS management.
- [MaVo](https://github.com/moluncn/mavo) — Optional, separately downloaded QDC507 voice runtime (not bundled or vendored).
- [vowifi-go](https://github.com/boa-z/vowifi-go) and [vohive-collection](https://github.com/hzlmy2002/vohive-collection) — References for parts of the experimental VoWiFi implementation.

Please review the license and notice files under `ThirdParty/` (`ThirdParty/lpac/LICENSES`, `ThirdParty/lpac/REUSE.toml`, `ThirdParty/EasyLPAC-LICENSE`, `ThirdParty/VoWiFi-NOTICE.md`, `ThirdParty/MaVo-NOTICE.md`, and `ThirdParty/MaVo-MIT-LICENSE`) before modifying or redistributing this project.

## License

EC25 Toolbox is licensed under the [GNU Affero General Public License v3](LICENSE). Vendored components, referenced projects, and separately downloaded runtime files remain subject to their respective upstream licenses.

## AI-Assisted Development

This project was developed with assistance from generative AI.

[![Vibe PR](https://raw.githubusercontent.com/fenxer/llm-things/main/stickers/vibe-pr.svg)](https://github.com/fenxer/llm-things/blob/main/stickers/vibe-pr.svg)
