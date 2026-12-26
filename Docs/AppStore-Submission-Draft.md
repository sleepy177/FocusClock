# 知序 · App Store 提审材料候选

> 当前已核#819的未签设备候选（真实iPhoneOS27.2，Duo优化声明仍须真实签名设备验收）（非正式Archive）、签名真机验收、正式公开政策/支持、生产服务、旧健康混合字段与大陆独立准入门槛见 [Release-Candidate-Plan.md](Release-Candidate-Plan.md)。以下仍是提审草稿，不是已发布政策或已核服务事实；本人确认公开信息和实际地区/服务方前不得发布/代填。
**2026-12-25，北京；未提交、未发布、待实际生产配置与签名复核。** 这份材料适用于当前 iOS 开发分支的功能，不是公开隐私政策或 Apple 审核通过证明。不得将未签名的 Sideloadly 安装包上传为正式 archive；不得将下述待确认项目填写成事实。

## 一、商品页候选

| 字段 | 简体中文 | English candidate |
| --- | --- | --- |
| 名称 | 知序（最终已有用户选择；App Store 名称占用待查） | Zhixu (localization candidate only, not a new approved brand) |
| 副标题 | 找到适合自己的专注节奏 | Focus at your own pace |
| 推广文案 | 给专注留出一点从容。计时、任务和记录简单相连，了解自己的节奏，也允许自己休息。 | Make room for focus and rest. Connect timers, tasks and personal insights without losing your own rhythm. |
| 主要类别 | Productivity（效率）候选 | Productivity |
| 关键词 | 专注,计时,番茄钟,任务,学习,效率,复盘,时间管理,休息 | focus,timer,pomodoro,task,study,productivity,rest,insights |
| 版本 | 当前实包 1.0（开发构建819）；正式市场版本/build number 在真实上传前核定 | Verified development 1.0 (819); distribution version/build TBD |

Apple [App information](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information/) 与 [Platform version information](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information/) 规定正式元数据。这里未创建 SKU、Apple ID、商品记录或占用名称。拟定 SKU `zhixu-ios` 仅供实际账号拥有者选择。价格、销售地区、年龄分级、商业身份、版权主体、支持及隐私链接待真实确定。没有订阅或账户系统的源码证据，不添加商业承诺。

**中文描述（候选）**

知序为想从容完成重要事情的人设计。把任务交给专注计时，在自己选择的倒计时或正计时中完成工作。通过日、周、月的记录回顾专注情况，了解一段时间的节奏，而不只追逐一个数字。

- 专注和休息：查看到点状态，可选择经系统许可的本机结束提醒，也可按自己的需求暂停、继续与结束。
- 任务和记录：设置专注计划及可选截止日期；任务与实际完成的专注一一关联，历史按记录保留。
- 洞察：查看真实记录的用时和完成时段。
- Mori：中英文设备端专注建议优先在本机处理。仅本机无法可靠回答时，且用户明确授权当前真实接收方的必要联网辅助，才可发送；无需手动选择模型。
- 可选 Apple 健康：经明确同意后在本机读取相关趋势，为专注和休息提供一般建议；不授权也可使用计时、任务和记录。知序不是医疗诊断或治疗工具。
- 支持系统小组件和实时活动（取决于设备、系统设置与实际分发签名）。

知序希望你感到被理解，而不是被催促。功能、数据权限和外观始终由你选择。

**English description candidate**

Zhixu is a focus companion for doing what matters at your own pace. Set a countdown or stopwatch, connect real focus sessions with optional tasks, and look back at what you actually completed.

- Choose focus and rest sessions, pause, resume, or finish when you need. Optional local countdown reminders depend on your system permission and settings.
- Organize tasks with optional deadlines and review their recorded focus time.
- Explore daily, weekly and monthly records and time-of-completion insights.
- Mori tries on-device Chinese or English focus suggestions first. If a question cannot be answered reliably, optional online assistance requires explicit permission for the actual recipient; no manual model selection.
- Optionally allow Apple Health read access for on-device trends and general break suggestions. The main focus tools work without it. Zhixu does not provide medical diagnosis or treatment.
- Use supported system widgets and Live Activities when available.

