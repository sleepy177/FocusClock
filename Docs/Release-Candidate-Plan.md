# 知序 iOS 发布候选验收与上架门槛（2026-12-26，北京）

这是一份**执行清单，不是已上架证明**。截至核查时，开发源在 `sleepy177/FocusClock` 的 `work/mori-life-system`，稳定 main 不动。用户目标是 2027-01-01 08:00 前达到尽可能完整、可正式提审的候选版本；真正提交还依赖本人选择、签名、实际设备和服务合规。未经本人明确授权，不创建/购买账号、不提交、不发布、不迁移旧混合历史、不部署 Worker、不启动模拟器/自动demo、不把未授权的个人联系方式用于公开页面。

## A. 当前可交付证据与边界

| 项目 | 已有真实证据 | 仍需实际验证 |
| --- | --- | --- |
| 当前源码及构建 | Source `3a6416610b4eb05ea7a09b1a4325bd658b4a284f`；[#819](https://github.com/sleepy177/FocusClock/actions/runs/51926319118) 两实际job success，真实Apple Silicon Xcode27.2/iPhoneOS27.2 ARM64 Release132s，唯一实际 [artifact17903278825](https://github.com/sleepy177/FocusClock/actions/runs/51926319118/artifacts/17903278825) IPA136375983 bytes，SHA-256 `7d8d6e0347fd01f826f9e7d6e028f41fa9470dbb35fa85340fc46f0c42d55ab5`；外ZIP SHA `fa2e7c44cc69f617ea3644a957fbfdbc06e0801035a0f42a27fe812e3c90f2dd`，双CRC、两ARM64未签设备1.0/build819、两SDK27.2/min17、双隐私/15表135值/Metal93664/双FP32模型权重与之前完整相同及MIT；已存Library且主Dot已实际向用户发owner Library链接与GitHub备用，超过20MiB原生附件限制。真实Mac新增336+423+4合成、79自动路由/回复边界、115双CPU本机及隐私历史均通过。 | 经实际签名的正式archive；只供现有自己签名/测试流程。 |
| 系统/硬件 | 实际设备SDK27.2/min iOS17，两个App目标iPhone/iPad family [1,2]、arm64、iPhone肖像与左右横/iPad四方向；HealthKit 仅主App entitlement且不设强制安装 capability；主App Live Activity Info 声明；App Group `group.com.focusclock.user.app` 两边声明；未设 ATS 任意传输或后台常驻。 | 用户真实签名 entitlement/provision、App Group双端读写、系统健康许可/设备支持、动态岛/锁屏、老系统fallback真实行为。 |
| 本机可靠性 | 真实Mac非模拟器宿主覆盖计时/终止journal、先存后显示、跨owner/历史、独立任务、普通时长轮合并、针对签名Widget的闲置计划绑定25合成存储回归、31真实raw历史删除/重启、30实际普通用户导出及安全暂存、健康日期和派生域、照片ImageIO、聊天受保护文件、离线双BGE CPU及回复限额；参考几何静态、55实际Mac CoreText/历史、114实际局部折缝/侧栏及14外边frost合成通过（五语真实字体与局部几何，不是iPhone或Duo真实UI）。 | 真实 App/Widget owner、断电/锁屏/重启、权限变化、真机内存/延迟、系统通知送达及实际视觉。 |
| 隐私 | 两包内PrivacyInfo；App UserDefaults 自有/同组、Widget仅同组；当前Health读取及派生仅当期本机内存，旧混合状态不能猜来源；明确线上接收方及同意，无自动上传健康/专注/任务，拒绝、撤回、独立清本机历史；新增明确范围普通记录/任务用户主动系统导出及同IDraw验证后删除（真实Mac回归及实包通过，真机待）。 | 实际签名文件保护/备份属性、已有旧系统备份/混合字段处置、生产日志/留存/云端删除流程、正式隐私公开URL和准确标签。 |
| 视觉与无障碍 | 真实源保持主题环、四主页面直接切换、原生日/周/月以及新建任务同源展开、通知等高融球可逆、Mori整球光学入退/44短刻线思考/健康吸入/竖条停靠/柔光/渐进模糊；长历史实际LazyVStack与等值视图，App真实public SwiftUI privacySensitive；#813月内12个柱按实际字宽等列、仅宽度不足用横向滚动、历史两入口窄/AX与任务同250pt适配、周AX系统字号，原普通视觉及真实单一NativeSwipeRow不变；#814真实27.2/iOS17，公开ReservedRegion与系统bar edge、单一持久安全pane及物理safeArea外边frost（不含整Header/Dock/composer）、旧全部动效源码保留；#819针对用户两段真实设备录屏源修正同源墙纸/物理模糊、独立物理viewport、透明健康tile入退、原生真实日期来源R角、同一玻璃与全输入长按/物理可打断、自动路由不暴露手选及同实际动作一个入口；完整宿主和设备编译已验。 | 已安装目标设备的暗浅/大字/窄分屏/真实手势/VoiceOver/减少动态，不把符号、静态标量、CPU或过往不同版本的单次演示当当前帧率或最终视觉认可。 |
| 离线/在线 | 本机中英文固定BGE+有限专注意图/模板，实际模型相关权重/许可和CPU/存储101例验证（含实际未读尾句拒答及五语、安全暂存/迟到清除）；真实在线客户端同意、取消、来源隔离、有界响应，默认选项可能显示在线但没有同意不发。 | 本机iPhone GPU/NE与长会话；线上生产服务成功/延迟、真实安全/预算/用户权利和是否纳入首发。 |
| 参考/内容权利 | 当前 Assets 实际仅AppIcon，未把用户视频/image作为界面贴图。DistortionWavesKit MIT vendored并打包其许可、上游tree `3c1c839d...`；BGE中英分别锁定 `BAAI/bge-small-zh-v1.5` 与 `bge-small-en-v1.5` 权重校验及MIT许可。 | 正式图标实际内容权利与素材（若使用）核对；截图必须是当前真实已签目标，不能复制参考设计作者素材。 |

说明：当前实际GitHub #819 artifact到期2027-01-09T09:15:30Z（约14天），Library另存经验包的同一IPA；中国网络/下载速度不能保证。不要混发CoreML暂存或workflow日志。任何后续源码修复只在有证据时合并构建，不为了运行、参数或Docs重复打包。

## B. 本人决定的 P0 上架门槛

| 门槛 | 要选什么 / 做什么 | 当前真实状态 |
| --- | --- | --- |
| B1 开发主体与付费 | 个人或真实组织；本人完成Apple Account/2FA、法定身份、账号注册与正式签署协议；是否加入付费Apple Developer Program由本人决定。 | 过去使用免费签名/未购会员；Apple个人或个体卖家可能显示本人的法定姓名，组织需真实法律主体及授权。年费官方99 USD（可用本币地区按实际结算），不替用户购买或输入虚假身份。见 [Apple enrollment](https://developer.apple.com/help/account/membership/program-enrollment/) 。 |
| B2 分发签名/标识 | 在**已授权本人Team**检查显式 `com.focusclock.user.app`、`com.focusclock.user.app.widget` 是否可注册；注册并赋同一Team的App Group，主App启用HealthKit；分别正确分发签名profiles。若已有不同Team或ID，需先决定迁移/更新路径并保护旧数据。 | 现项目的标识/entitlement是代码事实，不证明已由该Team拥有或真正授予。免费签名不具真实App Group时实际Widget必显示诚实降级，不能靠强行伪同步。官方 [App ID](https://developer.apple.com/help/account/identifiers/register-an-app-id)、[App Group](https://developer.apple.com/help/account/identifiers/register-an-app-group/)、[Capabilities](https://developer.apple.com/help/account/identifiers/enable-app-capabilities)。 |
| B3 签名Archive和验证 | 授权可用Mac/Xcode环境、在同一候选源码生成Xcode project，真实Team做distribution Archive；Xcode Organizer Validate App或实际上传检查。先签名测试/真实设备清单，再经本人授权是否TestFlight及正式提交；不先发布。 | 当前实际CI是 `xcodebuild -sdk iphoneos ... CODE_SIGNING_ALLOWED=NO`，不是可上传签名archive。现官方上传最低Xcode26及iOS26 SDK；2027年4月另要求SDK27，target15+，提交时复核。参见 [SDK要求](https://developer.apple.com/support/upcoming-requirements/requirement-20260428a/)、[提交](https://developer.apple.com/app-store/submitting/)、[Archive验证](https://developer.apple.com/documentation/xcode/distributing-your-app-for-beta-testing-and-releases)。 |
| B4 发布区域/线上范围 | 本人决定首发大陆、其它地区或逐步发布，是否含实际生产在线AI；若选择真正不提供生成式服务的独立本机候选，也须实际核功能/申报，不能用默认关闭在线掩盖可用聊天。 | 当前开发候选同时保留可选线上与独立本机，不擅自关闭功能或限制地域。大陆和线上门槛详见C/D。 |
| B5 公开隐私及支持 | 确认最终事实、审核 [现有政策与商店资料草稿](AppStore-Submission-Draft.md)，本人决定可公开的真实支持联系方式/站点；发布可访问的隐私政策，同一最终URL在App内及ASC可访问，设置保留现有隐私与撤回/清除入口、普通记录任务导出。 | 当前App内说明不是最终公开政策URL；Apple所有App要求隐私URL，支持URL应给实际可联系信息，不能擅用主人的私人邮箱/电话/住址。支持删除/查询请求流程需真实服务方；[隐私管理](https://developer.apple.com/help/app-store-connect/manage-app-information/manage-app-privacy/)、[支持及版本资料](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information)。 |
| B6 商店真实表单 | 实际App record、SKU与最终本地化名称（现系统品牌“知序”）、类别/副标题/关键词/说明、定价/销售区域、年龄问卷、内容权利、审核联系人和实测说明；声明真实第三方/隐私数据。截图只用实际最终签名UI或本人另授权，不自动demo。 | 尚未创建或检查实际ASC产品记录、名称占用、年龄级别、是否支持所有可访问性标签、正式签名的实际截图/审核结果。 [App信息](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information/)、[年龄问卷](https://developer.apple.com/help/app-store-connect/manage-app-information/set-an-app-age-rating)。 |
| B7 出口与地区额外合规 | 最终实际二进制及官方问卷确认加密出口、所选地区额外要求；若选择欧盟，按实际trader身份和法律要求提供必要对外联系方式；不代填虚假声明。 | 现开发源HTTPS/系统Data Protection，静态未发现自带CryptoKit/CommonCrypto/OpenSSL加密实现，实#809 IPA未设置 `ITSAppUsesNonExemptEncryption`。Apple说明仅系统内置加密可无需文件，仍须最终本人确认加密用途/地区及ASC问卷再决定Info/文件，当前不擅设false。 [出口文件](https://developer.apple.com/help/app-store-connect/reference/app-information/export-compliance-documentation-for-encryption)、[地区信息](https://developer.apple.com/help/app-store-connect/reference/app-information/app-and-compliance-information/)。 |

## C. 生产Mori服务及真实数据事实（未授权部署）

源设置的默认线上HTTPS为当前项目Worker，设备允许用户选择真实自定义HTTPS接收方。真实本机可答始终本机；仅确需线上时按当前实际地址取得新的自动辅助范围明确同意，旧手动许可不足，取消/撤回/接收方变化不得继续；仅带允许范围内确切已提交用户消息/同接收方已标记线上对话，真实用户文本自身仍可能含个人资料。单次回复有实际128KiB解码/12,000 UTF-16边界，无cookie/cache/credential存储假设，旧记录隔离，本机离线完全独立。实际源Worker `/health` 无条件JSON成功，不能证明上游; `/chat`仅按IP限频（当前源和部署实际配置需正式复核），没有可证的认证/全局成本或每用户稳健配额。源不显示主动请求正文日志不等于生产零日志。

- [ ] 真实生产配置、Cloudflare访问/IP日志及留存、DeepSeek实际模型/用户文本处理/保留/删除/地区和正式服务协议；确定用户对线上文本和副本的权利渠道。不能根据本机删除或项目源码推断服务端删除、零留存、无关联。
- [ ] 分发前经过授权的服务端滥用/成本控制设计及真实上线验证，不能把secret嵌入客户端；保护用户与本人费用。当前不访问真实账户/secret、不更改 `worker/**` 或部署workflow（其push会实际触发生产部署/烟测），不调用真实在线入口。
- [ ] 正式审核若包含线上Mori，仅在实际服务、安全和合规证据到位且经本人授权后使用无真实隐私的合成短句检查成功、拒绝、取消、超时、真实接收方变化、撤回、远端数据权利说明；现 `/health` 或Mac主机成功均不等同。
- [ ] 隐私标签按实际服务和第三方表单确定。当前App manifest为Other User Content、不linked/not tracking/app functionality，Widget无收集、双源无广告分析；不能由此证明生产文本、IP、身份关联及跟踪真实状态。官方 [App Privacy Details](https://developer.apple.com/app-store/app-privacy-details/) 和[App Review 5.1](https://developer.apple.com/app-store/review/guidelines/)（第三方AI明确同意、健康数据限制）。

## D. 中国大陆为独立准入，不等同普通 App Review

官方 [Apple China mainland compliance](https://developer.apple.com/help/app-store-connect/manage-compliance-information/view-china-mainland-compliance-information/) 12/26复核：AI生成/合成服务与适用安全评估分开申报；如提供聊天等服务，须有真实获批LLM或算法备案信息及实际被授权主体、相应第三方授权使用材料；适用安全评估者须证明及报告，审核批准但地区验证失败仍可能仅其它已选地区可用。另 [网信办公告 2026-11-20](https://www.cac.gov.cn/2026-11/20/c_1796918603542950.htm) 明确直接API使用已备案模型的应用/功能由地方网信办登记，并显著公示所用模型和备案/上线编号。

- [ ] 本人选择实际首发地区和上线主体。现在大陆未获可证合规，不因用户在大陆自动声明“已通过”；现源 `deepseek-flash` 别名并不证明特定实际部署模型、备案覆盖、授权对象或本应用登记。
- [ ] 如选大陆，先核实际模型路由、备案/登记号、授权开发主体及使用协议、地方登记、适用安全评估和ICP；查真实DeepSeek公开指引与提供者正式文件。API key或公共协议不能替代Apple要求明确主体授权。不能用默认关闭在线、隐瞒聊天或虚假姓名/IP绕过。
- [ ] 如本人先选其它可用地区，仍核实际数据合规/服务/签名；大陆待取得必要证据和本人地区选择。若选择独立非生成式候选，必须从真实功能和适用规则重新审计，不能预先判定无AI或擅自删当前Mori功能。

## E. 健康、旧数据与正式隐私复核

- 当前健康只独立明示授权后读睡眠、静息心率、HRV、活动能量和已说明窗口；当前八查询同当地日/时区，跨日/时区过期释放，保留原4刷新入口、当前自评/状态建议，原始值和新HealthKit推断不进入普通历史及普通偏好，不传在线、不写健康记录。HealthKit成功请求不证明实际可读。
- 历史旧版可能在普通 `SessionRecord.stateRaw`（手动与健康推断不带来源）和旧Mori普通偏好中保留粗略状态/倾向；已有系统备份不知、不能回溯保证清除。当前不自动删除或猜来源重写，普通专注历史的备份政策保持。 [Apple 5.1.3(ii)](https://developer.apple.com/app-store/review/guidelines/) 的个人健康信息iCloud限制仍需处理；[Apple backup exclusion](https://developer.apple.com/documentation/foundation/optimizing-your-app-s-data-for-icloud-backup) 是系统指导、重写可重置、无法保证永不进入任何备份。
- 本轮普通记录/任务导出仅本人明确选择，真实文件JSON schema1/Unix毫秒，排除全部历史stateRaw、HealthKit、认知负荷、其他域与恢复原件；选择云盘可能同步，本人文字可能本身含私人信息，不自动上传。不作为旧混合字段处置/备份迁移。普通有效canonical只清安全UUID完全相同暂存；独有/未知保留。显式清本机Mori有前检/晚残留结果，不清旧备份或服务方。
- 如实际存量需要迁移：先本人明确方案和权限，在受保护且每次设置系统备份排除的本机位置精确保留原始文件/旧偏好/损坏备份，检查实际属性和读回，任何失败保原样，独立准备普通历史不含未知Health派生字段的候选，明确恢复/删除途径并实际签名设备测试。不能擅自实施、不能称以前系统备份已删除；正式隐私政策说明现状和限制。
- 已核双PrivacyInfo的UserDefaults公开理由：App自身数据CA92.1及同App Group 1C8F.1；Widget仅同Group 1C8F.1。Apple [理由列表](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitypereasons) 当前语义一致。实际Widget源码非appex才允许标准默认值fallback，实#809二者 Mach-O均有 `_objc_msgSend$standardUserDefaults`，这是共享源的运行时分支非证明实际extension读写标准默认值；可在正式签名候选编译条件明确隔离extension fallback，复核真实privacy report及验证结果，不为无证据的原因声明或小改反复打包。App直接链接CACurrentMediaTime用于视觉，不见官方列出的mach_absolute_time/systemUptime、stat/fstat/lstat/getattrlist等直接符号（检查实际Mach-O符号表，不能仅按字节子串）；照片读的是本人选中及本机临时文件的大小/类型，不见creationDate/modificationDate列出的API直接调用。正式Archive实际隐私审计仍须做，不自行增加虚假理由。

## F. 可执行真机验收（本人选择的签名测试机，全部合成数据；不清除已有用户数据、不发真实健康信息）

先记录**实际安装build号、源commit、设备/iOS版本、签名方式与能否App Group**，问题附可观察复现步骤。不要把未签ipa或Mac host计为真机通过。主机已有确定性故障合同，但设备测试仍必要。若某硬件不具灵动岛或健康数据，不将空结果误判为权限拒绝。

**核心任务验收优先级（12/26 用户新[UX设计参考](Interface-QA.md)的项目自身推导，并非视频课程总结）：** 先验证第1–4项真实「首次打开且可跳过健康与线上授权 → 辨识时长/可选任务 → 成功开始 → 暂停、后台或重启后恢复 → 正确结束并记录」完整路径；另验证第5–11项的真实可用性、无障碍、故障时保留状态与用户自主控制。人工观察实际操作步骤、首次成功计时耗时、可复现阻断/恢复即可，不新增默认事件追踪、分析SDK、隐私行为采集/自动上传，不用动效数、在线次数、授权率或停留时间替代真实价值。用户主动使用洞察或Mori/健康才检验下一轮节律建议是否有帮助；拒绝、关闭、撤回仍可完成核心路径。Duo新目标须专用真实物理设备/签名：外屏compact、内regular平展横竖、书式/桌式半折及分屏，原计时owner、任务/洞察、Mori真实草稿/键盘/健康吸入和全部动画不因窗口变化丢失；系统侧边rail/ReservedRegion避相机铰链、顶部状态区和Dock/输入外侧连续模糊且正文透亮；普通旧手机/iPad从iOS17起一样可完成。#813旧26.5仅兼容运行，#814真实已通过27.2设备编译/实包与114+14几何；尚未实际物理Duo设备验证，不称已完全优化或可声明Duo徽章。对用户另一条[Smooth Option Switcher](https://github.com/zhoulinhua0-star/smooth-option-switcher)参考，仅在原实际互斥选择验收正↔倒、日→月→周连续快速反转、真实选中和实际数值/内容同步、五语长标签、键盘/VoiceOver、窄屏/Reduce Motion及任务日期原曲线；四主Tab仍硬切，不添加跨页新动画。保留之前用户明确认可的视觉和动效。待签名物理设备真实验收，现有编译/宿主证据不等于业务结果。

| 顺序 | 实际操作 | 预期，失败如何记录 |
| --- | --- | --- |
| 1 基础安装 | 现有辅助安装路径使用最近实际核验IPA；尽可能不覆盖重要旧资料，确认设置build号。离线、不授Health或线上许可。 | 专注、任务、洞察、设置正常可用；无强制账号、授权或上传。记录签名限制实际原文。 |
| 2 计时与轮盘 | 普通倒计时连续选1、25、720min等，两个轮实际拖动、VoiceOver调整；确认/关闭/切页/后台再回，记录最终值；切正计时及恢复。 | 主App本机实时数值即时，既有轮错位不应重现；仅已提交最终值用于共享空闲计划。真实用户Start用该最新选值；App/Widget若另一个已开始，不覆盖真实owner。 |
| 3 暂停/结束/重启 | 合成1min倒计时，开始→暂停10s→恢复→退出重进；一次自然结束、一次小于10s手动结束、一次超过10s手动，休息段。 | 实际剩余时间绝对时钟，暂停稳定，结束身份与记录秒数正确；<10s/休息不增加专注历史，>=10s正常入一条，拒绝重复。记录失败弹窗，不要求用真实用户资料模拟存储损坏。 |
| 4 任务和历史归属 | 创建合成任务，改名称/完成/截止/颜色/时长；从任务选中再解除。实际绑定任务开始后编辑下一轮或完成任务。 | 当前真实会话不可被改归属，结束记录保实际标题快照、已分配/未分配的洞察聚合；普通轮保原选值。任务保存失败保草稿、不假成功。 |
| 5 widget/实时活动 | 仅在已签App Group验证时添加今日汇总和开始小组件，App及Widget分别开始/暂停/恢复/结束，锁屏/灵动岛或不支持硬件，重启；签名Widget已展示A/25min时App换B/60min，再点尚未刷新旧Start，更新后再点。 | 显示与真实存储一致，绝对时钟没有一秒全局刷新；一个逻辑ID无重复历史、Activity不残留旧owner、锁屏遵循系统材质及隐私；新产品绑定的旧timeline Start不能启动B或影响活动owner，更新后才可启动当前实际计划；不将旧安装遗留无参缓存冒充新绑定。免费签名没组则Widget显示真实不可用，不假交互同步。 |
| 6 到点提示 | 默认关闭；本人主动开启说明及系统权限，用合成1min倒计时分别前台/后台/锁屏、暂停/手动结束/禁用，观察。 | 只有实际倒计时安排单次本机提醒；无重复前台声/通知、不保留已终止旧提醒，系统静音/Focus/投递不保证。 |
| 7 任务胶囊/日周月 | 四Dock快速直接切换、进入实际日期日/周/月记录详情及返回；三任务操作、历史左滑、来回/中途撤销/深拉/二次确认、纵向滚动。合成12时段长短数值、五语及320/正常宽/宽屏/iPad分屏/AX；两历史长标题日期归属与时长、周AX日期与时长。 | 既定无白扫、主题背景连续、原生共享展开、通知玻璃拉丝与同高圆角、操作实际独立热区。不误完成/误删/误切页、遮罩及裁切无异常；月内图所有12柱真实等宽/基线、字值不截，足宽可完整不滚、仅不足横滑且页面垂直滚不被拦；两历史普通位置不变、窄/AX分层不挤压，实际Delete仍与本行等高；周七条及日期原生转场保留，AX文字实际可读。 |
| 8 Mori & 键盘 | 初入显示真实健康卡与球/输入；直接发送真实本机可答合成中英文专注短句和超过本机94正文token的长句（结尾改问题），验证本机优先与拒绝/许可确需线上后的真实范围，实际发送、取消/离开后重入，长回复滚到首行；中文IME、不完成候选不发；多行、键盘收起、长按真实未编辑输入框停靠竖条（没有附加横条）及点回位。 | 用户定稿完整球穹光入退、实际发送健康吸入、真实思考44径向短线而非假延时、回复/错误/取消归位。历史全保留、明确入口、草稿/IME/键盘真实可用、停靠视觉与独立点击区正确；长消息/检测到不支持语言显示当前五语本机能力边界、拆短或确需线上新明确隐私授权，不根据截断前缀给确定建议、不默认联网。不要为观察思考人为延时。 |
| 9 健康和语言 | 若本人选择授予，可先用专门测试环境；拒绝、部分/无数据、撤回、默认不读及手动刷新。实际五种App语言间切换同一有效估计；跨日/时区额外用专用测试机、无需本人主机改系统时间。 | 当前范围准确、过期不复活、不额外读取，拒绝不惩罚，理由五语即时切换，手动评估独立。历史不新增健康推断，不把真实健康显示复制到外部。 |
| 10 照片/主题/可访问性 | 合成背景图正方/竖/EXIF旋转，取消/更换/删除确认、深浅/主题色与iPad分屏；真实VoiceOver、较大字体、Voice Control（如果考虑声明）、减少动态、对比度及非颜色区分。长本机历史用合成消息检查滚动/首行/系统隐私上下文。 | 用户已有视觉定位和瑞士排版纪律、圆环、顶部/底部渐进模糊、原生物理反馈不退化，不掉字或拦触，背景选择不误读/删除旧图；正式无障碍标签仅按共同任务/目标设备实测。[Apple Accessibility Nutrition Labels](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/overview-of-accessibility-nutrition-labels/)及[具体评估](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/sufficient-contrast-evaluation-criteria)。系统隐私标记不保证截图/录屏保护，不称当前真机FPS已经测过。 |

| 11 本机数据自主权 | 在合成测试记录/任务上验证用户确认删除且旧owner仍待同步时行保留，并在实际同步后再次确认；设置隐私与数据普通JSON导出先取消、再主动选本机位置，核真实字段/Unicode/时间，传输选择不误；另用合成Mori历史确认清除，重入/取消/晚回复。 | 不误删其他owner/任务或复活已删记录，真实未核存储有重试；导出仅已保存普通记录/任务、无健康/stateRaw/认知负荷/聊天照片设置/恢复件、旧未知保留、不伪完整备份。文件由用户选择，取消无App持久导出；Mori空canonical后未核旧暂存独立提示，旧备份不声称删除。不要触及真实用户数据、服务或旧历史迁移。 |

**验收方式：** 汇报每一项“实过 / 失败与实复现 / 无权限或未测”，分开iPhone/iPad/低版本系统fallback。原用户名、对话、照片、健康值、密钥无需提交；真实录屏只有本人明确请求时另做一次，不开启后台自动化制作。

## G. 可立即安排的顺序

1. 用当前已核验IPA做A/F不涉及正式账号/付款的部分；本人选择何时签名及测试，不需要未授权生产调用。
2. 按B1/B4确定是否入正式开发者计划、正式发布范围/地区与合法主体及可公开支持信息。任何账号、费用、公开链接/发布另获授权后再操作。
3. 同时准备C/D的生产及区域事实、E的存量决定、现有商店资料草稿；不让未经核实的主体模型、服务承诺或旧备份冒充已完成。
4. B2/B3正式签名环境可用后做真实archive/Validate App，与F实际签名设备验证合并；发现真实阻断才针对修复，不为Docs/小参数重复跑设备构建。
5. 完成B5/B6/B7，经本人确认最终版本/公开政策/服务/地区和App Review资料，再决定是否TestFlight或正式提交。目标日能给出真实候选及实证，不代表Apple当天必通过。

最后静态核查未读取个人记录、支付、账户凭据或真实远端，未改main或部署。仅这些门槛通过后才可以说正式“可提审”；用户来日反馈前冻结无意义新构建，明确有证据的缺陷仍继续处理。
