# AGENTS.md · EC25Toolbox

本文件是 EC25 Toolbox 的项目级工作约定。任何 Agent 在修改本项目前必须先完整读取本文件，再按需读取 `README.md`、`Package.swift`、`Docs/` 及所涉模块源码。当前源码和实际验证结果优先于历史会话与交接摘要。

- 任务开始：先检查 `git status --short`，确认目标文件、当前用户改动和验证边界。
- 任务结束：将本轮新确认或调整的稳定偏好、项目决策和可复用踩坑去重写回本文件；一次性要求、敏感信息和未验证推断不写入。
- 默认不 commit、不 push、不修改 GitHub metadata，除非用户明确授权。

## 版本号与升级规则
- 核对最近正式发布、当前批次、指定目标、冻结与项目特例。声明公开 API，按 [SemVer 2.0.0](https://semver.org/) 校验 `Y.M.P[-预发布][+元数据]`，首段改用年度，首个稳定版确立公开 API。沿用传统 SemVer 的项目以 0.y.z 为初期开发，1.0.0 确立公开 API。新建或获准换年按目标发布日期取 Y，1–5 月取当年末两位，6–12 月取次年末两位。既有 Y 仅明确换年或指定目标才改，换年清零 M、P。破坏兼容须说明影响与迁移方案，确认新年度或保持兼容，不得降作 M/P。
- 三段非负十进制，不补零、不进位。后缀由非空标识以点分隔，仅含 ASCII 字母、数字、连字符，纯数字预发布段禁前导零。三段逐项按数值比较，同版本预发布低于正式，预发布逐段比较，数字按值且低于非数字，其余按 ASCII，同前缀段多者高，忽略元数据。仅无后缀的展示值逐级省略末尾零段，至少保留 Y。已发布内容不可覆盖。
- 按成熟度、累计未发布行为变化、架构与数据兼容性、影响、风险及验证定级，不按数量或标签。每批只升最高一级一次。兼容新增或弃用公开功能升 M，重大内部改进可提议升 M。先给可审查变更、前后版本、依据与影响，获准才 M+1、P 清零。已授权不重问，待批继续授权工作，保持原版，禁改升 P。仅兼容修复在发版或获准升版时自动 P+1。提交、构建、重试及非产品改动不触发升版。
- 发布后未要求发版或升版，修复、开发及提交只推进适用的构建编号。上次正式 Build Train T、序号 r，后续第 k 批（从 1 起，同批只计一次）n=r+k−1。Beta 的 Build Number 拼接 T、标记 9、n。正式版去标记，升 P 沿用 T 和 n（至少 r+1），升 M 字母递增（Z 后 AA），换年数字加一并回到 A，升 M 或换年序号为 n−r+1（至少 1）。
- 按渠道识别标记，不凭数字含 9 判断。Beta 用独立包名后缀 `.beta` 和应用名后缀 ` Beta`，仅替换 Debug 对外名称，保留调试能力、诊断与签名隔离。末版 Beta 和正式版使用同一份业务源码，正式版关闭调试。Android versionCode 后缀对应构建号数字部分（含 Beta 标记 9），同包递增，跨包不强求递增。
- 用项目权威工具同步清单、锁与派生文件，核对新发布标题、日志、提交与标签。项目特例优先，自动化冲突先说明。协议、API、数据、内容与依赖版本独立。交代前后版本或未改、依据与验证。

## 跨 Agent 连续执行

- 本项目的任务续接不得依赖 单次会话、私有记忆、待办系统或专用工具。任何能读取仓库、编辑文件和运行 shell 的 Agent 都必须能够继续工作。
- 继续功能补齐任务时，依次完整读取本文件、`CHANGELOG.md`、相关源码和受影响测试。实际源码与当前验证结果优先于 changelog、旧会话和口头摘要。
- 不维护功能计划、动态状态台账、UI 规格或 Agent 续接等中间态文档；发布说明只在根 `CHANGELOG.md` 记录相对 Git `HEAD` 的最终净变化，不记录过程中反复出现又被修正的 bug、临时样式或尝试方案。
- 无硬件、运营商或网络实测证据时，只能报告静态实现、测试或构建完成，不得把这些结果写成真实设备验收。

## 项目身份与路径

- 以当前仓库根为准，旧副本只可追溯，不重建或合并过期构建产物。
- 应用名称为 `EC25 Toolbox`，SwiftPM product/target 为 `EC25Toolbox`，Bundle Identifier 为 `ing.fuyaoskyrocket.ec25toolbox`，当前源码版本以应用 Info.plist 的 `CFBundleShortVersionString` 为准。不得恢复 `EC25 Manager`、`EC25Manager` 或 `one.nickspace.*` 旧标识；旧标识只允许保留在数据和钥匙串迁移兼容代码中。
- `Resources/EC25Toolbox-Info.plist` 提供两条打包路径的发布或迁移基线 `FuyaoBuildBaseline`（版本、Build Number、平台计数）。每批更新数字版 `CFBundleVersion`，同批复用。两条路径均以 `FUYAO_BUILD_PHASE=beta` 或 `release`（默认）选渠道，分别使用 SwiftPM Debug（保留调试符号）和 Release。旧 `EC25_BUILD_CONFIGURATION=debug` 也走 Beta。在签名前通过 `Tools/stamp-build.py` 写入显示号 `FuyaoBuildTrain`、应用名与包名。特权助手标识、历史数据路径及权限不随应用渠道改动。`Tools/ec25.swift` 的归档默认使用实际包内的应用版本，IMS User-Agent 同样读取运行中应用的版本。关于面板版权行来自 `NSHumanReadableCopyright`（经 `Resources/{en,zh-Hans}.lproj/InfoPlist.strings` 本地化），可点击的 GitHub 与 AGPL v3 链接来自同目录本地化 `Credits.html`，两条打包路径都必须把它拷入 `Contents/Resources/{locale}.lproj/`。
- 交接材料与本地 QA 文件不入库。

## 产品定位与技术边界

- 原生 macOS 菜单栏工具，面向 Quectel EC25、兼容的 Baiwang USB modem，以及兼容的第一代 DJI Cellular Dongle（LTE USB Modem）。原生 transport 必须识别 EC25 `2c7c:0125`、EC21 `2c7c:0121` 和 DJI 原始 `2ca3:4006`。设置可在明确确认后于 EC25 与 DJI 两个身份之间切换 VID/PID，并保留模块报告的全部接口标志，复用备份、重启、双身份重连、验证和失败回滚管线。EC21 支持基础 AT 接入，USB 身份、组合接口开关和模块配置预设不得写入，也不得因共享的 QDC507 偏好启用该语音运行时。应用不修改固件或硬件配置，也不声称支持 DJI Cellular Dongle 2。
- 最低 macOS 26，Swift 6.2，使用 macOS 27 SDK；主应用基于 SwiftUI + AppKit，USB 通信使用 IOKit/IOUSBHost。优先使用 Swift 和 Apple 原生框架，密码学或底层协议确有需要时可使用 C；避免引入 Electron、Node、libusb 或其他会显著放大安装包的语言运行时。macOS 27-only SwiftUI API（item-based `confirmationDialog`/`alert`、`WritableDocument`）必须包在 `Group` 内的 `if #available(macOS 27, *)` 分支并提供 macOS 26 fallback（Bool+`presenting:` 对话框、传统 `FileDocument` 后台预读导出）；非隔离 struct 的属性默认值不得引用 `@MainActor` 类的 static（如 `fallbackDeviceID`），需要时写字面量孪生并注明对应常量。
- `ModemSessionCoordinator` 为每个物理模块拥有一个长期 `ModemStore`：USB 序列号/location ID 只负责首次定位 transport，连接后以 `AT+CGSN` 读取的 IMEI 作为模块的长期索引，并迁移当前选择、备注和解绑状态；每个 store 只串行化本模块的 AT、轮询、短信和通话操作，切换当前展示模块不得停止其他模块的后台会话。远程模式由唯一的 descriptor-less store 承担，不得把多个物理模块 store 变成指向同一远端的重复 session，也不得创建两个争用同一物理模块的无范围 USB session。
- 网卡状态、服务配置和启停、DHCP 恢复与流量采样须匹配当前直连物理模块。按 VID/PID 与 USB location ID 定位，缺少位置时只接受唯一匹配的 USB 序列号。远程会话的 USB 网卡须在直连宿主查看和管理。
- 设备能力、USB 接口编号、AT 指令、eUICC、SIM、运营商和网络行为会因硬件与固件而异。构建或自动测试通过不代表真实设备、运营商、eSIM 提供商、VoWiFi 或端到端短信已经验证。

## 技术依据

- 依当前源码选择工具，不能因本地安装情况引入与项目无关的框架。
- Apple 平台优先参考官方资料，当前 SDK、编译器诊断、实际运行和项目约束优先于静态建议。

## 界面与交互

- 凡涉及菜单栏、窗口、面板、通知、通话显示、控件、可访问性、动效、格式化或本地化，先完整阅读[界面与交互约定](agent-guides/界面与交互.md)。此附录与本文件均为项目规则，随实际改动维护，不另建过程台账。

## 核心功能约定

- 通话状态以 `CallStateMachine` 为准（2026-08-22 R8 收紧）：每通呼叫必须有 call epoch/identity。应用已跟踪到 incoming 后，只有同一 epoch 同时具备“用户明确接听意图 + `ATA` 被模块接受 + 匹配的 `AT+CLCC active`”才可进入 active；没有用户接听意图时，异常/歧义 CLCC active 必须保持 incoming，通知和接听按钮不得消失。应用启动时发现既存 active call 只能走独立 adopt 路径，不能放宽已跟踪来电门控。接听/拒接/挂断经 answering/ending 暂存，异步结果复核 epoch 与相位，旧呼叫结果不得影响新来电；通知只在用户操作受理、真实终止或 epoch 失效时按明确 reason 撤回。空闲/终态拨号页不得出现挂断按钮，挂断动作仅在 dialing/alerting/answering/active/held/ending 有效。
- 系统通知授权只在应用启动或设置中提前请求，绝不在来电发生时弹授权询问；投递前必须复查授权状态。来电/短信通知 request ID 与 `userInfo` 必须包含 IMEI 派生的模块索引，并以模块备注/IMEI 标明来源；多个模块的通知不得互相替换或误路由。前台横幅按模块抑制：独立窗口侧栏可见时仅抑制其中已有可操作卡的模块，popover 仅抑制当前聚焦模块，其他同时来电仍投递横幅；不得只看 `NSApp.isActive`。所有 `UNUserNotificationCenter` 访问仍须先过 `AppNotificationCenter.isAvailable`。
- 来电身份必须绑定 call epoch。裸 `RING` 后用 `250–500 ms` 有界窗口合并 `+CLIP`，再以同 epoch `+CLCC` 号码 fallback；联系人姓名通过已加载的异步 Contacts resolver 得到，不得在 RING 或状态栏点击主线程同步读取。通知、来电接管表面、菜单栏与通话记录共享同一身份派生器；后到号码/姓名用稳定 request ID 原位替换同一通知。只有合并超时仍无号码或协议明确 withheld 时才显示“未知来电/号码未提供”，旧 epoch 结果不得覆盖新来电。
- 号码展示与拨号值分离：保留模块返回的原始号码用于拨号/匹配；UI 对明确的中国大陆 11 位手机号补 `+86`，已有 `+` 或 `00` 国际前缀按国际格式归一，短号和无法安全判断的号码不得擅自补区号。
- 通话音频链路：模块端点按方向独立解析（`ModuleAudioMatcher` 带 direction，override 必须满足对应 hasInput/hasOutput）；实体麦克风候选必须排除模块 UAC 端点，系统默认输入若指向模块也不得回落使用，模块直连本机且没有安全实体输入时自动使用“系统音频”，远程管理仍不得静默降级。建链前必须过 `CallAudioPreflight`（麦克风权限拒绝只阻断上行并显式报错，不得以全零输入冒充成功）；各端点保持设备原生采样率，用有界环形缓冲和实时重采样衔接，不能再强制四端点协商单一采样率；重采样目标时钟以建链前解析的 nominal rate 路线计划为准，IOProc 的虚拟 ASBD 只描述缓冲布局并可作无效计划的防御性 fallback，不得在回调中用其采样率推翻路线计划；tap 实时回调只做短锁计数与转换（`AudioQueueGauge` 有界水位，超限丢弃计 overrun），不得访问 MainActor、写日志或无界分配；running 只表示 1 Hz 看门狗确认逐段帧流持续推进，必须另行展示信号能量以识别全零数字静音，engine.start 成功不等于运行中；后端固定 UAC，USB PCM 后端在确认独立端点前不得实现。
- 普通拨号键盘与通话中键盘共用同一组标准双频 DTMF 本地短提示音；通话中仍由 `AT+VTS` 发送网络侧 DTMF，本地播放失败不得阻断号码输入、拨号或模块指令。
- 原生 USB AT 接口必须在应用启动后自动探测和连接，不得要求用户先手动打开窗口；断连、重枚举和刷新不能把整个界面长期锁死。
- SIM PIN 支持解锁、锁定开关、修改和按 ICCID 的钥匙串保存；自动解锁必须受重试次数保护，不得记录或展示 PIN。
- 短信、通话记录与录音的内容身份按 eUICC EID 与当前 profile ICCID 隔离，IMEI 派生的模块 ID 只作为来源索引，绝不能进入内容主键；同一 SIM 从 A 模块移到 B 模块后必须读写同一历史，同时保留原记录的模块来源。模块备注、模块配置备份、流量等硬件数据则按 IMEI 模块索引隔离。模块的“解绑并删除”必须持久化阻止 USB 自动发现立即加回，删除备注和硬件关联但绝不删除 SIM 范围的短信、通话与录音；重新使用必须经过显式“重新绑定”。iCloud Drive 只做可合并短信备份，不把 CloudKit 设为强制依赖，也不得以同步成功替代本地持久化。短信归档为逻辑/传输两层（`SMSLogicalModels.swift`）：`SMSLogicalRecord` 是 UI/会话/搜索/未读/通知唯一数据源，未拼接完整的分片只留在 transport 层，不进 UI、未读或通知；逻辑 ID 不依赖合并正文。存量迁移和 iCloud 合并也必须遵守该边界：不得把旧 archive 的 modem `logical` 记录无条件并入可见层，必须先备份、按 transport/位置/拼接元数据重建或修复显示投影，且禁止只凭正文相似度删除消息；迁移回读校验通过后才切换，重复启动和多端合并必须幂等。当前实现为 schema v3（`SMSArchiveRepairer`：segments 权威 + logical 可见投影 + quarantine + idRemap，加载/同步/云合并统一走强证据重装配）；合并一律 tombstone-wins——Codable ISO8601 编解码把时间戳截断到整秒，全精度内存 `updatedAt` 不得压过磁盘/云端解码出的删除意图。会话分组、组内排序与未读统计由每个 store 的 `SMSConversationProjectionModel`（`store.smsConversations`）按“消息集合 + 本地化未知发件人标签”指纹去重缓存并在 store 变更后一拍主队列重算，SMS 视图只消费该投影，不得在 `body` 内重新分组。
- “完全删除”已解绑模块记录会移除用于阻止自动发现的持久 tombstone；仍连接的模块在本次 attachment 内临时隐藏，拔出并再次接入或应用重启后可作为新设备重新发现。该操作仍不得删除按 SIM 隔离的短信、通话和录音。
- 来电与短信横幅按“模块索引 + 表面可见性”抑制，不得回退只看 `NSApp.isActive`；短信只在当前选中模块的 SMS 表面可见时抑制，被抑制的短信不得标记已通知（用户已实时看到，永不迟补横幅）。所有通知投递者必须带 `AppNotificationCenter.isAvailable` 守卫——非 app bundle（xctest）下构造 `UNUserNotificationCenter` 会直接 signal 6。
- 应用同时支持直连设备管理和加密远程管理。服务仅绑定 RFC1918 局域网端口 `48525` 与 Tailscale `100.64.0.0/10` 端口 `48526`，不得有意暴露到公网；配对密钥保存在 Keychain，轮换直连端密钥应撤销旧客户端。
- 远程协议 v2 在 AT 请求/事件之外承载 NMEA 句子转发和有界通话音频帧交换；新增本地设备能力时必须明确实现对应远程路径，或在 UI 中标为仅本机，不得无提示降级。
- 远程模块配置导致 USB 重枚举时，客户端重连必须请求直连宿主修复完整 `ModemStore` 会话（USB、初始化、状态与事件订阅），不得只在 `RemoteManagementServer` 内重开底层 handle，造成服务端可用而宿主 UI/轮询仍离线。
- Mac 侧通话音频只使用原生 CoreAudio/AudioUnit、AVAudioEngine（适用时）、AVAudioConverter 和 AVAudioFile；标准模块端仍使用 QPCMV UAC。QDC507 固件声明支持但拒绝 `AT+QPCMV=1,2` 时，允许使用 2026-08-26 用户确认的唯一第三方例外：从 MaVo 固定提交 `0443dfdaf8aec086fd76ba2ee9152fd908114524` 经用户明确确认后下载可选运行时，必须使用 URLSession/CryptoKit，逐文件验证固定大小与 SHA-256，只缓存到 Application Support，绝不随仓库或应用 bundle 分发；使用原生 IOKit/IOUSBHost 最小 ADB 并绑定同一物理模块，强制 root、`uname -r = 3.18.44`、运行节点与 helper 所有权门控，运行时只写模块 `/tmp`，内核模块不得热卸载，真实通话由用户手动验收。`CallAudioService` 在 AT 命令管线之外独立运行。CoreAudio 字符串属性必须经 `AudioDeviceCatalog.stringProperty` 读取——厂商驱动可能返回原始 C 字符串而非 CFStringRef（本机 Baiwang 实测），直接桥接会段错误；稳定身份使用 `AudioDeviceUID`，`AudioObjectID` 仅在建链时重解析。模块端点必须优先按共同 IORegistry USB parent/location 归组，并以 CoreAudio stream scope 判定方向。HAL UID 是不透明标识，已知 UID 格式只能作为兼容回退；序列号回退必须经 USB 音频接口复核，并在未合并的物理设备中唯一匹配。直连模块的候选列表、手选和建桥使用同一物理归属；存在无法区分的同型号同序列号 AT 会话时，禁止路由音频。跨 Mac 与模块两个设备的上下行必须使用经真实双设备证明的独立路由（必要时两套 AUHAL/`AudioDeviceIOProcID`），不得把单引擎节点赋值或 `engine.start()` 解释为语音成功。running 必须同时有 Mac mic capture→模块 playback 和模块 capture→Mac speaker 的逐段持续非零帧；产品完成还要求远端真实可听。通话录音与铃声只存本机 Application Support（录音按 EID+ICCID scope 隔离、上限 100 条），不进 iCloud、不上传；通话音频不提供紧急呼叫保证，UI 须保留该边界说明。
- 模块配置的 Mac 完整模式只维护持久 USB 组合并必须保留 USB Audio 开，不得写入单参数 `AT+QPCMV=1`。标准后端的 UAC 路由是重启后失效的瞬时状态，每次拨号/接听前必须执行并确认 `AT+QPCMV=1,2` 返回 `OK`，读取失败或命令返回 `ERROR` 均不得当作音频已就绪；QDC507 运行时模式不得执行 QPCMV，必须在 active 后确认 D4 playback/capture 与 helper 路由均已运行才启动 Mac 音频桥。不得再引入任何关闭 UAC 的 Mac 侧预设，移动设备模式才允许差量关 UAC。
- “系统音频”通话输入使用私有 CoreAudio process tap/aggregate device，必须排除本应用自身播放并声明 `NSAudioCaptureUsageDescription`；当前仅支持模块直连本机，远程管理 UI 必须明确标为仅本机且不得静默降级。
- 新增携带号码或消息内容的 AT 指令时必须给 `ModemStore.send` 传 `ATLogPrivacy` 脱敏诊断镜像；PIN、APDU 等机密继续走 `sendUnlogged`。卡内电话簿只做 `AT+CPBS=?`/`AT+CPBS?`/`AT+CPBR=?` 只读探测，不选择存储、不枚举、不写入卡内联系人。
- 已移除 no-phone 构建分支，不得恢复 `EC25_NO_PHONE`、`Package.opensource.swift` 或旧的无电话版打包流程。

## eSTK / eUICC

- eSTK 与 eUICC 是实验功能，不保证可靠性、兼容性、可用性或数据完整性；任何文档、发布说明和 UI 都不得弱化该提示。
- 应用打包 patched lpac 2.3.0 源码构建出的可执行文件，通过 ndJSON stdio bridge 与原生 EC25 APDU transport 协作；用户不需要另装 lpac。不要把“无需单独安装”误写成“不使用 lpac”。
- APDU 优先使用 `AT+CCHO` / `AT+CGLA` / `AT+CCHC`，必要时回退 `AT+CSIM`。普通 SIM 仍保留 eSTK Tab，进入后以原生不可用状态说明“当前 SIM 未检测为 eUICC”、实验边界、影响和重新检测入口；检测到 eUICC 后自动获取并刷新信息，不要求每次手动刷新。
- Profile enable/disable 等操作可能已在卡端成功，但随后重新初始化或刷新失败；处理结果时必须区分“操作失败”和“操作成功、后续刷新失败”，并在切换后等待卡重新就绪再刷新，避免向用户报告相反状态。
- 功能对齐以当前 `Docs/ESTK_FEATURE_PARITY.md`、vendored lpac、EasyLPAC 与 OpenEUICC 参考快照为准；Android 专属 LPA、Telephony、Shizuku/root、DSDS/MEP、OMAPI 和 SIM Toolkit 转发不得伪装成 macOS 已支持功能。
- activation code、confirmation code、APDU、bound profile package、原始 HTTP body 等可能包含敏感信息；诊断日志必须脱敏，重置或删除操作需明确确认并保留恢复提示。

## VoWiFi

- VoWiFi 是应用内实验客户端，目标是管理连接并通过 IMS 接收短信；它不是 macOS 系统 Wi-Fi Calling，不接管系统流量，不创建系统 VPN，不提供语音或紧急呼叫。
- 实现范围包括 USIM/ISIM、AKA、IKEv2/EAP-AKA、ESP NAT-T、P-CSCF、IMS 注册与 IMS SMS。优先 Swift，底层密码学和协议桥接可使用 C；不得为复刻参考项目而引入不必要的完整外部语言运行时。
- 特权 IKE 通道与网络服务操作统一通过带请求校验的 `EC25SystemHelper` SMAppService daemon；旧 `EC25IKEHelper` 只保留为迁移 fallback 和回滚路径，不得重新作为首选后端。ad hoc 本地包只能验证 bundle 结构，不能替代正式签名分发包上的 helper 注册、批准、升级和卸载验收。
- 运营商配置、ePDG、SIM 内容、NAT、证书和网络策略均可能导致失败；不得把实验室连通、单次注册或构建结果写成运营商兼容和消息可靠性保证。

## 文档、许可与发布

- M 从 0 起依次对应 A、B、C 至 Z、AA，P 不换 Train。发布后首批把上次正式版本、完整构建号和数字计数写入 `FuyaoBuildBaseline`，同批复用计数。用 `python3 Tools/stamp-build.py --lint` 预检两渠道，发版前取全正式标签并执行 `--release`，签名后用 `--verify <包内 Info.plist>` 核对实际渠道。

- GitHub Actions 在发往 main 的推送和面向 main 的 PR 中运行 arm64 测试。仅当推送到 main 的最新提交标题精确为 `chore(release): <对外版本>`，且应用 Info.plist、双语更新日志、测试和打包均通过检查时，才为该提交打标签和发布 Release。发布提交、更新日志、归档名及标签使用相同的精简展示版本。
- 项目文档采用与用户其他 GitHub 项目一致的中英文并行结构：英文入口 `README.md`、简体中文 `README_ZH.md`、英文 `CHANGELOG.md`、简体中文 `CHANGELOG_ZH.md`。四份文档保持结构和发布事实对应，顶部提供语言切换；内容只描述已确认功能、要求、构建、架构、数据隐私、实验边界和第三方来源。
- 项目许可证为 GNU AGPL v3；vendored lpac、EasyLPAC、VoWiFi 参考和其他第三方内容必须保留各自的 LICENSE、NOTICE、REUSE 与来源说明。不得把早期参考项目描述成当前项目主体，也不得删除上游归属。
- `Docs/Assets/` 保存 README 使用的图标和截图；更新视觉资产时保留正确比例、可读性和英文 alt text。
- 发布产物统一进入被忽略的 `dist/`；源码仓库不得提交 `.build`、DerivedData、`.app`、DMG、ZIP、签名材料、日志、FinderInfo、`.DS_Store` 或嵌套 vendor `.git`。
- 发布包和发布验证只面向 Apple Silicon `arm64`；不编译、不合并、不验收 `x86_64` 或 Universal 二进制。
- 本地包使用 ad hoc 签名且未 notarize，不得描述为已具备公开分发签名或 Gatekeeper 发布资格。

## 构建与验证

- 测试文件按稳定业务领域组织，不使用 `R6/R10/R19`、工作包编号或修复轮次命名。共享同一源码边界的少量小测试合并到领域套件，避免为一两个简单断言单独建文件；状态机、协议解析、持久化迁移、并发音频和窗口几何等高风险边界继续保持独立覆盖。测试应验证稳定外部行为，不锁定旧 SDK 中某个符号必然不存在、内部缓存次数或其他非契约实现细节。
- 优先使用仓库现有流程，不手工拼接应用包：
  - 测试：使用 README 中带 macOS 27 SDK 与 Swift plugin path 的 `swift test` 命令。
  - 打包：`./Tools/package_swiftui.sh`，产物为 `dist/EC25 Toolbox.app`。
  - 发布归档：打包后运行 `swift Tools/ec25.swift release --no-build`。修改 `Tools/` 下打包/发布脚本后必须实际执行对应入口验证——接线或编译通过不等于入口可用（2026-08-22 实测修复过 `Tools/ec25.swift` 的 `URL.path(relativeTo:)` 编译错误，该入口此前从未真实执行过）。
- 避免重复编译。一次与改动范围相称的测试或打包验证通过后，不在文件和状态未变化时机械重跑；UI 调整由用户明确表示自行检查时，只做必要的编译验证并说明未进行视觉验收。
- 打包/发布脚本不得写死机器特定的 Xcode 路径：`build_lpac.sh`、`package_swiftui.sh` 的 `resolve_developer_root` 与 `Tools/ec25.swift` 的 `developerDirectory(sdkVersion:)` 按 `DEVELOPER_DIR` → `/Applications` 标准安装 → `xcode-select -p` → `外置卷的 Applications 目录` 中的 Xcode 的顺序自动定位，候选必须具备 Xcode toolchain 与 `MacOSX27.sdk` 或 `MacOSX27.0.sdk` 才有效；zsh 函数内用 `setopt local_options null_glob` 防止 `/Volumes` glob 无匹配时整个数组赋值中止。
- 打包脚本必须继续清除扩展属性、应用 ad hoc 签名并执行 `codesign --verify --deep --strict`；历史上 FinderInfo/xattr 污染曾导致 bundle 签名和 SwiftPM 资源构建失败。
- 涉及 USB、SIM/eUICC profile、远程连接、Tailscale、运营商网络或 VoWiFi 的结论必须标明是否做过当前硬件/网络实测；没有设备证据时只报告静态检查、测试或构建结果。

## 规则维护

- 只记录可公开的项目约定，使用仓库相对路径和脱敏示例。个人设置、真实设备标识、凭据、内部地址及现场运维记录留在仓库外。提交前核对差异及引用文件，保留必要的验证与安全约束。