A way to understand your rhythm, rather than pressure yourself into a number.

## 二、App Review Notes 候选（英文，正式签名、生产服务验证后复核再提交）

No app account is required for the core features. On a signed iPhone or iPad, open Zhixu. The four main tabs are Focus, Insights, Tasks and Settings. Create a synthetic task with the New Task control, select it, start a short session, pause/resume, and finish; the completed session appears in Insights. The optional Home Screen widgets and Live Activities use the actual persisted timer and require the correct system capabilities. If those capabilities are unavailable, the widget does not present a fabricated synchronized timer.

Open Mori from its entry. The health cards are visible even without permission. They only request Apple Health read access after the user opens the permission explanation and confirms at the system sheet. The app never writes Apple Health data. Declining or unavailable data does not prevent using timers or tasks.

Mori tries the two bundled on-device BGE semantic encoders and honest local suggestions first; these are not a general-purpose local generative language model. A locally answerable request stays local even when online assistance has been approved. When local processing cannot reliably answer, a fresh installation may offer the actual recipient's privacy consent before any network transport. Prior manual online-mode consent alone is insufficient for this new automatic-assistance scope. Decline for local fallback; a previous explicit on-device-only choice or revocation remains local. The current user message is initially saved locally; only an affirmative exact-recipient automatic-assistance permission allows the exact latest record to be tagged and committed for online transport. Settings exposes the necessary Privacy & data permission and revoke controls, and explicitly confirmed local history clear; there is no model chooser. Changing recipient or withdrawing permission invalidates an incompatible in-flight reply. No health, focus, task data, files, local-only chat or other-recipient history are automatically attached.

If online review is included in the submitted version, use an innocuous synthetic text after the consent dialog. The real default endpoint and service readiness must be verified before submission. A failed connection does not automatically switch to another service; available on-device suggestions remain available without online permission. The current development artifact is unsigned; submit only the separately signed distribution archive. Verify exact signed build behavior and availability for every selected storefront.

**待填写后才能用于审核：** 真实审核联系人及联系方式、生产服务验证结果、是否需要实际审核环境或备用测试路径、正式隐私政策 URL/支持 URL。核心无登录，不伪造 demo account、API key、地区或审核通过记录；聊天在线不可用不是假称成功的理由。真实可审核的线上功能需保证审核期间可达、安全并合法；如最终选择另一候选版本，所有说明按其实际功能改写。

## 三、隐私披露候选（不能直接提交问卷）

