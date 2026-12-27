<p align="center">
  <a href="README.md">English</a> | 简体中文
</p>

<p align="center">
  <img src="Docs/Assets/ec25-toolbox-icon.png" alt="EC25 Toolbox 应用图标" width="128">
</p>

<h1 align="center">EC25 Toolbox</h1>

<p align="center">
  用于管理 EC25 类蜂窝 USB 模块的原生 macOS 菜单栏工具，集成短信、通话、定位、联网、eSIM 和加密远程控制。
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-26%2B%20(Apple%20Silicon)-lightgrey" alt="平台：macOS 26 或更高版本（Apple Silicon）">
  <img src="https://img.shields.io/badge/Swift-6.2-orange" alt="Swift 6.2">
  <img src="https://img.shields.io/badge/version-27.2.2-blue" alt="版本 27.2.2">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-AGPL--3.0--only-blue" alt="AGPL-3.0-only 许可证"></a>
</p>

EC25 Toolbox 是一款原生 macOS 菜单栏与桌面应用，面向 Quectel EC25 和 EC21、兼容的百旺（Baiwang）USB 模块，以及兼容的第一代 DJI Cellular Dongle（LTE USB Modem）。应用基于 SwiftUI、AppKit、IOKit 和 IOUSBHost 直接与 USB 模块通信，不依赖 Electron、Node.js 或 libusb，在一个原生应用里提供信号查看、收发短信、接打电话、GPS 定位、USB 网卡管理、加密远程控制、eUICC 管理与实验性 VoWiFi 短信。

> [!WARNING]
> **eSTK 与 eUICC、VoWiFi 及可选 QDC507 语音运行时均为实验功能。** 实际效果取决于模块固件、SIM 与 eUICC 硬件、运营商和网络策略，不保证可靠性、兼容性、可用性或数据完整性。在修改 eSIM Profile、模块 USB 身份或语音路由前，请提前备份关键数据并保留独立的恢复方式；不要把 VoWiFi 或模块通话音频用于紧急呼叫。

## 主要功能

- **即插即用的多模块管理**：插入兼容模块后自动识别并连接，按 IMEI 为每个物理模块独立管理备注、状态、通知和硬件配置，同时插多个模块也互不干扰。
- **可逆的 DJI 与 EC25 身份切换**：支持兼容的第一代 DJI Cellular Dongle 在原始 DJI 身份（`2ca3:4006`）和标准 EC25 身份（`2c7c:0125`）之间切换。操作前需要用户确认，会自动备份配置、重启校验并在失败时回滚；仅调整 USB 配置，不刷写固件。
- **短信收发与归档**：支持普通短信和长短信（GSM 7-bit 与 UCS2）的收发、删除和搜索，自动提取验证码一键复制，正文里的网址和电话可直接点击；历史记录按 SIM 卡独立归档，并支持通过 iCloud Drive 可选备份合并。
- **通话与原生双向音频**：内置拨号盘、来电归属与通讯录匹配、通话记录、DTMF 按键音、本地通话录音和自定义铃声；通过 CoreAudio 原生处理双向通话语音，支持自由切换麦克风与扬声器、静音，以及在模块直连本机时将“系统音频”作为通话输入。
- **蜂窝状态、GNSS 定位与 USB 网卡**：查看信号质量、小区信息、APN 配置和管理 SIM PIN；解析 USB NMEA 并在 Apple 地图中查看实时位置与历史轨迹；诊断 USB 网卡、统计流量和恢复 DHCP，也能直接在内置 AT 终端里发指令。
- **加密远程管理**：把模块插在家里或工位的 Mac 上，另一台 Mac 可经私有局域网（端口 `48525`）或 Tailscale（端口 `48526`）通过 AES-256-GCM 加密连接，远程收发短信、看定位，并转发双向通话音频。
- **内置 eUICC 与实验性 VoWiFi**：应用内置适配版 `lpac` 2.3.0，无需单独安装即可管理可插拔 eSIM 与 eUICC 卡；同时内置实验性 VoWiFi 客户端，用于通过 IMS 接收短信。

## 界面截图

<table>
  <tr>
    <td align="center" width="50%">
      <img src="Docs/Assets/ec25-toolbox-zh.png" alt="EC25 Toolbox 中文菜单栏弹窗概览界面" width="100%">
      <br><sub>菜单栏弹窗 · 概览</sub>
    </td>
    <td align="center" width="50%">
      <img src="Docs/Assets/ec25-toolbox-window-zh.png" alt="EC25 Toolbox 中文独立窗口设置界面" width="100%">
      <br><sub>独立窗口 · 设置</sub>
    </td>
  </tr>