按 Apple [App Privacy Details](https://developer.apple.com/app-store/app-privacy-details/) 和 [App Review Guidelines 5.1](https://developer.apple.com/app-store/review/guidelines/) 实际 12/25 核对：判断 App Privacy 标签需包括开发者和服务合作方，尤其可在请求结束后继续访问的数据；仅设备端处理不等同于服务收集。IP 的分类取决于真实用途。公开且准确的隐私说明必须在商品元数据及 App 中易访问。以下分类只是基于源码的候选，不是生产策略调查结果。

| 信息 | 当前源码真实事实 | 拟披露/待核实 |
| --- | --- | --- |
| 在线自由文本及近期上下文 | 明确发送后的同一 HTTPS 服务近期线上上下文最多20条；只有 role/content，默认接收方 Cloudflare Worker → DeepSeek。已保存本机、其他接收方或旧无标记记录不自动上传。用户自由文本本身可包含敏感内容。 | 现有 App manifest Other User Content，App Functionality；若服务在实时请求外可继续访问/保留，按实际披露此类。关联与保留未知，不能从无账户推出不关联。聊天并非用户互相私信。 |
| 源 IP、连接信息、错误码、请求记录 | 默认 Worker 使用 CF-Connecting-IP 限频。源代码未主动日志正文，仅明确上游 HTTP 状态码；Cloudflare/DeepSeek 生产平台可能处理、记录。无真实生产配置证明。 | 不能直接**否认**留存或追踪。若保留，根据真实 IP 用途与诊断/设备识别/地理位置推导等分类；核具体保留、目的、访问、关联、跨境、删除。当前仅程序实现，不凭 IP 猜收集精确位置。 |
| 健康原始读取及趋势 | 可选 HealthKit 只读睡眠、静息心率、HRV、活动能量；当前数据在本机形成趋势/建议；没有自动上传健康信号、无 HealthKit 写入；旧 derived-readiness 缓存不再使用；本轮候选当前读取/推断与健康影响的Mori状态只在内存。新普通历史保留明确手动自评，不再填健康派生字段；既有混合旧字段不自动重写或删除。 | 基于当前源码不把本机原始数据当作服务器收集；仍在政策/permission 明确类型、用途、读取条件与撤回。不能声称系统授权请求成功即实际可读。用户主动输入健康文本属于自由文本，不保证其内容无健康信息。旧状态曾可能保留在普通历史/偏好或系统备份，5.1.3(ii)存量处置和真实设备备份属性仍待核，不可宣称彻底移除。 |
| 专注记录、任务、设置、精选背景图 | App 私有保存；任务/时间可至 App Group 供 Widget/Activity；Mori 设备端建议仅使用本地七日聚合/中断/待办数。PhotosPicker 只读取本人选中的图，缩放重新编码在本地保存；没有身份登录、广告/分析 SDK 或专注、任务、图片的主动网络上传路径证据。 | 系统备份与共享显示说明如实保留；本人可明确选择普通专注/任务JSON系统文件导出（非完整备份），不含健康/stateRaw/认知负荷/Mori消息/照片/设置/恢复原件；本人选择云存储可能同步且自写文字可能私人。不上报为服务端采集的前提是最终构建和生产确认。不能从源码推断自行备份从未发生。 |
| 本机聊天 | 受系统首次解锁后可用文件保护、新记录排除系统备份；明确清除后权威空文件，清除本地草稿；普通完整canonical仅清安全UUID完全冗余暂存，潜在独有保留；显式清除前置失败保原canonical、空已提交后尚有未核残留则明确区分，不复活旧内容。旧系统备份限制说明。 | 新记录备份排除真机仍需验证。此前备份及服务方副本不因设备本地清除而消失。需要实际支持/远端权利请求流程。 |
| 跟踪、广告及关联 | 检查到无广告/分析 SDK、无主动跟踪路径；当前 PrivacyInfo tracking=false；生产合作方实际行为、关联数据和配置尚未核。 | 不选未知为“不收集”、不声称无第三方留存或永不训练。正式问卷按确定证据更新两份 manifests 与 ASC 数据标签。 |

### 对外隐私政策的可用正文候选（待定事实项解决之前勿公开为终稿）

**谁提供服务：** 实际上架开发与数据处理主体、法律联系地址、支持/隐私请求渠道待核定。生效日待真实发布。

**使用和选择：** 知序的专注计时、任务、历史、外观偏好保存在设备。小组件和实时活动使用设备系统提供的数据共享；相关个人标题和时间显示支持系统隐私选择。用户可自由选择或取消健康权限、默认先在本机处理，可明确许可或拒绝确有必要的联网辅助，并在设置随时查阅隐私事实、撤销线上授权与确认清除本机对话。关闭权限不会剥夺普通专注、任务、记录的功能。

**健康：** 只有本人经说明、主动申请后才请求 Apple Health 读取；涉及睡眠、静息心率、HRV、活动能量和可比较历史窗口。当前读取及推断仅在本机内存用于一般状态趋势、休息提示和角色实时表达，不进入新普通专注历史或普通偏好，不写入 Apple Health、不主动发在线服务。用户可在 Mori 健康卡片停止读取，或在 Apple Health 的应用访问设置撤回系统权限。以前版本可能保留粗略状态值或系统备份，既有历史不自动删除，无法核实或删除以前的系统备份；正式存量处理及政策需复核。

**对话：** 不需要创建应用账户。Mori首先使用本地模型识别和专注统计生成规则建议，不把本机对话自动交给网络。仅本机确实无法可靠回答时，需明确同意实际地址的必要联网辅助新范围（不是旧手动模式选择的同意）；才发送本人主动提交的确切当前消息及同一服务近期已标记线上上下文；默认代理经 Cloudflare Worker 将消息交给 DeepSeek。默认 Worker 使用来源 IP 限频；自定义服务的处理和后续共享由该服务决定，知序不能代为保证。不要输入不必要的敏感个人资料。换接收方重新授权，撤销阻止未来传送/本机不兼容在途结果，不能回收服务已收到的数据。

**保存和删除：** 专注与任务保留系统本机保护及备份机制，用户可逐条删除；精选背景图片由本人选取保存在本机，真实删除无法确认时保留可重试条目。新本机 Mori 聊天记录采用系统文件保护并设置排除系统备份；用户明确确认后清除本机消息和当前草稿；仅确认后的安全本机专属暂存删除，若空文件已提交仍无法确认其他副本，准确显示未完全清除。清除不影响其他功能、不删除以前的系统备份，也不是第三方服务的远程删除。记录/任务原件与潜在独有恢复暂存保留，普通有效canonical仅清完全相同安全冗余副本；设备不可读或删除失败保留既有可见记录并允许重试。本人可在设置主动导出已保存普通专注与任务JSON，包含个人自写名称/类别、时间与普通属性；不含健康或混合状态、认知负荷、Mori对话、照片、设置及恢复原件，不是完整备份。系统文件位置由本人选，选择云盘可能同步，知序不自动上传。

**不可省略的生产补充：** 运营主体、可有效应答的支持/删除和其他权利请求联系方式、真实各服务日志/保留周期、训练或再利用设置、访问/传输/处理区域、数据保护协议及退订/删除流程。需要从真正的生产服务和法律义务核实后写入终稿，不能以“源码没有记录”代替对合作方数据处理的承诺。公开 URL 要由实际运营主体发布并在 App 内链接，当前无已确认 URL；原生设置“隐私与数据”是可查事实，不替代此要求。

## 四、签名后的真机小型烟测（使用纯合成数据，不需分享个人聊天/健康）

此清单不是已跑结果。每项记录安装包 source/run、设备型号/系统、签名方式、通过/失败及简要观察；不要为了检查主动启动模拟器或录制。**最先用现有测试数据或一个干净的测试设备/已获同意的测试安装，不清空用户在用的数据；删除只针对临时创建的合成项。**

| 测试 | 操作 | 期待实际结果 |
| --- | --- | --- |
| 核心无网/权限 | 物理设备正常安装，断网，不授权健康，不在线发送；拖动两时长轮、确认/切页/后台后Widgets与本机选值对照，实际Start及已有Widget owner须保留 | 4 主页、创建任务、计时、洞察和设置可用；没有强制账户/权限。 |
| 专注归属与重启 | 新建“测试任务A”可选截止；点击带入计时，选择10秒以上计时，暂停/继续，后台或锁屏再回前台完成 | 同一会话真实连续，结束历史仅1条、秒数准确；选中名称及圆环正常。闲置解除回复普通计划；运行中不能改归属。 |
| 关闭/恢复边界 | 再测倒计时自然完成、短于10秒的取消、休息结束，以及在后台完成后打开App | 只该记录的会话产生历史；无重复、无幽灵计时；不强行断电或故意破坏真实用户存储。 |
| 历史/任务跨页 | 只对合成任务改名、完成或删除，检查日/周/月，月时段按完成时间 | 记录仍有实际原任务归属和短秒；通知左滑、返回回弹、确认删除真实命中，不误切页。失败时不假消失。 |
| 小组件/实时活动 | 真实签名添加两个主屏组件，开始/暂停/继续/结束，锁屏和灵动岛回到App；分别记录授权分发签名与免费签名可用性 | 通过 AppGroup 时真实同步，倒计时和记录一致；缺AppGroup 明确降级，不显示虚假总量/计时；无确认数据时无假Ready。 |
| 锁屏隐私 | 只用合成任务名；改变系统锁屏隐私显示/Always-On设置、锁定和解锁 | 依系统选择隐去任务名/个人时间，正常可见场景仍保留计时与玻璃；须在设备观察而非从代码推断。 |
| Mori local & consent | 初次用明确本机可答合成问题，验证即使已获线上许可也不联网；再用真实超限/域外合成问题，拒绝首次必要联网、保已本地提交的消息及本机可用回复；生产端点确证后才明确授权新范围并发无个人信息合成测试；实际处理时取消、返回、撤回、变更然后恢复接收方。 | 旧手动许可不足，新精确范围明确授权才发；本机可答永不自动上云，过去本机/别方历史不传；不兼容晚回调不落新会话；失败/撤回诚实提示。真实健康吸入/实际思考44刻线/回收可观察。 |
| 背景照片删除 | 仅系统picker新增一张合成测试图，快速取消/换图；选择、确认删除该测试图 | 无取消写入，正常视觉不变；真实删除成功才移除，暂不可读或异常保留可重试条目。不要删真实用户图片。 |
| 可选系统提醒 | 仅测试设备本人选择开启并允许系统通知。以合成短倒计时验证锁屏/后台、暂停及恢复、结束取消、系统免打扰、Widget操作及正计时；再禁用 | 实际每个逻辑ID单次请求、重排/取消、禁用无新提醒、前台不重复系统提示，正常计时和前台声音保留。记录真实系统情况，不宣称系统精确必达。 |
| 本机对话删除 | 仅测试聊天历史，打开设置清除确认，取消再确认；重启应用 | 明确确认才清本机测试记录和草稿，不动任务/设定；错误保留内容。真实备份排除通过签名测试设备检查。 |
| 健康可选 | 在合适设备本人决定是否请求，拒绝/不支持/读取部分/明确撤回 | 健康卡可选，真实可读性与拒绝不混淆；没有当前完整信号不显示旧估计；跨日/时区/撤回后当前推断不落普通历史、普通状态或晚到动作，手动自评与普通功能不受影响。 合成当前理由切换五种应用内语言，当前同一结构数字/阈值应即时翻译而不发起新的健康读取。只用合成资料验收旧混合字段保留和真实文件保护，禁止复制个人健康内容到外部；旧系统备份另为未解决gate。 |
| 极窄分屏/最大字号真实 | iPad最窄窗口、iPhone及深浅主题：Mori键盘编辑、收起和发送；任务长名称/优先级/截止、三动作极窄轨、周/月日历、VoiceOver；系统减少动态后切状态和Mori颜色。 | 同一原生编辑器/草稿/IME，44pt动作，独立确认删除，月仍7列可滚动，真空白处不调计时。静态思考44线两眼、正常模式完整用户视觉；实际量测流畅度和设备行为，不以编译替代。 |
| 系统权限/元数据本地化 | 在五种实际iOS系统/应用首选语言分别验证Apple健康读权限用途、Widget添加时标题说明、快捷指令名称；试包括缺AppGroup签名。 | 正确说明四类本机只读趋势、不写/不发读取值、真实许可和可用性；未授予仍完整计时，不声称系统语言受自选应用内语言强制控制。 |
| 真实时长选择与AX | 物理设备开正/倒时长轮、任务编辑，拖动/点值/改变Dynamic Type，VoiceOver调一格，复核真实时间或任务保存值；试窄分屏和不同语言。 | 程序定位/布局重新对齐等不会改变用户实际选择，原滚轮实时拖动保留，选项/颜色可辨识；设置显示真正当前IPA构建号。 |
| 固定视觉、VoiceOver | 深浅、主题色、字号/iPad分屏、减少动态及 VoiceOver：四Dock无白扫，圆环、渐进模糊，任务/日周月共享展开，通知融球回弹，Mori整球入退、健康吸入、44线思考、真实竖条停靠、键盘输入恢复 | 检查无重叠、遮罩/命中裁切、错误贴图、硬切异常；真机帧率和与原参考一致性按实际观察记录。 长本地对话使用合成多条消息检查懒加载、原始历史完整/逐条可访问、最新长回复首行、旧消息滚动、键盘/屏幕阅读器；系统提供隐私redaction context时标记的私人文本与辅助标签不暴露原值。不要将源码标记称为系统截图、录屏或任务切换器保护。 |

## 五、正式提交的独立阻断和素材准备

- 最新#800实际两job success、5国语言系统资源15表135项与源匹配、真实iPhoneOS ARM64 Release；独立206合成几何/渲染策略宿主通过，#799终态cancelled。仍未签名、不宣称系统弹窗/帧率/实际提审已完成。

- #797 没有系统本机后台通知；实际 #798 已编译并通过Host纯通知策略，独立默认关的可选本机倒计时结束提示已实现（签名后物理送达验收待完成）。文案仅说可选、取决于系统许可和设置，不能宣传后台必达、精确时刻或唤醒App。

- **签名及分发：** Apple Developer 账号、真实 Team ID/Bundle ID（当前 com.focusclock.user.app 与 .widget）、分发签名及扩展/Entitlements 匹配、AppGroup/HealthKit/Live Activities 真机测试、App Store Connect distribution archive 与验证；当前已验证 IPA 明确未签名。
- **公开合规：** 实际开发主体/客服与隐私联系信息、公开政策和支持链接、App 内实际链接、合作方真实留存/保护/权利处理证据、生产服务安全性/配额，真机在线可用。中国大陆需另完成 [中国大陆合规信息](https://developer.apple.com/help/app-store-connect/manage-compliance-information/view-china-mainland-compliance-information/) 的相应模型备案/具体授权/安全评估等，ICP 如适用；当前未决定地区，不擅自屏蔽或移除功能。
- **审核问卷：** 根据实际 AI 内容、年龄可用性、生成对话能力及有无安全措施填写，不猜年龄级别或标为儿童产品；无第三方人工用户对用户聊天的源码证据，但生成回复仍应按实际风险验证。联网 HTTPS 涉及出口合规问卷，双方真实加密用途和国家/地区范围核定；EU 如选择分发，真实贸易商身份及公开信息由运营者决定。Apple [App info](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information/) 相关要求以提交时为准。产品定位是效率/一般建议，并非诊疗器械，不凭此替代适用性核定。
- **素材：** App icon / 截图/描述必须来自已签名目标实际 UI 或授权的可用设备；[Apple Screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/) 提交时核对所选 iPhone/iPad 尺寸。用户曾禁模拟器/自动 demo，不为素材擅自录制。建议在真机验收通过后准备「专注」「任务」「洞察」「Mori」「隐私选择」的真实截图，使用合成数据，不放真实健康/聊天、参考图或未实现功能。
- #798已实核双语BGE精确模型卡MIT及免费商业使用声明、BGE模型元数据/许可和官方DistortionWavesKit精确树源码与包内MIT许可一致，参阅 [AppStore-Readiness.md](AppStore-Readiness.md) 新核查。线上DeepSeek生产协议、地区合规、实际上架素材及其他证明仍独立核验。
- 当前 #795 实际 IPA 包含 `LICENSE`（DistortionWavesKit）及 `CoachAssets/LICENSE-BGE.txt`，待正式分发核对应的模型来源及许可/归属，不能因为资源已打包就自动推断所有知识产权已被审核。