</table>

<p align="center">
  <img src="Docs/Assets/call-zh.png" alt="EC25 Toolbox 中文通话界面，包含音频控制、录音状态和 DTMF 键盘" width="54%">
  <br><sub>通话界面 · 音频控制、录音状态与 DTMF 键盘</sub>
</p>

<p align="center">
  <img src="Docs/Assets/call-window.png" alt="EC25 Toolbox 紧凑通话浮窗" width="720">
  <br><sub>紧凑通话浮窗</sub>
</p>

## 支持的硬件

| 硬件 | USB VID:PID | 支持情况 |
| :--- | :--- | :--- |
| Quectel EC25 与兼容的百旺 USB 模块 | `2c7c:0125` | 完整功能（具体表现取决于固件与运营商） |
| 第一代 [DJI Cellular Dongle（LTE USB Modem）](https://store.dji.com/uk/product/dji-cellular-dongle-lte-usb-modem) | `2ca3:4006` / `2c7c:0125` | 原生识别；模块报告的 USB 组合受支持时，可在 DJI 与 EC25 身份间可逆切换 |
| Quectel EC21 | `2c7c:0121` | 贡献者在 EC21-EUX 上验证了基础 AT 查询；USB 身份与接口开关为只读且禁用模块预设；语音、eUICC、VoWiFi 和 USB 联网尚未验证 |

仅有相同的 USB ID 不代表一定完全兼容，实际行为仍取决于模块固件、USB 接口排列和运营商开通情况。本项目不支持 DJI Cellular Dongle 2。

## 实验功能

### eSTK 与 eUICC

通过内置的适配版 `lpac` 2.3.0 经模块 AT APDU 通道（优先 `AT+CCHO`、`AT+CGLA`、`AT+CCHC`，必要时回退 `AT+CSIM`）管理可插拔 eUICC 与 eSIM 卡。支持查看芯片信息、启用或停用和删除 Profile、从剪贴板或二维码图片导入激活码、SM-DS 发现、设置默认 SM-DP+ 地址以及处理通知。自定义的 Profile 备注、号码和标签按 EID 与 ICCID 保存在本地，不会写入卡片。完整能力与 macOS 适配边界见 [`Docs/ESTK_FEATURE_PARITY.md`](Docs/ESTK_FEATURE_PARITY.md)。

### VoWiFi（IMS 短信）

内置的实验性客户端，在应用内部完成 USIM 与 ISIM 鉴权、IKEv2/EAP-AKA、ESP NAT 穿透、P-CSCF 发现和 IMS 注册，用于通过 Wi-Fi 接收 IMS 短信。它不是 macOS 系统自带的 Wi-Fi Calling，不会创建系统 VPN，不接管系统网络流量，也不提供语音通话或紧急呼叫。

### 可选 QDC507 语音运行时

部分 QDC507 固件虽然声明支持 `AT+QPCMV=?`，但开启语音时会拒绝 `AT+QPCMV=1,2`。针对这类模块，设置中提供了基于 [MaVo](https://github.com/moluncn/mavo) 的可选语音后端。应用本身不打包相关文件；只有在你明确同意后，才会下载并校验固定版本的文件到本机 Application Support，并在直连的已 root 模块（要求内核为 Linux `3.18.44`）临时内存中加载运行，不会刷写固件也不会在模块上持久化写入。该路径尚未完成真实设备与运营商通话验收，文件校验值、许可证和再分发义务详见 [`ThirdParty/MaVo-NOTICE.md`](ThirdParty/MaVo-NOTICE.md)。

## 环境要求与权限

**环境要求**

- Apple Silicon Mac（`arm64`），系统为 macOS 26 或更高版本
- 包含 macOS 27 SDK 的 Xcode 与 Swift 6.2 及以上（仅从源码构建时需要）
- 带有可用 EC25 风格 AT 接口的受支持 USB 模块

无需安装 Homebrew、Node.js、Electron、libusb、Android platform-tools 或单独的 `lpac` 程序。

**macOS 权限说明**

- **本地网络**：仅在通过局域网或 Tailscale 使用加密远程管理时需要。
- **通讯录**：用于在本地匹配来电和短信发件人的姓名与头像。
- **通知**：在应用启动或设置中提前申请，用于提醒来电和短信，不会在来电响铃时突然弹窗。
- **麦克风**：仅在选择实体麦克风作为通话输入时申请。
- **系统音频录制**：仅在直连模块的 Mac 上选择“系统音频”作为通话输入时申请，会自动排除本应用自身的声音。

## 快速开始

请在 Apple Silicon（`arm64`）Mac 的仓库根目录执行以下命令。

### 构建并打包应用

```bash
./Tools/package_swiftui.sh
```

脚本会自动编译主应用、`SMAppService` 系统助手（以及旧版 IKE 助手）和内置 `lpac`，拷贝资源、清理扩展属性、执行 ad hoc 签名并校验应用包，最终输出：

```text
dist/EC25 Toolbox.app
```

运行 `FUYAO_BUILD_PHASE=beta ./Tools/package_swiftui.sh` 可构建独立的 Beta 应用。Beta 保留 SwiftPM 的 Debug 配置与调试符号，默认正式版从同一份源码按 Release 配置编译。打包时通过 Python 3 在签名前写入构建号与应用标识。Beta 的包名以 `.beta` 结尾，应用名为 `EC25 Toolbox Beta`。两个应用共用特权助手与归档数据，请勿同时连接同一台设备。

运行 `python3 Tools/stamp-build.py --lint` 可预览两个渠道的版本和构建号。M 从 0 起依次对应 A、B、C，Z 之后是 AA。补丁保留原字母，Beta 沿用上次正式版本。发布前取全正式标签，执行 `python3 Tools/stamp-build.py --release`。基线、字母或计数不符时，先核对上一正式包的 `Info.plist`。

> [!NOTE]
> 本地构建仅面向 Apple Silicon（`arm64`），采用 ad hoc 签名且未经 Apple 公证。涉及系统助手（`SMAppService`）注册、批准与升级的完整流程需要在正式签名的分发包上验收。

### 运行测试

运行前请确认当前 `xcode-select` 指向包含 macOS 27 SDK 的 Xcode：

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

如需运行内置 `lpac` 协议测试，请额外将环境变量 `EC25_TEST_LPAC_PATH` 指向已构建的 `lpac` 可执行文件。

### 生成发布归档

完成打包后执行：

```bash
swift Tools/ec25.swift release --no-build
```

归档 Beta 版时，在同一命令前添加 `FUYAO_BUILD_PHASE=beta`。生成的 `.app`、`.dmg`、`.zip` 和 SHA-256 校验文件统一输出到被 Git 忽略的 `dist/` 目录。

## 技术栈

| 领域 | 主要技术 |
| :--- | :--- |
| 语言与构建 | Swift 6.2、Swift Package Manager、macOS 27 SDK、轻量 C 加密桥接 |
| 界面 | SwiftUI、AppKit、SF Symbols、MapKit、Charts |
| 硬件与音频 | IOKit、IOUSBHost、CoreAudio、AudioUnit、AVFoundation |
| 系统集成 | ServiceManagement（`SMAppService`）、SystemConfiguration、Contacts、UserNotifications、Keychain |
| 远程管理 | Network framework、CryptoKit（AES-256-GCM）、私有局域网、Tailscale |
| eUICC 与 VoWiFi | 适配版 `lpac` 2.3.0、AT APDU 通道、IKEv2/EAP-AKA、ESP NAT-T、IMS SIP 与短信 |

## 架构

```mermaid
flowchart TD
    UI["菜单栏弹窗与独立窗口（SwiftUI + AppKit）"]
    Coord["ModemSessionCoordinator"]
    Store["按 IMEI 索引的单模块会话（ModemStore）"]
    Direct["USB 直连通道（IOKit / IOUSBHost）"]
    Remote["加密远程协议 v2（局域网 / Tailscale，AES-256-GCM）"]
    Modem["EC25 / EC21 / DJI USB 模块"]
    Audio["双向通话音频与录音（CoreAudio / AudioUnit）"]
    GNSS["USB NMEA 与地图展示"]
    APDU["AT / APDU 通道"]
    LPAC["内置 lpac 2.3.0（eUICC / eSTK）"]
    VoWiFi["VoWiFi 客户端（AKA / IKEv2 / ESP NAT-T / IMS 短信）"]
    Helper["SMAppService 系统助手（特权 IKE 与网络配置）"]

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

`ModemSessionCoordinator` 统一管理设备发现、多模块切换、共享设置和通知路由；每个物理模块拥有独立的 `ModemStore`，切换当前查看的模块不会中断其他模块的后台轮询、短信接收或通话。远程客户端通过协议 v2（AES-256-GCM 加密、60 秒防重放窗口、钥匙串存储配对密钥）连接私有局域网（`48525`）或 Tailscale（`48526`），服务端不会主动向公网暴露端口。

## 数据与隐私

- **本地短信归档**：保存在 `~/Library/Application Support/EC25 Toolbox/Messages/messages-v3.json`，按 SIM 卡（EID 与 ICCID）隔离，把同一张 SIM 卡换到别的模块上也能继续查看历史记录。
- **可选 iCloud Drive 备份**：可将可合并的短信备份同步到 `iCloud Drive/EC25 Toolbox/Backups`。
- **通话录音与铃声**：仅保存在本机 Application Support 目录，不会上传到 iCloud，也不会通过远程管理传出。
- **凭据与脱敏**：远程配对密钥和已保存的 SIM PIN 存放在 macOS 钥匙串中；激活码、APDU、PIN、短信正文和电话号码等敏感内容在诊断日志中会被脱敏或排除。
- **可选 QDC507 缓存**：启用后下载的运行时文件仅缓存在 `~/Library/Application Support/EC25 Toolbox/VoiceRuntime/`，不上传也不同步。

## 项目结构

```text
Package.swift                         SwiftPM 包定义
Sources/EC25Toolbox/                  主应用与各功能模块
Sources/EC25SystemHelper/             SMAppService 特权系统助手
Sources/EC25SystemHelperProtocol/     系统助手的 XPC 校验边界
Sources/EC25IKEHelper/                旧版特权 IKE 助手（兼容回退）
Sources/EC25IKEHelperProtocol/        旧版助手协议
Sources/CVoWiFiCrypto/                VoWiFi 所需的 C 加密桥接
Tests/EC25ToolboxTests/               XCTest 与 Swift Testing 测试套件
Resources/                            Info.plist、多语言本地化与应用图标
ThirdParty/lpac/                      内置并适配的 lpac 2.3.0 源码
ThirdParty/                           上游许可证与来源声明
Docs/                                 AT 指令参考、eSTK 功能对齐说明与截图
Tools/package_swiftui.sh              构建、打包、签名与校验脚本
Tools/ec25.swift                      发布归档辅助工具
```

## 相关文档

- [CHANGELOG_ZH.md](CHANGELOG_ZH.md)：版本更新记录
- [Docs/AT_COMMANDS.md](Docs/AT_COMMANDS.md)：应用使用的 AT 指令参考（英文）
- [Docs/ESTK_FEATURE_PARITY.md](Docs/ESTK_FEATURE_PARITY.md)：eSTK 与 eUICC 功能对照及 macOS 边界（英文）
- [ThirdParty/lpac/EC25_PATCHES.md](ThirdParty/lpac/EC25_PATCHES.md)：对内置 `lpac` 2.3.0（`c2fcf5e4b21c712d54e35a11da2ad9ad134fb821`）的修改说明
- [ThirdParty/MaVo-NOTICE.md](ThirdParty/MaVo-NOTICE.md)：可选 QDC507 语音运行时来源与 GPL-2.0 说明

## 第三方组件与参考

- [lpac](https://github.com/estkme-group/lpac)：内置并经过适配的 LPA 与 eUICC 实现（`v2.3.0`）。
- [OpenEUICC](https://github.com/estkme-group/openeuicc)：eUICC 流程与兼容性参考。
- [EasyLPAC](https://github.com/creamlike1024/EasyLPAC)：桌面端 eUICC 元数据与交互参考。
- [ec25-manager](https://github.com/Nickspace114514/ec25-manager)：早期 EC25 macOS 管理思路参考。
- [MaVo](https://github.com/moluncn/mavo)：可选且按需单独下载的 QDC507 语音运行时来源（未内置，也不包含在仓库源码中）。
- [vowifi-go](https://github.com/boa-z/vowifi-go) 与 [vohive-collection](https://github.com/hzlmy2002/vohive-collection)：实验性 VoWiFi 实现的部分参考。

修改或再分发本项目前，请检查 `ThirdParty/` 下的许可证与声明文件（`ThirdParty/lpac/LICENSES`、`ThirdParty/lpac/REUSE.toml`、`ThirdParty/EasyLPAC-LICENSE`、`ThirdParty/VoWiFi-NOTICE.md`、`ThirdParty/MaVo-NOTICE.md` 和 `ThirdParty/MaVo-MIT-LICENSE`）。

## 许可证

EC25 Toolbox 采用 [GNU Affero General Public License v3](LICENSE) 许可证。内置组件、参考实现和按需单独下载的运行时文件仍遵守各自的上游条款。

## AI 辅助开发

本项目在开发过程中使用生成式 AI 协助编码。

[![Vibe PR](https://raw.githubusercontent.com/fenxer/llm-things/main/stickers/vibe-pr.svg)](https://github.com/fenxer/llm-things/blob/main/stickers/vibe-pr.svg)
