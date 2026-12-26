# Interface QA — Mori Life System Development Branch

Date: 2026-12-25  
Branch: `work/mori-life-system`

## 2026-12-27 · Mori 彩色光波、待机与真实边缘模糊

- 用户本次直接给出 IMG_7971.webp，已查看截图。沿用 https://xhslink.com/o/8HfbuHvOkuN 与 https://libraries.dev/orbs 思路，本轮以用户截图为准，未重新打开外链。绚丽宽弧覆盖此前低饱和指令，仅 Mori 进入/退出；输入框和主 Dock 不套用。
- e9803ad 实际着色器以同一波前半径和进度绘制白亮芯、青、金、橙、玫红、紫光，保留原生折射和完整球体。共享时钟驱动眼神先行、侧倾跟随、起伏和眨眼，44 个圆头短线沿弧舒展，真实聊天状态、CPU/GPU 同一姿态时钟，取消/回复重定向，减弱动态保留。顶部状态区和底部照片边缘用两遍各 17 次采样、随距离改变半径的高斯模糊，实际滚动区保留原生材质，最多 48pt。避免模糊字、按钮和键盘。
- #823 检查还要求旧黑色取消键，更新为回拖和无障碍退出；#825 旧裁剪检查未计新增预留。3ffae34 [#826](https://github.com/sleepy177/FocusClock/actions/runs/51975483955) 离线资源任务已通过，设备任务排队，后续先查真实状态。本地 1001 个核权重与 5324 个环几何算例通过。未运行模拟器，真机仍需验收深浅色/照片、短长列表、快速反向、快速答复和减弱动态。

## 2026-12-27 · R 角与四边等距

- 用户最新文字明确“与r角对齐”“四边等距”，无新增链接。保持圆形，按所在安全内容栏四边同值处理。Mori 过渡与落位的关闭和历史按钮共用边距和栏宽，去除临时 16/4；保留球体独立位置。洞察详情按标题和按钮实际高度布局，健康返回栏上下与左右同值，磨砂 Dock 项上下各 6pt。
- 源码 `80ca16e66bf44803ad56344e6e2000a6383e2b48`，[#824](https://github.com/sleepy177/FocusClock/actions/runs/51973896479) 已触发，后续查实际状态。仅做 60 组左右对称几何算例，未运行模拟器。需用签名真机检查四边视觉距离、圆角光学同心、转场落位、分屏与键盘；不要把安全区域内等距承诺为与机身 R 角严格同心。

## 2026-12-27 · 原生圆形按钮和实际滚动边界

- [#820](https://github.com/sleepy177/FocusClock/actions/runs/51935613351) 重跑两个任务成功，唯一 IPA artifact 17911450558。含七处圆形、任务连续圆角和实际列表边缘渐变。
- #822 fa8083d 在 Mori 和导航等六处采用原生 glass + circle，未触发编译。已将旧的七个调用计数检查改为六处原生样式、降级路径及紧凑 Dock 分别检查。[#823](https://github.com/sleepy177/FocusClock/actions/runs/51973434055) `dee78acf88b66ac272a1843ac189468c1c9758ea` 资源准备通过，Mac 任务待分配，后续先核对 Actions。
- 真机仍需核对滚动上下边沿、按钮按下与返回、日周月拖动、左侧停靠和删除入口。本轮无模拟器，main 未变。

## 2026-12-26 · 圆形按钮、展开轮廓与上下渐进模糊

- 用户本窗口反馈（文字，无新增参考链接）：按钮仅需对齐，独立图标仍要正圆。点开时偶现方角，顶部和底部滚动又出现硬切。此要求覆盖以前对独立图标套用容器同心矩形的约束。
- #820 首次提交时 Mac 编译排队。源码 `0dad93881ef50139c9e6d20ef0a55f98c8cdb8c3`，[构建 #820](https://github.com/sleepy177/FocusClock/actions/runs/51935613351)。首次排队取消后已重跑成功，见上。
- 七处图标显式 Circle，原有外框、触控区与容器对齐保留。新建任务源、按压涟漪、卡片统一 20pt 连续圆角，原生 zoom 保留。iOS 18+ 实际列表内侧由滚动覆盖量驱动两档材质与同坐标背景衔接，外侧物理安全区渐变独立，iOS 17 仍用原兼容路径。吸入期间让出内侧，未对正文或通知玻璃融合层加裁切。
- 真机待验：浅深主题与照片、短列表和长列表、快速往返滚动、键盘与减透明，Mori 开关及吸入、洞察日周月展开回拖、新建任务取消回位、左右滑动任务。确认边缘柔和，停在首尾时文字清楚，图标无瞬时矩形，保留完成/编辑/删除二次确认。未使用模拟器。

## 2026-12-26 17:18 · #819 最终真编译、实包与待签名物理验收

- 实际两job [run51926319118](https://github.com/sleepy177/FocusClock/actions/runs/51926319118) 完成；真实Xcode27.2/iPhoneOS27.2 Release、336+423+4真实Mac几何/单弹簧/空目标及79自动隐私路由、115实际CPU离线等验收通过。真实136.38MB未签唯一IPA的证据见PROJECT-CONTEXT，禁止把Mac数学/Tap合同、签名前实包或以前录屏当本版物理画面。
- 依真实两段设备录屏再测：顶部/底部照片采样同一window，实正文viewport独立于Orb、系统状态栏与真实键盘/Composer；日期原生同源缩回、非多重返回遮罩，黑健康tile边光学修正不影响真吸入。长按整个真实未编辑输入表面（无额外横条）而非把文本/键盘操作抢走；唯一真实玻璃竖条、同一实际presentation打断与回位，底下不随hold/settle滚动。单一实际动作合适入口仍保所有实际不同对象删除/任务完成/编辑与确认；健康初入无历史不显示空切换，有历史显示。用户自定义色、主题环、四主Tab硬切、44线思考、任务曲线与通知玻璃吸附、五语、无障碍/减少动态均继续验收。
- 不提供手动模型切换；合成本机可答总不上传，超限/域外诚实拒答，新精准同意/拒绝/撤销/切服务/取消时保实际历史和本机。线上只在本人同意且实际生产合规后使用非个人合成信息验收。签名设备/多姿态Duo/生产及公开政策/上架仍独立。

## 2026-12-26 17:02 · 同一动作一个入口，明确保留必要删除

- 实际用户新准则仅合并同对象/同动作的多余图标。保任务/历史滑动拉丝真实组、二次确认及恢复；分别删不同照片/任务/记录不是同一操作，Mori本机清除与设置确认不能取消。专注解除任务归属≠删任务。不减少真实权限、撤销、删除范围、AX与真实独立目标。
- 核实健康初始无历史不画左上无实际第二目的地的切换键；有历史后真入口显示，右上关闭、权限卡片、布局/尺寸/转场不跳。新建任务保真实plus/标题及原生同一来源展开，不同时配重复chevron；洞察任务汇总标题去纯静态checklist，保存状态保文字/原过渡，去冗余勾；必要本机对话清除说明保一处在真实操作旁，隐私披露不重复同一段。其他独立有语义图标不盲删。
- 新的Mac合成4状态和源码合同应核，仍不是物理设备视觉验收。#818实际设备job排队后cancelled、无任何运行step或IPA；最终合并#818原精确中断几何修复与本次五处精简，一轮完整宿主和设备Release，不把排队取消归因代码。
## 2026-12-26 16:34–16:35 · 第二段真实浅色录屏与用户最新纠偏

- 本次7.866s真机录屏，用户最新明确整个浮动输入框长按，不要额外小横条；不滚着自动隐去正常输入。屏幕边实际竖向薄玻璃胶囊需始终有可辨清淡边缘，12×48真实体、44×60真实命中；不会只剩像素蓝线。真实软光局部沿同一形状，不画预测的第二个竖线、横壳或贴图。快速左右、回位中途再长按、移动与取消均只跟着单一实时玻璃frame；手按直接即时物理响应，释放使用真实时间戳速度和非线性临界阻尼，从实际presentation frame反向，不强制线性/突然跳。系统Reduce Motion直接清楚定位。正常编辑长按选词、短按聚焦、IME、发送/停止/键盘dismiss独立不冲突；普通消息长滚不会藏栏，而主动拖动/回位不驱动底下scroll。用户参考的优雅动画及其他明确已接受曲线不删，主四页仍直接切。
- 不向用户提供手选模型/模式。优先真实本机BGE可答、任务仅打开编辑器；真实当前不支持/模型失败才考虑实际线上。旧曾选云的授权不可自动扩大，首次必要提供明确隐私范围/recipient同意或本机替代；已有明确本机限制/撤销/错误recipient不发送。新旧同意均精准接收方，确切最新用户记录先实际持久化和授权校验，线上只同一已标记recipient上下文；不上传旧本机历史、健康/任务/专注/文件，不默认网络。设置保必要授权/撤销，不是模型选择。测试以纯合成、真实Mac CPU已实际两模型、不调用线上；实际签名iPhone行为和多种视觉仍待本人验证。
## 2026-12-26 16:18 · 用户本次真实设备录屏回归（build号不可见）

- 必测用户实际照片主题：状态栏外及Dock/Composer下方是同一原图窗口采样的渐进模糊，不出现0–7s明显横色条/灰面/画面错位；没有实际正文/控件被遮盖。证据与根因见PROJECT-CONTEXT，不能把SDK27.2编译当真机效果。真正正常日期记录/月、周、日来源的同源zoom回缩，快速取消/反向手势与按钮只能一个系统返回，源日期变化后系统实际归位才更新选态；按键R角随系统真实container concentric geometry，原44pt热区仍在。原新建任务、主Tab硬切、通知胶囊效果不变。
- 26–31秒Mori进出期间健康tile的黑矩形为真正光学边界错误（休息帧正常），禁止重复该透明边复制；保穹光和球轨迹、卡片潮汐及色散，39–40s真实发送吸入已出现，不能误删。实际scroll viewport与稳定唯一原生输入器明确隔离材料；顶部Orb/关闭/健康入口与底部输入/send/stop/收键盘完全可读，35–39ss键盘仍能滚到授权键，不覆盖；32–58s聊天长文本能真正读到首行末行，不穿过状态栏/Orb/输入。真实阅读收起不出现灰色悬空ghost；明确长按停靠才竖条原生匹配，回位立即留足真实空间；保持焦点/中文日文IME/草稿与键盘明确动作。
- 普通主题、照片、深浅色、动态字号、减少动态/透明度、普通iPhone／iPad和Duo真实折叠窗口分别复核。照片外侧实际渐进两级blur只在物理边界，不给真实正文做曲面遮罩；只真接受健康吸入允许临时越界，所有权限仍本地按真实授权。离线任务建议只提供实际编辑器，自主保存；简单互动和连续域外具体澄清，不默认上传。历史不改、不得用用户录屏文本作测试fixture或对外传播。真实iPhone灵动岛开始/回App画面0–5秒这一路径成立，其他未核。

## 12 月 26 日 15:36 · #814 真实27.2/Apple Silicon升级、Duo geometry及物理边缘IPA验收

- 两真实job success、实际标准arm64 Xcode27.2 27B52/iPhoneOS27.2 Release142s、真实两端min17、普通iPhone左右横向与iPad原四方向已包内确核；新增114真实Mac Foundation当前局部折缝/相机/重展/侧栏几何与14真实物理边/IME键盘gap/parked/side/正反scroll覆盖，之前实际宿主/55五语字宽、存储/隐私与两真实Apple Silicon CPU BGE101全部过。136.35MB未签唯一IPA已由主Dot实际交付一次，双CRC/SHA、双PrivacyInfo/15表135值、原模型双权重与前包逐字节相同、Metal93036且真实原suction/particle shader符号；新App-only实际Duo/ReservedRegion/系统edge/renderer scale/scrollEdge material、原真实Mori/单编辑器/统计/任务和隐私保留，Host fixture不入包，详[接续档](PROJECT-CONTEXT.md)。
- 真实SDK升级已完成，不同于真机Duo/普通设备动画验收。平展全可用空间、半折单一实际安全交互pane、普通原底Dock和真实系统edge竖栏保护UI，仍需实际签名设备验证真实折缝/相机/横竖、键盘和状态、物理模糊只外缘不盖正文；禁止模拟器/录像/主动demo。用户要求所有其他认可动画和动效不能少继续按签名真机逐项检查；不会凭实包符号或Host几何虚报完全优化、真实FPS/手感。正式提审gate不变。

## 12 月 26 日 15:25 · 用户Duo与渐进模糊精确边界（实际源更新，待真正27.2设备SDK）

- 用户允许统一升级SDK但绝不能减少认可动画/动效，并明确顶部是状态栏以上、底部是输入框或Dock以下。实#813 Info.plist为iPhoneOS26.5且iPhone仅Portrait，按[Apple Duo兼容及设计](https://developer.apple.com/iphone-duo/prepare/)可运行但内外屏不完整，不称已适配。新标准GitHub `xcode-27` arm64 runner官方27.2公版SDK、仍iOS17+，实际CI待核。Duo使用真实系统 `toolbarVerticalEdge` 与实际active division/occlusion 本地frames（[原生ReservedRegion](https://developer.apple.com/documentation/swiftui/reservedregion)），平展/普通窗用全部可用面积，局部折缝/相机时稳定单一真实交互pane避开，背景贯穿不造第二编辑器/球，系统要求侧栏时才用真四导航原生glass、44pt按钮，极端窄可选择原生菜单；原普通UITabBar及硬切、原任务/洞察日期共享动画、通知glass、主题环/Mori吸入与44刻线、停靠色光不改。iPhone左右方向声明、真实renderer由当前layout displayScale驱动，不按型号/全局屏幕。
- #813实际两层Material渐变，无正文mask/图案但旧顶部范围是header+safearea+feather、旧Mori还模糊整个Mori header，底部包含完整浮栏+feather，而用户现只要外侧。新范围：真实顶部状态safe区域；原普通Dock下真实home区域，Mori底栏的8pt外空隙+实home（键盘时只8pt、不对键盘背后刷膜），贴边/收起不在人为底部造整片，实际系统纵栏外侧safe区域。只能真实滚动经过完整控制边界到下方/上方边带才出现、返向消失；仍是真原生ultraThin+regular Material渐变，不纯色遮蔽（明确系统Reduce Transparency才对应实色）、不盖文本/控件/正文、不新增点击或AX遮挡。Mori吸入瞬间原不绘frost，滚动延伸系统container边缘仍保真实键盘安全及卡片初始位置。
- 实际签名验证：普通竖/横与iPad分屏、Duo外屏compact/内regular平展/内屏横竖/书式及桌式半折/分屏和折叠瞬间真状态保持；侧栏沿真实系统edge无相机/铰链遮挡/四Tab硬切无白闪，所有原动画手势、实际计时不重置、一个UITextView/草稿/IME、健康卡真实吸入/思考、已定稿任务历史和日周月同源展开；渐进模糊只实际外边/侧边、键盘显示时不盖draft与收起键、正文不渐隐。纯Mac几何及设备SDK仅源码/实包证据，没运行模拟器、未做真Duo或真机画面FPS/手感。

## 12 月 26 日 15:14 · UX业务目标优先（用户新参考，非视频课程总结）

- [用户原链接：will聊AIUX《UX高手做设计先找到业务的命门》](https://b23.tv/hn7ET8y)；[B站原页](https://www.bilibili.com/video/BV1WuTi6tE78/)（2026-07-02）。主Dot实际只核到标题、作者、发布日期；LinkDigest免费额度已用尽，网页未提供可核完整内容，不能声称已观看完整视频或把下列原则归于作者。下列是标题启发结合知序原目标的**项目设计准则**。
- 首要用户任务不是“欣赏动画”，而是尽快、有掌控感地开始真实有效专注，并在不被打扰的情况下维持自己的节律。评估时先走完整实际主路径（首次打开→理解计时和任务归属→实际开始→暂停/后台/恢复→真实结束/记录），看是否存在多余步骤、误触、遮挡、失败后失去状态或强迫授权。用户可自行选择是否使用任务、洞察、健康和Mori；无健康/无线上亦可正常完成计时，按自身节律修正下一轮；不把权限同意/在线次数/停留时间/动效数量当业务目标。
- 设计仍遵守原用户定稿：主题环、通知同高玻璃拉丝、原生共享展开、四Dock直切、Mori同一实体和真实思考/健康吸入/键盘停靠、瑞士排版与等差间距/等比层级的可读性、足够触区及系统最大字号等。美术和动效服务于可见的真实状态，不做因新链接而无证据的功能/视觉重做。只在实际确认的失败节点修正；可靠性、VoiceOver/减少动态、五语言、拒绝或撤回权限后的独立可用性同为验收，用户自愿采用辅助功能才算价值，而不是“提高授权率”的压力。
- 对上述主任务采用[发布候选清单](Release-Candidate-Plan.md)已有签名物理设备/合成数据验收，可人工记录步骤、首次成功计时耗时、可复现的阻断和真实失败恢复，不添加默认追踪、分析SDK、自动记录隐私行为/数据上传或真实网络请求。当前只是共享设计规则，未测用户转化或真实设备，也不构建、模拟器或演示。

### Smooth Option Switcher · 用户15:14新动效参考（仓库内容实核，非强制照搬）

- 用户分享 [smooth-option-switcher](https://github.com/zhoulinhua0-star/smooth-option-switcher)。主Dot实际读中文README、[SKILL.md](https://github.com/zhoulinhua0-star/smooth-option-switcher/blob/main/SKILL.md)与[参考说明](https://github.com/zhoulinhua0-star/smooth-option-switcher/blob/main/references/README.md)。可借鉴：同一个互斥组各选项真实常驻、连续等宽指示器，文字/子选项/真实反馈一致；快速反向选择可打断，独立选项不可伪造父子层级（例Free/Premium→Monthly/Annual确有嵌套）。MIT仅覆盖原创，第三方视频还原CSS片段权利另属原作者。仅设计原理，使用已有SwiftUI原生能力，不安装外部Skill、不直接嵌入代码或引用外部素材，不添加Web或第三方依赖。
- 实际源对照：专注正/倒计时普通为原生segmented，frosted下同一`frostedModeThumb`共享几何/选项常驻、宽度等分与44pt实际触区；窄/AX保原native menu，实际 `switchMode` 先重查计时/任务持久化，再0.28s snappy（Reduce Motion无显式动画），运行或暂停不可换模式。洞察日周月同一`statsRange`的native segmented/menu及真实数据范围绑定；切换关闭失效日期详情，保锚点/原生日期展开和用户认可新建任务曲线。主四Dock仍依明确要求直接切换（禁动画Transaction）；不把组选中指示器参考扩大成跨页动画。
- 后续签名真机实测：闲置正↔倒、日→月→周→日连续快速反转/中断，当前真实选中指示、文字/主题与实际内容/时长一致，切换失败不能假成功；五语长标签、窄分屏、Keyboard/VoiceOver、减少动态及已认可的日期/新建任务曲线和四主Tab无白闪。现有源码并无这次可证明需要立即重做的错误，不预设参考能保证实际系统手感。只同步验收文档，未启动新构建、模拟器或新依赖。

## 12 月 26 日 14:18 · #813实际Mac字体、Host与正常设备IPA

- #813两真实job terminal success、58逐Git blob/native source-only、Mac 55 CoreText/几何（原所有可靠性/隐私/离线CPU101保留）、iPhoneOS ARM64 Release340s；实际10pt月图长时长宽41.44–58.18pt（原248pt内宽每列15.75pt不足），24pt实为92.03–125.81pt，新增12列自然宽度与等距/共同基线、短值足宽318pt不强制滚动，窄/AX历史同已对齐任务层级、周AX实际scaled fields，普通设计保留。新增实际App-only Layout/两周AX/历史/chart实符号，无Host fixture，双CRC/SHA/双隐私/15表135值/双模型/Metal全部真实核，136.29MB唯一未签IPA已由主Dot交付一次；具体[接续档](PROJECT-CONTEXT.md)。
- Mac真实字体度量不是iPhone真实UI验证。实机检查仍按[发布清单](Release-Candidate-Plan.md)的五语长短/不同宽度字体、图表仅必要横滑和垂直滚、日/日详情历史同高圆角的实际拉丝交互及用户原四页/计时/任务/Mori视觉。无模拟器/录像/自动demo；不因学习参考轻率重做或构建，主分支/正式签名、线上和旧备份限制不变。

## 12 月 26 日 13:55 · 等差间距、等比层级与可读布局（用户新参考，实际源审查）

- 用户分享 [will聊AIUX《UI设计中的等差与等比思维》](https://b23.tv/hmHZEVm)。主Dot实际看公开预览前约30秒：14、18、20字号增量不稳定，约25%等比用于拉开层级并对照留白；后约35秒登录限制，未读完整。把它作为现有瑞士风格排版纪律的补充：同类间距可以4pt等差为参考，组内/组间留白明确、字号约1.25逐级可参考，优先系统Dynamic Type、可阅读性、字重与不同语言实际字宽，内外嵌套R角依据实际inset/连续轮廓、实际44pt触区不得缩水。勿机械替换所有非4倍数/字号/曲率，更不去重做计时/通知玻璃/Mori与用户认可任务动画。现普通自适应 `FocusVisualGrid` 20/22/28、内部16等、底部公开 `ConcentricRectangle`、同实际行高的通知玻璃和原生扩展仍保留。
- 源审查确认月内完成时段图实际上12列/2h，旧普通320pt示例内宽248、每列仅15.75pt。真实五语“12小时59分 / 12h 59m / 12시간 59분 / 12時間59分 / 12 ч 59 мин”在标准10pt也可能超过。现在 `LayoutSubview` 以实际文本自然宽度（不字体压缩）按同尺寸排齐，真实 `ViewThatFits` 选择普通整张或只必要的横向滚动；保原颜色、12个时段/真实完成值、柱形、共同基线和VoiceOver。窄窗/AX历史行与已适配的任务同实际250pt阈值纵向层级，四内容不脱隐私标记及原NativeSwipeRow的实测高度、等高玻璃轨、确认/失败恢复，非硬切二级动画仍相同；周七列仍原横向柱，AX日期/时长现在放大、普通10/11pt不变。依据 [Apple ViewThatFits](https://developer.apple.com/documentation/SwiftUI/ViewThatFits) 与 [LayoutSubview ideal proposal](https://developer.apple.com/documentation/swiftui/layoutsubview/sizethatfits%28_%3A%29)。
- 本次只修改这两有证据位置及周AX，不因单纯参考链接换整个设计。正常大宽度短数值仍可完整显示全图；长数值可横滑读取，不删除时间段或用缩小字来掩盖。实际签名设备验收：五语言时长短/长，320/常见iPhone/宽或iPad分屏/最大Dynamic Type；整图恰好能放则不滚、太长可横滑仍正常垂直页面滚动、同柱宽和基线、两历史长标题/归属/日期和时长不重叠、往返通知实测等高与二次确认，主题、R角和已认可交互无回退。真实Mac字宽/几何和device SDK/实际IPA待本轮CI，不模拟器或自动demo，不冒称视觉/真机验收。

## 12 月 26 日 12:10 · #812 实际Mac/设备与整包

- #812实际两job成功，新增31真实history removal raw-owner/重新打开与30真实普通导出/安全重复清理用例；实际双模型/私有历史101例、原所有几何/状态/健康/网络纯宿主保留，ARM64 iPhoneOS Release334s。136.27MB唯一未签IPA已由主Dot实际交付，双CRC/SHA、实际公开fileExporter及五语导出/删除失败/清空后残留文案只App实证，双隐私/15表135值/双模型/Metal/上一实际Widget控制元数据保留；详情[接续档](PROJECT-CONTEXT.md)。
- 实际签名设备、系统文件选择与取消/可访问、实际Widget/重启/存储失败与原手感按[发布候选清单](Release-Candidate-Plan.md)核；普通视觉不重做，旧混合历史/备份不擅动、无模拟器，用户说不用6.3已写共享。

## 12 月 26 日 11:59 · 用户数据权利与真实删除退回（原源码实现，实际结果见上）

- 保留原已验#811普通视觉，洞察历史真实确认删除前先证明其同ID raw不会因仅effective idle/移除journal而复活；未终止或不可验证保本条、journal、打断动画恢复原行，五语明确同步重试后本人再确认。任务/历史原通知等高玻璃拉丝与所有定稿不改。
- 只在既有设置「隐私与数据」展开内新增一个44pt原生File export入口和必要五语范围/成功失败文本，无新外部服务、默认不导出、系统本人选择位置、取消不保内部文件。只用已存普通记录/任务JSON schema1，旧字段缺失保持缺失、排除混合健康/stateRaw/认知负荷/聊天照片设置/恢复原件，不作完整备份；自己文字可能个人信息且选云可能同步。另普通各记录/任务/Mori仅清证明完全冗余安全UUID暂存，独有/损坏/不明保留；Mori明确确认后真实安全清、前置失败保旧可见、空canonical成功后仍有迟到副本则显示未核清理且不复活。签名真机系统文件选择器/VoiceOver、实际删除和存储保护待测。用户11:37说不用6.3，遵照最新要求，仍禁模拟器/自动demo。
- 本轮实际源码/完整静态通过，详[接续档](PROJECT-CONTEXT.md)，待真实Mac合成及正常单次Release。

## 12 月 26 日 08:05 · #811 真实Mac Host、iPhoneOS和实包验收

- #811真实双job success，实际旧全部Host保留、新Widget计划绑定25例与真实双BGE/本机历史87例均通过，真实设备ARM64 Release247s，136.23MB唯一未签IPA已由主Dot交付，双CRC/SHA与实际AppIntent两端meta、五语言10条本机限制文案逐值实证见 [接续档](PROJECT-CONTEXT.md)。仍要实际签名AppGroup/Widget缓存/刷新/设备UI和NE/滑动验收，不做模拟器或主动demo。旧安装legacy Start和主动Shortcut语义不能混称新绑定。
- 视觉不变，下一步按[实际发布候选清单](Release-Candidate-Plan.md)验证两真实交互，除明确真实缺陷勿重复构建。

## 12 月 26 日 07:54 · 候选二审的真实交互／离线限制（原源码实现，实证结果见上）

- 两签名主屏Widget中缓存闲置A/25min但App实际B/60min的旧开始动作不能直接启动B、不能先结算别的活动/到期owner；更新真实timeline后可重新点击，绑定的控制token只含必要本机ID/数值，不含用户任务名称等。原快捷指令/签名无组的“当前”Start及诚实降级保持，不额外UI或远端；升级后的旧无参timeline必须更新才能新绑定。依据 [Apple interactivity](https://developer.apple.com/documentation/WidgetKit/Adding-interactivity-to-widgets-and-Live-Activities)，不保证跨设备实际刷新时延，真机按[发布清单](Release-Candidate-Plan.md)复现。
- Mori本机原短中英文模型及真实思考/回复/键盘/健康吸入/原历史保留；长问超过完整96总token（94正文）或过长UNK片段，说明无法完整读取，不只看前缀出建议；不支持语言/长问说明跟当前五语App语言，拆短或本人主动线上且需原真实授权。真两词表及真实Mac CPU新回归待CI；不在模拟器、真实数据或线上验证。用户确定的原生视觉不改。

## 12 月 26 日 05:04 · #810 真实设备编译/真机验收候选

- #810 两实际CI job成功，ARM64 App/Widget iPhoneOS Release 280s；新增Mac普通轮发布26例、结构健康理由23例及既有Host/双真实CPU BGE、几何/控件、在线、历史/照片/健康回归通过，整包/五语言内容实证见 [项目接续档](PROJECT-CONTEXT.md)。实际完整136.20MB未签1.0/build810已由主Dot交付用户；不将编译、源合同和Mac CPU当设备帧率、实际Widget同步或最终视觉。
- 以 [Release-Candidate-Plan.md](Release-Candidate-Plan.md) 的真实10组已签iPhone/iPad验收为下一步。特别保留普通轮本地即时、两轮交互及原主题环，实际定稿/Start owner顺序、当前健康理由五语；已有Mori穹光、44径线眼睛、健康吸入、停靠竖条、柔光，通知等高融球/原生共享展开和四Dock直切不重做。只有有证据的功能/视觉缺陷才继续针对修复，无模拟器截图/录像/自动demo，不为发布文档启动构建。

## 12 月 26 日 · 普通时长轮最终共享发布及健康理由五语（原源码实现，实际结果见上）

- #809主Dot确认已实际发用户，不再重复发。旧 `timerTabView.onLiveChange` 在普通未关联任务的每个轮盘实时变值调用 `syncHomeWidget()`，其实际链是共享owner读/写核验、所有Widget timeline reload、系统本机通知协调及记录求和；关联任务此前已有320ms等待，两轮共享拖动布尔也可能一结束就误作另一轮同时结束。对照 [Apple Keeping a widget up to date](https://developer.apple.com/documentation/widgetkit/keeping-a-widget-up-to-date/) 建议只请求必要更新（不声称前台每次都消耗每日限额），[WWDC26 WidgetKit foundations](https://developer.apple.com/videos/play/wwdc2026/277/) 提及离开前最终刷新。现用户实际移动时本机数字、haptic、偏好、完整小时/分钟范围与原native wheel geometry/防程控偏移门不变；普通闲置计划有界320ms末次待发布ticket（相同值合并，新值代次覆盖），两轮各自拖动、任一活动均不作延迟settle。真实定稿/关闭/切tab/背景/离开界面或显式重试才按实际当前未关联任务倒计时计划验证发布；仅普通闲置真实共享snapshot commit读回、exact秒数、无任务/next plan/临时建议才ack ticket，失败保存本机最后选择/待发布，状态改变或旧回调不得误删新ticket。用户直接开始计时仍用最新本机实际选择的原子start及真实Widget owner guard，已验真实active commit后取消旧idle work，不先写假idle/不碰活动的其他ID。物理Widget/AppGroup与系统通知/流畅度仍待签名；普通前台轮盘不增加后台进程，闭合及模式切换/显示尊重Reduce Motion，通常动画/主题环保持。
- 真源另发现 `ReadinessEngine.reason()` 硬编码中文，`ReadinessCard.effectiveReason` 直接显示旧字符串，英/韩/日/俄切换不更新健康理由。实际新增纯 `FocusHealthReadinessReasonPolicy` 以原sleep -10%（原Int截断）、静息心率+5、HRV 0.8、活动1.4、原顺序生成当前结构理由，过滤异常无穷/过大值避免Int转换；原评分/阈值、健康当前日/时区、权限/已有四刷新入口、旧数据/自评、建议时长及#808仅当期内存边界不改。现从同一真实currentReading有效快照取结构理由，由已有App语言L10n五语即时显示，旧compatibility字符串不作UI fallback，某个读取失效则显示本机不足文案；语言切换无需重新读Apple健康、不上送或存新推断。
- 本地完整旧静态及新轮盘共用拖动/已验证最终提交/owner Start先存再UI、当前五语理由实时源合同通过，新增独立Mac纯门票/两轮/真实秒数ack及结构理由原阈值/数字截断/无穷边界合成测试待实际Host及设备Release。仍不读真实健康、WidgetKit通知或模拟器，不访问真实用户记录/Worker或main；正常Mori、健康Grid/聊天、玻璃和全部用户定稿视觉不重做。

## 12 月 26 日 04:41 · #809 聊天长历史与App隐私标记真实验包

- Source `43fec91a3ccc2046c25cb39d70338dc0836c7da9`，[#809 run51844104096](https://github.com/sleepy177/FocusClock/actions/runs/51844104096) 两实际job terminal success；58份本地完整旧静态+新的互斥健康/聊天完整消息ID、等值视图、减少动态、系统隐私标记/AX及实际健康域合同与Git逐blob一致。旧Host55s、几何206与原生控件151另3s、在线67另4s、终止/前台声52另4s、真实ImageIO/删除55另4s、健康59+50另5s，双真实CPU/私有历史35s，BGE中512 cosine1.0/英384 0.99999964。Swift parse/XcodeGen成功，实际iPhoneOS ARM64 Release **BUILD SUCCEEDED** 232s，无编译warning。没有模拟器或新图形/实际个人数据/真实服务调用测试。
- [实际 artifact17871857101](https://github.com/sleepy177/FocusClock/actions/runs/51844104096/artifacts/17871857101) 外ZIP135910128 bytes SHA `97f5e510bec03f86b130c3d8d5add6b384e623114f29398a1da30b7b574d11ac`，双CRC，唯一IPA136188333 bytes（136.19 MB）SHA `f629f6845f6f87918c17b7d1ca893a6b1bd335c5c2d8f826e64d13464b683637` 与实CI一致，两ARM64未签1.0/build809、双PrivacyInfo、15表135值、Metal93004、双模型真实FP32 metadata512/384及双MIT、所有前轮App独占五语说明/host不入包、两目标arm64仅必需、iPhone/iPad。实际App公开SwiftUI符号：`privacySensitive` 1674 / `RedactionReasons` 21 / `EquatableView` 12 个字节串匹配，而实#808上述App均为0；`LazyVStack` 实包295 vs #808的131；这些是二进制符号验证非调用数/视图数量/FPS。确保实际新标记/等值构建存在，不能据此虚报截图/录屏保护或设备手感。Library已保存且主Dot确认实际发用户；不重复旧#808或#809。
- 用户04:22瑞士风格和04:18模型适配偏好已实写共享AGENTS/Interface-QA，实际只将参考作为后续排版规则，未重做用户确定视觉，本轮普通Mori动画/输入布局/数据事务保留。真实签名/VoiceOver/长历史滚动及系统privacy redaction context、设备性能、生产/提审仍待验证。
- 另实际后续源审查：普通未关联任务的时长轮每个live选择同步共享快照/读写+WidgetCenter.reloadAllTimelines+本机通知协调，关联任务已经有320ms合并；两小时/分钟轮同用单拖动绑定，一轮结尾可能错误标另一轮结束。需要保本地即时反馈、以真实两轮任一活动判断/短合并、实际确认/离开/后台边界及同一真实Widget owner下最终提交，Start使用最新实际本地计划原子提交、失败保值不伪idle，不改正常旋轮/主题环；轮展示与关闭中的旧不条件scale/spring需尊重Reduce Motion。另 `ReadinessEngine.reason()` 硬编码中文、`ReadinessCard.effectiveReason` 直接显示，在实际英/韩/日/俄仍为中文；用相同实际有效信号/相同阈值的结构理由和已有L10n动态显示，语言切换不额外读取Health。主Dot已批准下一轮合并，不独立无意义构建。

## 12 月 26 日 · Mori长对话渲染/减少动态与系统隐私标记（待真实设备CI）

- #808实际完整验包已主Dot确认送达，不再发旧包。当前源 `MoriDetailSpaceView.conversationStage` 原eager VStack包含所有本机历史 `ForEach(conversation)`，每条assistant bubble实际重走Foundation Markdown格式化；输入更新、滚动及既有Mori状态更新会重评父视图。记录越久的同步绘制/重算成本有真实源码依据；不声称已在设备测出掉帧原因或FPS。按 [Apple LazyVStack](https://developer.apple.com/documentation/swiftui/lazyvstack) 和 [EquatableView](https://developer.apple.com/documentation/swiftui/equatableview) 只优化真正长列表。实际healthVisible 与 showingConversation && !preparingMessage 互斥，健康页仍eagerVStack+原nonlazyGrid、全部真实卡片测量及扭曲吸收路径不变；聊天页改原生LazyVStack，仅创建需要显示的消息，不裁剪/合并/清除任何历史。等值 `MoriChatBubble` 包含同一消息ID/完整内容/角色、主题色、深浅材质、字号、减少动态和系统privacy环境，跳过相同值的重评而不缓存/拷贝个人对话文件；消息读取/原生Markdown/Text选择/键盘草稿/同一ScrollViewReader/滚到长回复首行/底部ID和明确历史入口继续。真正Reduce Motion时消息插入/移除不飞动或缩放、自动滚动不强行动画、健康吸收中的额外avatar比例弹簧关闭；普通模式原曲线/形状/效果保留。
- 旧App SwiftUI具体健康数值/说明、readiness状态与原因、聊天内容、个人任务名/类别/时长、选中任务与计时数字、历史记录名/时刻/时长、任务聚合及本人格言等未接系统敏感标记（Widget此前已有）。此轮用 [Apple privacySensitive](https://developer.apple.com/documentation/SwiftUI/View/privacySensitive%28_%3A%29) 和 [RedactionReasons.privacy](https://developer.apple.com/documentation/swiftui/redactionreasons/privacy) 仅在真实系统提供privacy redaction reason时让对应敏感文字采用标准处理；明确自建AX row label/确认标题改为现有五语通用任务/专注记录名称，避免实际隐私环境仍读取私人文字，普通状态原信息及删除/完成/编辑热区留存。聊天及健康、readiness敏感实际内容在该隐私环境不朗读，普通iOS系统无privacy原因时不改任何视觉或交互，不主动叠挡、不强制应用退场/截图遮罩或伪称系统截图/录屏保护。用户无额外授权，实际签名设备与VoiceOver、隐私系统上下文、长历史滑动/首行及手感仍待物理验收。
- 此轮本地旧全source-only、健康域安全与新的互斥内容/完全历史ID、真实小组件/隐私标记/AX普通与隐私分支合同均通过；只把旧 `if showingConversation && !preparingMessage` 文字门槛改为实际同逻辑 `healthVisible = !showingConversation || preparingMessage` 及原生聊天分支，保留旧键盘/cancel/几何检查，未减覆盖。既有真Mac host保留不伪造UI帧率，无模拟器、自动demo、用户数据、真实在线请求、Worker/main。瑞士风格参考只入上文共享QA，尚未据此重做定稿视觉，保留04:18新模型偏好。

## 12 月 26 日 04:26 · #808 健康隐私域实证与验包

- Source `860178b64acfb1483352253819ba0cd3541cdfed`，[#808 run51841962652](https://github.com/sleepy177/FocusClock/actions/runs/51841962652) 两实际job终态success；58份本地source-only资源/源码/manifest/workflow 与真实Git tree逐blob一致、所有固定动效静态和8读取范围/新持久域合同通过。旧原Host60秒、几何206/控件151另3秒、在线67另7秒、终止及前台声52另8秒、真实ImageIO/删除55另7秒；独立健康host7秒同时真实日志 `Host coherent health read: 59 synthetic real Foundation date/calendar/window tests (midnight, zones, wall-clock rollback, DST 23/25h, leap/year boundary, half-open baseline). No HealthKit or personal data.` 及 `Host health-derived memory isolation: 50 synthetic real policy, encoding, actual Mori engine, legacy preservation and late-observation checks. No personal data or HealthKit.` 验真实持久JSON不被健康事件/晚到动作改变、已有状态保留、当前低/高真实Mori表达及Reduce Motion，非实际HealthKit权限数据或UI验证。双真实Mac CPU BGE/旧私有历史39秒，中512 cosine1.0/英384 0.99999964，Swift parse及XcodeGen实际过；Xcode26.6/iPhoneOS26.5 ARM64 Release真实 **BUILD SUCCEEDED**（377秒，较慢但正常终态）无编译warning。
- [实际 artifact17870319097](https://github.com/sleepy177/FocusClock/actions/runs/51841962652/artifacts/17870319097) 外ZIP135884143 bytes SHA `1455863093470895d18add060ddf8154ada89498796269d3fdd10c7a0bd56a47`，双CRC均过，唯一IPA136160703 bytes（136.16MB）SHA `618205508967a9c1a22f1bc00436ed0b4c282376fb8e49e893a8b06518473670` 与真实CI一致。两ARM64 unsigned/1.0 build808无签名或provision，双PrivacyInfo逐值、15表135份真实本地化值、Metal93004、双BGE FP32权重/独立中512英384 metadata、两MIT、先前本机/在线/图片/健康日期文案及新增五语“当前健康内存、不新增普通偏好或历史、旧备份不能删”实际只存在于App，Widget和产品不含Host合成代码。两目标实 **UIRequiredDeviceCapabilities=['arm64']、UIDeviceFamily=[1,2]，无强制HealthKit、ATS例外和UIBackgroundModes**；签名后实际可用性、App Group/HealthKit权限仍待核，不宣称免费签名解决。完整Library已保存且主Dot确认实际交付，不重复旧#807或#808。
- 本轮当前健康推断不新增至普通历史或Mori持久身份，真实当期显示/建议/动作/材质保留、手动自评与普通非健康学习保留；未修改既有历史字段、旧身份的历史标记，也未改以前系统备份、未实施旧数据迁移，旧来源混合备份仍是提审明确gate。已实查Apple 5.1.3(ii)及系统排除提示的局限；书面事实/真机/签名审核必须分开。不模拟器/实际个人健康/线上服务/Worker部署/main。

## 12 月 26 日 04:22 · 用户补充瑞士风格设计参考（共享后续QA）

- 用户原链接 https://b23.tv/hZr3xOG ；LinkDigest积分已耗尽，未读取完整原视频或逐帧，主Dot实际核对原B站公开章节及简介 https://www.bilibili.com/video/BV1hWar6SEVP/ ：00:51 网格、01:26 无衬线、01:56 左对齐、02:19 客观留白。官方历史参考 [瑞士国家图书馆 International Typographic Style](https://www.nb.admin.ch/en/the-international-style-1950-1970)、[瑞士官方 Swiss Style tradition](https://www.aboutswitzerland.eda.admin.ch/en/swiss-style-forever-the-story-of-a-graphic-design-tradition)。
- 结合用户已有“视觉对齐”、均衡设备R角与“让布局本身承担解释”的标准：统一可响应栅格/光学对齐、主要数值与标签的层级及基线、重复间距、有用留白、克制强调色、少次级文案。不能误将“瑞士风”当作强制全黑白/平面，保留用户确定的iOS当前液态玻璃、主题圆环、通知等高融球拉丝、真实Mori、原生共享展开和其它获认可动效。作为后续实际视图审查准则，不为单纯参考文档构建、不虚称真机验收。
- 12/26 04:18 用户另明确知序未来按需使用 GPT-6.3-Astra 中/高推理；当前真实Work周额度限制未解除，正常可用6.2能力继续，待正常恢复并由主Dot核实选项后在已核验干净单写边界交接；不声称已经恢复或尝试绕开。继续原开发分支及现有无模拟器/自动demo边界。

## 12 月 26 日 · 健康派生数据仅当期内存/不新增普通备份（待本轮真实CI）

- #807 已由主Dot确认实际交付，不再发旧包。本轮实际修复 `finishSession` 新历史只保存用户明确手动自评 `stateRaw`，不再以 HealthKit `liveHealthReadiness?.level.rawValue` 补值。旧schema、普通专注/任务备份政策、历史原字段及记录保留，不从旧混合值猜来源、没有新增真实健康读取/网传。当前该历史字段无图表读取；保留明确手动值及同ID事务。
- 原 `onChange healthKit.snapshot` 曾向真实持久化 `MoriIndividualState` 应用 `.readinessChanged`，并由 `recordMoriAction` 将健康影响的实际动作/冷却间接写普通UserDefaults。新增原生纯 `FocusHealthMemoryPolicy`，保持既有MoriBehaviorEngine不改：current-health-estimate 只对持续身份的**独立值副本**施加当期已有状态机倾向、同一实际表达与眼睛/几何/Metal材质；动作观测明确捕获当期健康来源，延迟回调、撤回、跨日或手动模式不将旧健康动作误当普通动作。真实健康动作冷却为非Codable SwiftUI runtime state，停止/失效即不再使用，普通触摸、专注完成、非健康动作/冷却及用户manual正常沿原策略持久；不改已有普通备份和原数据。再次绘制同一健康读数不累积事件；真实初入健康卡、思考44刻线、退出和全部用户定稿视觉不修改。
- 五语言实际授权说明及Settings“隐私与数据”改为当前健康值/推断在内存、不添加到新专注历史或普通偏好、不写Apple健康/不发Mori AI。明确旧版本可能保留粗略状态或历史备份，现有历史不会自动擦除，App无法核实/清除以前系统备份。无需用户再次授权更多健康类型，现有授权、可选读取、用户自评、推荐、拒绝/停止体验保留，仍无医疗诊断。
- 12/26 实查 [Apple 5.1.3(ii)](https://developer.apple.com/app-store/review/guidelines/) 个人健康信息iCloud限制、[Apple HealthKit保护隐私](https://developer.apple.com/documentation/healthkit/protecting-user-privacy)、[Apple iCloud Backup优化](https://developer.apple.com/documentation/foundation/optimizing-your-app-s-data-for-icloud-backup)。备份排除标记只为系统指导、某些文件操作重置、每次保存应重设，不能保证从未进任何备份或替用户清理旧备份。旧 `stateRaw` 同字段混合手动/健康、旧Mori持久状态可能已含来源不明的类别/倾向；不自动打标重写旧记录或改变所有普通历史的备份。正式候选若需存量迁移，先明确用户选择、仅备份排除的受保护本机位置逐字节留存旧原始文件/受损及特殊旧偏好，核读回+确实路径/属性后才能独立准备保普通备份的清洁副本，任何失败停原样、可回退，需签名设备验证及单独审批；已有系统备份非本App可保证删除。当前不实现或执行迁移，不声称旧存量/系统备份/实际提审已解决。
- 本轮全旧source-only关卡及新真实持久/健康态分域合同通过，本地只读源与独立合成验证，不读用户健康或账户。扩展同一独立有界Mac Foundation host，真实状态机低/高/减少动态、durableJSON不变、过去混合值保留、实际事件和动作来源晚回调、当前读取退出/手动覆盖，待正式Mac运行及正常设备Release；不是设备HealthKit权限、备份或视觉实测。无模拟器、自动demo、真实外网调用、Worker/main。

## 12 月 26 日 04:08 · #807 健康查询日/时区一致性实证与验包

- Source `6dc17fbc029e8ecbc4b7ecc3c000ff2bb558334e`，[#807 run51840163809](https://github.com/sleepy177/FocusClock/actions/runs/51840163809) 两实际job终态success。58份本地原生源码/资源/manifest/workflow与真实Git tree逐blob一致；全部原静态和新8查询统一scope、真实当前日检查、四授权刷新入口不增通过。旧Host40s、紧凑206/原生控件151另3s、在线67另5s、终止及前台声音52另6s、真正照片ImageIO/删除55另7s；新增独立Mac Foundation4s真实日志 `Host coherent health read: 59 synthetic real Foundation date/calendar/window tests (midnight, zones, wall-clock rollback, DST 23/25h, leap/year boundary, half-open baseline). No HealthKit or personal data.` 双真实CPU模型/私有历史54另59s，中512 cosine1.0/英384 cosine0.99999964，解析/XcodeGen通过。真实 Xcode26.6/iPhoneOS26.5 ARM64 Release **BUILD SUCCEEDED** 171s 无编译warning。
- [实际 artifact17870091936](https://github.com/sleepy177/FocusClock/actions/runs/51840163809/artifacts/17870091936) 外ZIP135874778 bytes SHA `3e8c7a36c02cc44d357b9a301e186e4533dd62674e6242f13f6d730143f4453d`，两层CRC均过，IPA136153124 bytes（136.15MB）内SHA `8ebfe986018ccbf1d5298ea6e28b696a2d06ac59c8ceff2dc17a61aab8f9e61f` 与实际CI一致，两ARM64未签名1.0/build807、双PrivacyInfo、15表135值、Metal93004 bytes、真实双BGE权重与512/384 metadata、双MIT和前轮五语文案；五语过期读取提示实际只在App，Widget和产品均无host测试内容。Library已保存且主Dot确认实际交付，不重复送达。无模拟器、HealthKit真实调用、真实用户信息、线上服务调用、Worker部署或main。
- 仍需物理签名验证实际授权/SDK健康日切换与系统可用性。另一实际提审隐私发现（不声称有任何实际云上用户数据）：旧版将 HealthKit推导的简略readiness填入普通可备份 `SessionRecord.stateRaw`（旧manual和健康共用字段且无来源标记，没有现有图表读取该字段），并在 `MoriIndividualState.lastAppliedReadinessLevel` 经真实状态机存普通UserDefaults，虽不主动上传原始健康数据，与“仅本机”的隐私目标和 [Apple 5.1.3(ii)](https://developer.apple.com/app-store/review/guidelines/) 有潜在冲突。主Dot已批准下一轮仅禁止新的健康推断进入普通备份，保留手动及旧混合历史、基于当前真实健康的实时建议与已有角色表达；不要擅自改整个历史备份策略或清除旧记录。旧有混合字段/备份正式提审仍为 gate。Apple [backup exclusion](https://developer.apple.com/documentation/foundation/optimizing-your-app-s-data-for-icloud-backup) 是系统排除提示而非永不备份/恢复保证，重写需重新设置，不能追溯清除过去备份。后续只设计保原精确字节、验证成功才转换、用户能选择恢复的本机保护方案，未获同意不实施旧数据迁移。

## 12 月 26 日 · 健康快照同一查询日/时区及过期状态（待真实设备CI）

- #806 实际通过并由主Dot确认已向用户交付，不再重复发。现审计真实 `HealthKitService`：原8个并发查询分别用 Date()/Calendar.current，心率与HRV七日回调中再取 Calendar.current；跨当地午夜/时区时本期与基线可能来自不同日期窗口。原 `latestSignals` 与 `snapshot` 无查询日检查，长驻前台时健康卡、Mori状态判断和专注结束时的健康派生字段可能误作为今天，点击旧推荐也缺少即时检查。
- 本轮统一实际 `FocusHealthReadScope`：捕获同一参考瞬时、固定 Calendar/TimeZone、当地日起止、昨日及前七日开始，八条现有查询同源；当前睡眠仅剪到实际读取时间，RHR/HRV原样本的基线为半开区间、同一固定日历分组，保持真实健康类型及比较规则。25/23小时DST按日历而非24小时计算，活动集合查询也带同一日历/时区。发布原始当前样本与有足够证据的估计为单个原子视图状态；提交和读取都检查是同当地日/时区/非未来查询瞬时。沿既有前台时钟释放昨天的内存样本，不加健康读取、后台监控或缓存，不改变手动自我评估；刷新期间旧同日有效样本可以保留，实际新空样本替换，不复活旧分数。用户在现有健康卡点击重新读取，过期场景以五语真实解释代替错误权限推测；旧推荐点击也会重新核对当前值。原授权代次和现有四个刷新调用地点不变，不读真实用户健康数据、无用户数据网络/Worker/main。
- 本地完整旧source-only验证及新静态（8调用同域、没有任何回调实时取Date/Calendar.current、四个实际刷新入口不增、真实当前判断）已通过。新增独立有界 Mac Foundation host 59项合成实日期/时区窗口：北京时间午夜、时区切换/相同偏移但不同zone、系统时间回退、夏令23/25小时、闰日/年份及真实half-open截止，等待实际宿主运行及iPhoneOS Release。非HealthKit权限/系统采样/设备UI实测；签名真机必须核前台跨日、时区改变、停止读取/晚回调、点击刷新、无数据和继续专注。保留已经定稿的#787/后续所有原生视觉。

## 12 月 26 日 03:51 · #806真实ImageIO像素/照片隐私回归及IPA验收

- Source `e82be1f9f70f4271888b8b867b96d0f893b6ed85`，[#806 run51838107119](https://github.com/sleepy177/FocusClock/actions/runs/51838107119) 两实际job terminal success；57份Git源码/资源/manifest/workflow与隔离静态逐blob相等，全旧静态、原Mac恢复/通知/隐私40秒、206几何/151原生控件3秒、在线67另5秒、终止与前台声52另5秒、新真实ImageIO及删除代次8秒、双模型真实CPU/私有历史54另22秒（中source cosine1.0/英0.99999964），Swift parse/XcodeGen通过。Xcode26.6/iPhoneOS26.5 ARM64 Release实际 **BUILD SUCCEEDED**（201秒）无编译warning。

- 真正Mac ImageIO日志 `Host actual ImageIO oriented synthetic 4200x3150: active 2160x2880 24883200 pixel bytes; thumbnail 240x320 307200 pixel bytes; JPEG 111033 bytes.` 独立55项实际source ImageIO/像素格式/方向/metadata/文件所有权与删除generation测试全部通过，不操作Picker UI、模拟器或真实用户照片。实际合成GPS不复制至新的JPEG、原图/旧照字节不改变，失败/取消/已真实删除但索引仍有retry entry不接收过期回调，未删其它照片；测试黑/白对照保持真实深浅材质判断。不用合成图JPEG尺寸推断用户所有图或iOS解码峰值/真机FPS。两模型继续实际真Mac CPU通过；不等于iPhone GPU/NE实测。

- [实际 artifact17868929330](https://github.com/sleepy177/FocusClock/actions/runs/51838107119/artifacts/17868929330) 外ZIP135870768 bytes SHA `acfe1a34ba1bcc6715bec2561d212d2808cbadaadd517b692b2f6f5c52618a91`，唯一IPA两层CRC全过，IPA136147683 bytes（136.15MB）SHA `8839e30587e62f2bd28f28e1be333cb1f5cf2eb93898946f1ff3a2340666d9cf` 与真实CI完全一致；实App和Widget均ARM64未签名/profile、两实际Info.plist版本1.0/build806、双PrivacyInfo逐值源一致、Metal93004 bytes、双实际FP32 BGE metadata/独立校准原型中512/英384、两MIT许可、五种App健康用途与两端13系统meta共15表135值等全部核；App二进制实际新本地照片临时导入路径/五国语言照片保存失败说明，Widget未包含导入实现，Host-only合成测试没进产品。已保存Library且主Dot确认已向用户交付，不重复旧#805或#806。

- 现真实源码稳态仅选中一份高质量实际像素背景（最长2880）、图库≤8小预览（320），取图file-first、临时拷贝保护并清理、串行后台实际像素采样、用户最后选择及物理删除墓碑归属正确。现有图库原图不自动重写/删除、不上传；正常UI材质/裁切/模糊/其他用户#787视觉保留。实际签名设备PhotosPicker/iCloud、极端图像、UI手感/内存/RSS/温度、安全组/健康/线上真实服务和提审仍待验证；无模拟器、录像、真实外部网络服务调用/用户照片、Worker部署/main。

## 12 月 26 日 · 背景照片真实像素预算、单活动图与已删除照片晚回调隐私（待设备CI）

- 实源原 `BackgroundGalleryStore.save` 用UIImage点尺寸“1440”及 UIGraphicsImageRenderer 默认设备scale，3×可能输出4320像素；更严重实际 `bgImageCache[saved.id] = uiImage` 缓存Picker原始整张图而非缩图，启动又真实decode全部最多8张，48MP图片单张典型4字节/像素已约192MB、保存或缓存多张存在明显内存风险。按 Apple [ImageIO真实像素上限](https://developer.apple.com/documentation/imageio/kcgimagesourcethumbnailmaxpixelsize)、[ImageIO orientation transform](https://developer.apple.com/documentation/imageio/kcgimagesourcecreatethumbnailwithtransform)、[WWDC iOS memory](https://developer.apple.com/videos/play/wwdc2018/416/) 改为真实原生 `CGImageSourceCreateThumbnailAtIndex`，HEIF取实际primary、按照片EXIF方向/比例、最大2880实际像素当前选中背景（近主流iPhone/iPad屏幕长边）及320像素图库缩略图，≤8份缩略且稳态只保留单一活动高清图，切换时先真实解码准备再同步更新，旧背景可继续显示、不加遮罩、不改裁剪/模糊/颜色/玻璃走向。保持正常SDR色域，异常高位深在已降采样像素上归≤32bit。原旧图库文件只读显示降采样，不重写或删除原用户照片，不截断旧索引。
- 真实PhotosPicker优先原生 [FileRepresentation](https://developer.apple.com/documentation/coretransferable/filerepresentation/init%28importedcontenttype%3Ashouldattempttoopeninplace%3Aimporting%3A%29) 在provider临时URL有效期间复制到App私有受保护tmp；仅部分provider给Data时使用接受大小有界的同一路径（原系统传输自身分配内存不能由客户端提前保证）。接受源编码≤200MiB及96MP/有效尺寸，实际已缩小的JPEG derivative≤24MiB/2880px，通常远小于该上限。不会以原图UIImage整图解码；后台serial actor按真正像素处理，已取消队列不等待前台卡死。新JPEG使用已取向像素、0.86质量不复制原EXIF/GPS，不触碰存量照片。临时副本在成功/失败/取消后释放，异常崩溃残余仅清本App明确临时目录的自有UUID副本，保护目录不是符号链接；不自动删任意现有图库/原照、不申请额外权限或网传。选中本机/系统iCloud Picker行为仍须签名真机；宿主没有操作PhotosPicker服务。
- 实源另一隐私竞态：物理删除成功但索引提交失败时保留可重试条目，旧启动/选择异步图像返回可能因ID还在索引而重新填回已删图。现在实际删除或确知不存在马上打进程内tombstone并清该活动图/缩略、取消相关选中任务，哪怕索引持久化失败仍拒全部迟到回写。删除本身失败不作标记/不移除条目；仍需用户二次确认；不同条目完全不影响。选图使用精确ID/filename和generation，连相同素材的新选取也不能被旧回调覆盖，旧文件仍原样；未完成Picker不会因后选颜色/图库其他条目被覆盖，失败保留已选背景及原数据，五语言已有失败语义并建议尝试较小图。
- 新独立Mac ImageIO宿主直接处理合成4200×3150带方向/GPS测试照片、实际设备无关native输出尺寸/像素字节/色彩、JPEG方向与隐私metadata、旧照字节原样、原生文件copy/取消清临时、失败与删除generation以及实文件删除。只有合成图/临时文件，不是用户照片或截图，无UIKit显示、模拟器、录屏、真实外部网络。实际隔离全旧静态及两YAML通过，保留真实CPU双模型、终止/前台52、联网67、几何206/151和原恢复宿主；再合并一次正常设备Release。图像内存预算是真实输出像素/稳态缓存策略，不冒称iPhone RSS/掉帧/温度/真实解码内部峰值已测；实际真机超大照片、EXIF方向、快速改选、取消/删除及深浅视觉后续验收。用户已确认的#787效果、计时/任务/Mori/权限等不动，main/Worker不动。

## 12 月 26 日 03:26 · #805真实终止投影/前台音效回归与设备IPA验收

- 源 `e5f93a954b9c3443565c6f0c561e4cb0cd7543f5`，[#805 run51834990662](https://github.com/sleepy177/FocusClock/actions/runs/51834990662) 两job真正terminal success；55份实际Git源/资源/manifest/workflow当地逐blob一致、全旧静态，原Mac恢复/通知/隐私38秒、206几何/151控件4秒、网络67合成6秒，新独立5秒 `Host journaled Activity retirement and foreground sound: 52 actual owner, raw-publication failure, durable terminal, no-history and foreground-window cases; no ActivityKit or notifications invoked.` 原Mac CPU双模型/私有历史54另25秒重复真实推理中文源cosine1.0/英文0.99999964、已知意图/域外均过，Swift parse/XcodeGen成功。Xcode26.6/iPhoneOS26.5 ARM64 Release实际 **BUILD SUCCEEDED**（303秒），无编译warning（GitHub Actions Node20工具迁移提示仍独立）。

- [实际 artifact17868171789](https://github.com/sleepy177/FocusClock/actions/runs/51834990662/artifacts/17868171789) 外ZIP135839603 bytes SHA `62ebedc7df630e4807bae9882a50171bfa0dd0a4a531acf72e2c40f1096ac015`；唯一IPA实两CRC通过，IPA136116318 bytes（136.12MB）SHA `268d9b5459952166071f12aaebad474fd683a709c9df99a77c015e34e81fd90c` 与实际CI一致。两端实际Info.plist版本1.0/build805、两个ARM64可执行无签名/profile、双PrivacyInfo源相等、Metal93004、双BGE FP32实metadata/独立词元/原型中512/英384、两MIT许可、五语言健康/两端系统元数据15表135值逐项一致、Widget无健康用途、提醒namespace仅App，五语言线上/本机错误真实二进制、合成Host-only测试没进产品。已保存Library并由主Dot向用户实际交付owner下载和GitHub备用，不重复发#805或旧#804。

- 真实效果边界：合成宿主验证经真实存储独立journal、第二次raw提交失败仍可允许旧同ID终止投影，而活跃新ID/未知/损坏不会误结束，journal acknowledgement与历史仍按真实提交；包括自然、休息、短/零终止不伪造统计。连续已知前台迟到不再因后台预约启发误压App选声，跨后台/未知保留旧去重、禁用仍不播放。实际用户签名设备锁屏/灵动岛、通知/声音/共享和真正App Store审查仍待；未调用ActivityKit/UNUserNotificationCenter、模拟器/录屏或线上服务，不改Worker/main。用户固定原生视觉不动。

## 12 月 26 日 · 精确终止journal独立退休旧灵动岛、已知连续前台完成声（待设备CI）

- 实源确认App `finishSession` 与Widget `finish` 此前把ActivityKit最终结束绑定到第二次raw idle/next-plan发布成功。有时独立终止journal已真实接受、同一ID的有效`readForMutation`已恢复为终态、App UI/本机提醒都结束，但第二次写失败时没有派发岛卡最终状态，仍留旧运行计时等待前台恢复。现在仅接受真正已验证精确journal，经新的 `mayRequestJournaledFinish` 检查真实有效owner允许退休该ID，调用同一个有序`finishJournaled` → `finalize`，ActivityKit执行中再次检查owner。若同ID仍active/paused、未知/坏数据、未存储则不能早结束；若真实不同新ID已开始仍只结束旧A，绝不终止新B。不提前ack/rewrite journal，旧raw idle/下一计划提交和历史记录验证仍独立必须完成；正常原生完成/Widget即时结束完全保留，旧legacy补偿不弹迟到完成态。依据 Apple [Activity.end/dismissal](https://developer.apple.com/documentation/activitykit/activity/end%28_%3Adismissalpolicy%3A%29) 真实App前后台可请求结束，不保证操作系统及时展示。
- 可选本机倒计时提醒已明确opt-in，原 `willPresent` 对自家提醒返回空（前台声音由App播放）；旧代码却只要已预约匹配截止并迟到>2秒即压App完成声，即使App从未实际进入后台，可能二者都不响。新增仅进程内连续前台开始时间，实际active建立、真正background清除、普通inactive/系统提示不重置。若真实截止位于这段，保留用户选定的App声；实际跨后台/未知进程仍保留旧可能去重复规则，accepted不等于实际收到，不声称系统送达，更不覆盖用户关闭声音。Apple [ScenePhase](https://developer.apple.com/documentation/swiftui/scenephase)、[前台通知委托](https://developer.apple.com/documentation/usernotifications/unusernotificationcenterdelegate/usernotificationcenter%28_%3Awillpresent%3Awithcompletionhandler%3A%29) 为公开接口。没有新权限、后台常驻或实际通知发送测试。
- 新增独立有界真正Foundation `Scripts/FocusProjectionTerminalCheck.swift`，用合成专属defaults执行实际clock/journal/mutation：真实A先结束、第二次raw写因有效归属变化被拒、原bytes与journal保持、有效终态许可旧岛X、缺/坏存储明确拒绝、B后来实际开始不受旧A影响，并覆盖自然、休息、短轮/零正计时不添历史、已知前台迟到、真实背景/未知及关闭声音。只校验真实owner与控制策略，不调用ActivityKit或UserNotifications、不使用真实数据。保留全部旧恢复/隐私/通知、几何151/206、在线67及真实Mac CPU双模型54宿主、#787已认可全部视觉。当地源隔离全静态、两YAML已过；下一次真正iPhoneOS Release合并一次，如需用户真机验证只在交付后安排。无模拟器、真实外部网络、Worker部署/main；免费签名AppGroup与系统到点交付仍未完成独立签名设备验收。

## 12 月 26 日 03:05 · #804真实Mac CPU双模型推理、私有历史及设备IPA最终验收

- 源 `2b40b030dcaa0349142134f03113fcb23d330e60`，[#804 run51832139995](https://github.com/sleepy177/FocusClock/actions/runs/51832139995) 两job真实terminal success；54份实际Git源/资源/manifest/workflow与当地全静态隔离文件逐blob一致。旧恢复/隐私/通知Foundation 55秒、206几何/151控件另3秒、联网有界67另9秒，真实Mac Intel CPU Core ML新宿主48秒、Swift parse/XcodeGen全成功。实际Xcode26.6/iPhoneOS26.5 ARM64 Release **BUILD SUCCEEDED**（336秒），无编译warning；GitHub Actions Node20强制Node24的工具迁移提示不属于App编译错误，后续适当更新经过验证的actions依赖，勿为它重复IPA。

- 真正模型日志：两原模型以macOS SDK编译并由实际 `MoriOfflineCoach` CPU配置预测，中文完整96 token ID/mask与独立PyTorch校准完全匹配、512有限向量、source cosine **1.0**；英文96 ID/mask匹配、384有限向量、cosine **0.99999964**，均严格超过0.98。中文与英文的已知分心语句真实分类、根据中断证据输出10分钟建议、域外天气真实弃答通过。总日志 `Host actual bilingual offline models and private history: 54 synthetic CPU, context, synchronization and cancellation checks; no simulator or network service.` 实际旧偏好/权威文件同步注入失败不替换、损坏保留、成功清理孤立暂存与显式空记录防复活等同一真实源码执行。#803仅错误先验维度断言停止、无真机IPA，#804只纠正宿主固定为中512/英384、产品源未二次改动。

- [实际artifact17867620255](https://github.com/sleepy177/FocusClock/actions/runs/51832139995/artifacts/17867620255) 外ZIP135832728 bytes SHA `9a8b27e1404553be8cbde7f619d9522b55961b3438fc0c6873ece20c55082d8b`；唯一IPA双层CRC均过，IPA136109051 bytes（136.11MB）SHA `5fcc692d0243a4a2e3cf19d3364647dcb271b50a8477318885cdcaf9435c35cd` 与真实CI一致。两端实Info.plist版本1.0/build804、App与Widget实际ARM64未签名/无profile；双PrivacyInfo源值一致、Metal93004 bytes、两原实际FP32权重/两MIT许可、5种App健康用途及两端系统本地化共15表135值逐项一致，Widget无健康用途或提醒namespace。设备实际Core ML metadata及校准/28原型各自中文512/英文384，实际App二进制含五语言本机失败与之前联网回复超限说明、恢复未回复不误称取消，Host-only合成测试代码/文字未打进产品。实包已保存Library，主Dot已向用户交付owner Library下载与GitHub备用，勿重复发#804或旧#802/#803。

- 用户认可#787及其后视觉原样保留，不声称已验触控/帧率/NE；**Mac CPU通过只证明这两个固定模型在本机宿主的实际回归**，真签名iPhone/iPad的Core ML computeUnits=.all、CPU fallback、真实内存温度、HealthKit/AppGroup、用户手感及生产线上服务待独立验证。无模拟器、录屏、真实用户数据/网络服务调用、Worker部署/main修改；App Store签名、实际正式合规和地区/上线服务门槛不变。

## 12 月 26 日 02:51 · #803真实宿主先验维度误断言，一次有界纠正（未有设备IPA）

- 源 `502eac0e5514995ffd2f13d30b3735a331c600a1` [#803 run51831334449](https://github.com/sleepy177/FocusClock/actions/runs/51831334449) 模型准备及全部原静态、Foundation恢复/隐私/几何、联网67宿主均实际成功；新Mac Core ML两份模型已实际编译，但新宿主在中文独立参考向量先验错误硬编码384维的断言处终止，未抵达模型推理/设备编译，无IPA。
- 重新实下载已验#802，外/内SHA及双CRC再次匹配：中文真实校准96 ID/mask、512有限向量(norm约1)、28原型全512；英文96 ID/mask、384有限向量、28原型全384；实设备编译模型metadata outputSchema分别Float32 1×512/1×384。转换脚本由原固定 `model.config.hidden_size` 验证原型；官方 [BAAI/bge-small-zh-v1.5](https://huggingface.co/BAAI/bge-small-zh-v1.5) 和 [BAAI/bge-small-en-v1.5](https://huggingface.co/BAAI/bge-small-en-v1.5) 规格一致。只修宿主维度按原模型严格分别512/384及日志，不改真实产品源、不降低词元、有限、cosine>0.98、已知意图、域外、隐私和取消覆盖；正常有界替代CI一次。

## 12 月 26 日 · 真正Mac CPU双语Core ML校准、准确本机建议与私有历史同步（待设备CI）

- 当前已交付候选#802以前的设备CI只验证本机BGE的已打包权重/FP32/许可与实际iPhoneOS编译，没有在明确禁模拟器后重新执行两份真Core ML模型推理。新增有界独立Mac CPU宿主 `Scripts/MoriOfflineModelCheck.swift`：用原锁定两 `.mlpackage` 在实际macOS SDK独立编译到临时Host.app、真实 `MoriOfflineCoach` 的DEBUG-only CPU校准接口和同一已载CPU实例；与转换时独立生成的96枚输入ID/attention mask及各原模型512维（中文）/384维（英文）FP32向量比较，真实cosine>0.98、已知分心语句、真实按中断历史给10分钟建议、域外天气弃答、取消及非中英输入不自动联网。依据 [MLModelConfiguration.computeUnits](https://developer.apple.com/documentation/coreml/mlmodelconfiguration/computeunits)、[MLComputeUnits.cpuOnly](https://developer.apple.com/documentation/coreml/mlcomputeunits/cpuonly)。固定合成语句/临时数据，不调用任何实际线上服务、不使用真实用户数据、不模拟器。Mac CPU推理不证明iPhone Neural Engine/GPU、真机时延/温度或真实场景泛化；设备现有.all及CPU fallback、两模型精度/权重和全部认可视觉不重做。
- 实源本机AI统计此前只判七日下限，系统时间变动后的未来完成时间及零时长记录可能影响真实建议与Mori状态。统一以同一当前时间、有效正时长、滚动7×24h闭边界且不含未来；最近十轮仍按真实已观察日期，但未记录中断标志的旧轮次不假装成顺利结束，分别用真实已知中断样本分母。本机只消费已有本地专注计数/总时长/已知中断及待办数，不添加健康读取/上传，不修改或删历史记录。复盘文案准确称“已标记”中断；不把Mori当通用生成式模型。
- 离线CoreML/Bundle失败原先根UI可显示底层英文/中英混合甚至本地文件路径；使用当前五种应用语言解释设备端暂不可用、可重试/完整安装且本次不会自动联网；线上未识别内部错误也归已知本机通用提示，不将底层实现细节暴露给用户。真实已取消与重启后未收到回复分开提示，原Retry文字保留、真实44pt热区，不改正常composer/思考/健康/转场。
- 私有对话事务此前原子rename前仅读取新文件回验，无显式同步文件数据。现在回验后通过真实 `FileHandle.synchronize()/close()` 再rename；同步失败保留原权威数据和旧副本、不接受新提交。原驱动单App根Scene，#802设备Info.plist实际没有启用多个场景的UIApplicationSupportsMultipleScenes ([Apple](https://developer.apple.com/documentation/uikit/uiapplication/supportsmultiplescenes))，Widget不读取此App私有目录。崩溃留下的保留前缀 `.pending-` 仅在权威历史正常读取/保护成功或成功提交后尽力清理，损坏/不可读不得清理；显式确认清除仍严格清理并提交权威空文件，失败不假称清除。仅本机现时文件，不承诺旧系统备份/服务器副本删除或掉电级耐久。新增合成实际同步前失败注入，核权威字节/旧偏好/旧暂存文件保留、成功回读/替换/清除/防复活和无关文件不受影响。
- 实际隔离源全静态（五语言、全部旧固定视觉、168轨67,536反向采样、51 Swift/Metal uniforms等）与两YAML通过。一次合并正常iPhoneOS Release，独立Mac宿主有限6分钟；旧恢复/通知、几何和#802联网67合成不删减。未进行真机、生产Worker调用/部署、模拟器或main。

## 12 月 26 日 02:33 · #802真实有界在线回复宿主与设备IPA验收通过

- 源 `85549e0df31ac6bdf1e1ad8ac491160f8ebd88d7`，[#802 run51828681304](https://github.com/sleepy177/FocusClock/actions/runs/51828681304) 两真实job terminal success；本地隔离静态的50份实际Git blob一致，原Mac恢复/隐私/通知宿主41秒、原几何206及原生控件/AX151另4秒、新实际服务源 `Scripts/MoriReplyLimitCheck.swift` 独立5秒，日志 `Host bounded Mori reply: 67 synthetic byte/UTF-16, HTTP, privacy and cancellation cases; no network request or graphics runtime invoked.` 全部旧固定视觉/Swift parse/XcodeGen保持。Xcode26.6/iPhoneOS26.5 SDK设备Release实际 **BUILD SUCCEEDED**（234秒），无日志warning。

- [实际 artifact17865900462](https://github.com/sleepy177/FocusClock/actions/runs/51828681304/artifacts/17865900462) 外ZIP135831593 bytes SHA `e80629ff72ae7165e3f4c7dfeb7280d0ed691f449eaf8c4f5123a0ecba3f81f9`；唯一IPA两层CRC通过，IPA136107068 bytes（136.11MB）SHA `a26c82a1b5b80bdda987ad615faefb35ec4d9ea9df8ac3669a84fb1647b32a47` 与真实CI一致。两端Info.plist实际1.0/build802、ARM64 App+Widget均无签名/profile，双PrivacyInfo与实际源完全相等、Metal93004 bytes、双FP32 BGE权重与manifest/双MIT许可证、五语言App健康用途和App/Widget元数据共15表135个值逐项一致、Widget没有提醒namespace/健康用途。实际App二进制包含五种超限回复译文、Widget未出现新AI文案。已保存Library交付候选，主Dot决定按阶段是否发送，勿再发旧#801。

- 本轮实际只改变Mori联网接收、真实HTTP状态安全呈现及失败重试提示：128KiB逐字节上限、12,000 UTF-16回复、超限取消、无远端error正文/底层网络原文泄露、禁隐含cookie/credential/cache，既有线上同意、撤回、不同接收方、本机模式不回退。没有真实网络请求、生产配置读取/Worker部署、模拟器/录像、main修改。客户端实际编译与合成边界证明不等同已验证真实网络超长/压缩/重定向行为或生产服务、签名真机/用户体验。用户全部#787已确认原生材质与转场不改。正式服务身份/预算保护、生产模型/留存/地区合规和App Store签名/用户设备仍待独立验收。

## 12 月 26 日 · 客户端Mori安全接收、原生错误提示、生产门槛（下一设备CI待证）

- 实源发现 `URLSession.data(for:)` 旧路径一次性接收全部第三方回复，缺少实际解码字节和文本上限；自定义端点或异常服务可使进程内存、JSON/Markdown布局与持久聊天增长失控。现用 Apple [URLSession.bytes(for:)](https://developer.apple.com/documentation/foundation/urlsession/bytes%28for%3Adelegate%3A%29) 读取真正异步字节序列：先拒绝超过128KiB的已知长度，再以实际解码收到的字节计数，在下一字节会越界前取消 `AsyncBytes.task`，缺声明/压缩等不绕过；JSON解码前和回复原始UTF-16 12,000单元再作防御性上限。默认Worker上游实际max_tokens 700，正常小回复不截断；超大回复整体失败，不写入半段/污染历史。迁移来的超大原始最新用户消息也须先符合同一2,000 UTF-16上限再编码，历史同接收方的前缀保留整字符，真正新消息不被截断。
- 真实status先于处理数据，300–399明确拒绝重定向，非2xx只用HTTP状态分类，本机不解码/展示任意服务error正文或网络底层原文字串；在线可识别错误以当前应用用户所选中、英、韩、日、俄语自然显示，401/403、413、429区分，无法解析/空回复/超限/超时/网络有清晰可重试信息。任意正常回复仍由用户选择的服务生成，非信任App自有文案。
- 公开 Foundation [ephemeral](https://developer.apple.com/documentation/foundation/urlsessionconfiguration/ephemeral) 本身仍可保留进程内cookie、credential/cache；关闭真实自动cookie发送/接受、三者storage和每请求cookie处理，不额外引入授权信息或证书信任绕过。实际Task取消在建立会话前、读取过程中、解析前检查并取消网络任务；现有接收方/模式/明确同意检查、转发拒绝和已提交取消/撤回后结果ID守卫继续。只停止未来发送与本机结果接收，不能从服务器撤回其实际已收到的内容。所有用户认可的 #787 原生视觉、输入/健康吸入/思考转换和独立本机模式不改。
- 本地隔离源静态（五语言、旧全部固定视觉/168轨67,536采样等）及两YAML真实通过；本轮新增单独有界Mac Foundation合成执行，测试实际服务代码精确字节、越界不增长、Unicode/emoji/JSON、重定向与真实状态、超大旧消息和同接收方隔离，先取消任务不创建会话；保留原两宿主及全静态，**不请求任何线上服务、不使用用户数据、不模拟器**。需要真实签名设备离线/线上明确同意、取消/错误及正常服务回复验收。
- 生产只读源码发现 `/health` 固定返回ok，不探查secret、DeepSeek/V4.1账号/实际输出，不能作为聊天可用证明；`/chat` 实际仅来源IP限频10/60秒且无应用请求认证或全局每日/每人费用门槛。公网发布前仍需实际开发者/服务端认证、整体花费与滥用配额、真正生产凭据/响应及各方保留、正式地区合规；不靠客户端内嵌secret，不称服务已经可用/零保留，不改Worker任何文件、不部署、不调用health/chat。结果亦写入 Worker-Privacy-Audit，main不动。

## 12 月 26 日 02:12 · #801真实设备编译、151新增宿主及两端实际构建号验包并交付

- source `b2f7478a12e86a2c826f877114cdcab25df31879`，[#801 run51825906331](https://github.com/sleepy177/FocusClock/actions/runs/51825906331) 两job实际terminal success；49份Git源/资源/workflow与当地全静态一致，原真实Mac恢复/隐私/通知宿主47秒、独立host3秒，保留206几何/节律回归且 `Host native control layout and adjustable wheels: 151 compact/AX photo, chart, menu and safe hour-minute adjustment cases; no graphics runtime invoked.` 实际新增含相同真实源归属gate；Swift parse/XcodeGen及原用户全部固定视觉静态通过。Xcode26.6/iPhoneOS26.5 SDK ARM64 Release实际 **BUILD SUCCEEDED**，日志无warning。

- [实际 artifact17865265201](https://github.com/sleepy177/FocusClock/actions/runs/51825906331/artifacts/17865265201)，外ZIP135822936 bytes SHA `bd39a7beb96068d64f131edfa1033c5fa4d8c7b0e4eeff290cef9060f20692c6`，唯一IPA两级实CRC通过；IPA136100471 bytes（136.10MB）SHA `74c9c787f1b85334fa4535e1ef7e1f024424131ceec50db484355ad69d287b49` 与真实CI一致。实包ARM64 App+Widget各自无代码签名/profile；双准确PrivacyInfo/Metal93004 bytes/双FP32 BGE权重与manifest/MIT两许可，5 App健康用途与App/Widget系统元数据15表135项逐值匹配，Widget未包含健康用途或通知实现。

- 两端实际Info.plist **1.0 / build801**，真实App二进制含设置版本标识 `settings.build.version`，并有CI实日志确认，不再每包同build1；当前开发包非正式签名/上传。已保存Library、主Dot已向用户交付准确owner下载/GitHub备选（手机附件限额非原生附件），勿重复发旧包。

- 本轮实修原生时长轮选择归属、紧凑菜单/AX步进、颜色可辨和实际44pt区域、Mori同预览、图库88pt双区/可辨别索引、12柱窄滚/日期详情布局；既有Mori 44径向刻线、珠光入退、竖条、健康卡吸入、软光、主题圈、四Dock直切、任务/日期系统共享展开/真实玻璃回拉不重做。实际合成数值/编译/包验证不是用户真机体验；iPhone/iPad窄屏、动态字号、VoiceOver调滚轮、实际触控/性能、图库两次确认及用户手感仍待物理设备。未启动模拟器、录像、Worker部署、main；正式分发、ASC合规/真实线上服务及隐私政策仍独立门槛。

## 12 月 26 日 02:00 · 实际计时轮归属、窄尺寸余项与可追溯开发构建号（待设备CI）

- #800已交付且原普通尺寸视觉保持。继续审出实际缺陷：计时模式固定248pt会越过168pt视口的128pt内容；时长轮初始、程序化scrollTo和用户真实拖动未区分，布局/字号改变时旧offset可能重算错误小时/分钟；全轮缺真正VoiceOver adjustable。现只实际用户拖动/ScrollPhase.interacting许可几何写回，初始、外在选择和clamp、点选目标、AX离散及字号行高重排以 `FocusWheelInteractionGate` 锁定真正选择，过期对齐不得覆盖更新动作；保留真实拖动实时反馈、原正常颜色曲线及轮样、Reduce Motion无额外弹簧。紧凑/AX用实际轮布局堆叠和原生模式菜单，任务编辑三种实际选择器依真正sheet宽度适配、不舍弃任何值；不更改已持久核心计时/任务记录语义。Apple当前 https://developer.apple.com/documentation/swiftui/view/scrolldisabled%28_%3A%29?changes=late_6_5 对外层禁滚明确说不传给嵌套滚动，因此不凭旧经验删现有父滚归属，iOS版本真实效果待验。真正AX adjustable依据 https://developer.apple.com/documentation/swiftui/view/accessibilityadjustableaction%28_%3A%29 。

- 设置颜色/语言/声音胶囊在原视觉外扩到可点击≥44pt，补真实选中语义；任务六色使用相应可辨识本地化名称（不全叫选择颜色）。Mori同一原生Metal预览在极窄/AX时与原生ColorPicker和复位重新排版，不复制renderer、动画/材质/颜色不退回；旧普通型预览84不变。

- 背景图库实旧固定4列：168容器内约96pt每格16.5，常规约321pt四格73pt也不能分离选图和44pt删除区域。保持同一图与×/确认视觉，按每格88pt和10pt间隔选择列数（321pt真实3、宽iPad仍4）；更极端一列不足88时才用真正独立纵向选图/删除。照片仍明确真实确认、索引/缓存/保存失败与仅删除成功政策不动，补可辨识照片序号与AX所选。

- 洞察12实际两小时完成时段图在96pt宽每栏约3.4pt，窄/AX时真横滚保证柱和标签空间，保留12原始分箱秒数、普通图及周/月用户要求；日/周/月选择状态的AX提示、详情真实返回44pt与紧凑标题不重叠，系统共享缩放仍 from clicked date/source。

- #798/#800实包App/Widget均版本1.0/build1，无法区分已装测试包。保留市场版本1.0，真实CI run号 `CURRENT_PROJECT_VERSION` 同时进入两个Info.plist，打包检查实际两端相等和正确run号；设置仅展示实际Bundle读取的版本，便于用户复现真实包。当前一段整数≤9999，未来超限先核[Apple构建号](https://developer.apple.com/documentation/BundleResources/Information-Property-List/CFBundleVersion)与更新映射；[GitHub run number](https://docs.github.com/en/actions/reference/workflows-and-actions/contexts)每新run递增。正式签名/市场版本/ASC不擅自发送。

- 实际源隔离完整非模拟器静态全过（五语言13键、全部旧视觉/隐私/计时、168轨67,536双向采样等），两YAML均解析；现合并一次正常Release，保持有界原/独立Mac宿主并新增真实几何、AX步值及程序化归属合成。不声称已绘制/真机；需从真实设备检查下述新变化和原固定清单。无模拟器、录屏、Worker部署、main。

真实设备合成验收：窄分屏仍能选正/倒计时，调整真实小时/分钟首次目标、快速拖动及点击、系统增大字体、VoiceOver上下滑一步不能偷偷改已选任务时长；Mori预览/复位/颜色Picker、图库三个/四个可用实际目标和删除确认来回、语言/结束声音/主题选中及六色可读；12分箱可读可横滚，日详情返回不重叠，常规视觉和原生动效不退化。用设置真实版本对应IPA，测试件不清空用户资料。

## 12 月 26 日 01:45 · #800真实设备目标、206新增宿主与5语言包验收通过

- source `8c1074a232ad1b9796e787e7dc20ffa1814c1670`，[#800 run 51822529226](https://github.com/sleepy177/FocusClock/actions/runs/51822529226) 实际两job terminal success；48份Git源码/本地预检和5语言资源blob完全一致。实际完整原恢复/隐私/照片/通知状态 Mac宿主43秒通过，新增独立宿主3秒日志 `Host compact geometry and render cadence: 206 actual Foundation bounds and policy cases; real 44pt rail, independent delete, one-editor compact threshold, 7-day calendar and static Reduce Motion; no graphics runtime invoked.` 全旧视觉静态合约/168 rail及67,536采样、Swift parse/XcodeGen success；Xcode26.6、iPhoneOS26.5 SDK实际 ARM64 Release **BUILD SUCCEEDED**（6分钟，无日志warning）。此前 #799 后续真实 GitHub终态 cancelled，无产物/实际日志404，不称编译通过、不重发。

- [实下载 artifact 17863039412](https://github.com/sleepy177/FocusClock/actions/runs/51822529226/artifacts/17863039412)，外ZIP 135770453 bytes SHA `e14da5614ac2c4e19b489bced14bc5722a45bc1e3899dc61c64e895c492923ce`，唯一IPA两层CRC正确，IPA 136046658 bytes（136.05 MB）SHA `b77b5f93b1608cd8afc26c533620bc12b3d42827e0a50adb8ed3b84eedd33123` 与CI一致；包内实际 ARM64 App/Widget无签名或profile，双准确PrivacyInfo、Metal 93004 bytes、双已编译BGE FP32权重与manifest原锁定源和双MIT许可证核验，提醒namespace和偏好仅App binary实际包含。已保存实际Library，主Dot已向用户统一交付owner下载与GitHub备用（136.05 MB，手机附件限额，非原生附件）；不要重复发#800或旧#799。

- 放行关键的实际系统本地化验收：实包5份App `NSHealthShareUsageDescription`（不含任何widget健康用途、App/Widget均无健康写权限说明），及App/Widget各5份 `Localizable.strings` (13系统Meta键)；实际15个表、135项值完全匹配五国语言源。实际XcodeGen变体组/打包验证通过，权限读四类、可拒绝、本地/不上传读取结果以及共享AppGroup/动态岛可用性文案真实。审查程序再次直接解析包内实际字典，并非仅源码文件存在。五种系统环境的真实HealthKit提示/Widget gallery/快捷指令行为仍待签名物理真机。

- 普通宽度已认可视觉、主题圈、Mori同一39,666点身份/44径向刻线/完整双眼、原生竖条/光、健康吸入、七日周横条、月七列、任务同源展开及真实融球删除保留。真实Foundation几何和静态不等于实际iPhone/iPad屏幕/帧率/交互；须以后真机切换极窄分屏、最大字号、深浅、Reduce Motion、键盘IME和实际渲染资源验收，不主动截图/录像/模拟器。提审实际签名、隐私/生产服务、地区/ASC资料独立门槛；无Worker部署/main。

## 12 月 26 日 01:32 · #799远端45分钟限额已超、无产物；有界宿主纠正和系统五语言资源

- `dd493396f5ef6526b14ba0d0d5f03a39764502c4` [#799 51816152741](https://github.com/sleepy177/FocusClock/actions/runs/51816152741)：37份Git源码对应本地全静态，真实模型准备及Mac静态均success；Foundation host 00:43:02北京开始后长期停在相同步骤，01:32:17查询仍in_progress，已超过build配置45分钟硬限约6分钟，实际产物0，日志接口实际404 BlobNotFound。GitHub尚未呈现终态；无已通过的宿主或iPhoneOS编译可宣称、无新IPA交付。现授权一次有界替代运行，正常连接无取消接口；旧run如晚恢复只核实不发旧包。

- 保留原#798宿主完整源及覆盖、原来实际38秒的编译路径；把新206个实际Foundation窄布局/独立44pt rail/7列月历/静态渲染策略测试分拆为 `Scripts/FocusCompactGeometryCheck.swift` 独立小可执行，旧/新两宿主step分别4/3分钟超时，显式CGFloat等价数学，避免一个超长表达式/函数吞掉整个45分钟job。不减真实断言或依赖模拟器。其余#799产品视觉逻辑不重做。

- 实#798两包无 `.lproj`，已存在5种App内语言但Apple健康系统用途、Widget添加选择器与系统快捷指令为中文fallback。实际补 `PermissionLocalizations/{zh-Hans,en,ko,ja,ru}.lproj/InfoPlist.strings`（仅App），以及两端 `SharedSystemLocalizations` 的实际系统13键，同一共享启停/今日统计真实说明，不将AppGroup或灵动岛签名可用性写成保证。读健康仍仅睡眠、静息心率、HRV、活动能量、本机趋势和休息建议，不写不发送读取结果给AI；拒绝及原健康行为不变。Apple官方 https://developer.apple.com/library/archive/qa/qa1937/ 及 https://developer.apple.com/documentation/bundleresources/information-property-list/nshealthshareusagedescription 。

- 旧IPA实证许可及真实导入符号审查写入 AppStore-Readiness：BGE精确版本MIT及商业许可、实际模型manifest/版权文件；DistortionWavesKit精确树七文件6份原样1份三处bundle→default、包许可证一致；仅直接UserDefaults类已知理由及本地动画公开时钟。实际ASC产线隐私、签名/在线及地区合规证据仍单独门槛。不得因此推断线上模型合规。

- 隔离源静态实际通过（新增5语言系统资源键集合与全旧#787固定视觉/168轨/67,536采样等）；下一真正iPhoneOS Release 将验实际App5份健康用途与App/Widget各5份系统本地化表逐值相等，Widget不得包含健康用途文件。真实宿主和设备编译/签名/系统弹窗/辅助功能/帧率尚未完成。无模拟器、录屏、部署或main变更。

真机: 分别用实际系统中英日韩俄检查HealthKit目的字符串，拒绝后普通功能可用；设备/免费签名缺AppGroup时系统Widget展示条件准确且App内部提示降级，正式签名支持时同一计时同步；系统快捷指令标题/说明真实本地化不露内部参数。应用内自选语言和系统许可语言并非强制同一。

## 12 月 26 日 00:43 · 窄尺寸/大字号与 Mori Metal 实际源码修复（设备编译待证）

- 实源确认：计时圈曾强制 ≥200pt，即使物理容器小于200，圆外透明对齐框仍捕捉手势；现在候选直径受实际宽高约束、命中形状位于真实圆内，正时/倒计时行为、主题圈、数字正常动态不改，VoiceOver提供真实闲置调节动作。计时双胶囊空间不足时优先保留文字或可访问图标，不改变常规尺寸造型。
- Mori旧键盘态最少182pt（44pt 编辑+两个44pt独立动作+两个10pt间距+30pt左右内缩）；168pt视口真实共网格仅128pt。按实际键盘/宽度切换 AnyLayout，同一 UIKit UITextView/草稿/IME 与送信/收键盘实体控制移到紧凑两行，常规仍一行；四张原生健康卡只于不足240pt或AX字号变单列、完整标题/详情及随字号数值，继续非lazy真实测量、相同吸入目标和顺序、既有隐私遮盖。
- 任务窄/AX字号只在原行内纵向重排标题/优先级/详情/时长；六色选择真实44pt可按空间换行；对物理不足162pt的三动作轨仅将编辑/完成收进可点击原生“更多”菜单，删除仍独立、等高、回拉和确认，普通三按钮融球路径不变。真实 NotificationTravel将保留卡片空间限制为能容纳每个44pt动作，窄区不压成25pt；洞察建议动作按实际可用宽/字号堆叠，月历仍7列但必要时横向滚动保住44pt日期格（AX字号60pt），周仍7横条，日期按钮/新建任务同源共享展开返回。选色、高优先级与手工状态用既有深浅对比函数。
- Metal旧每个保留页面/预览/入退场重建同一39,666点不可变缓冲及管线。统一实际设备和按格式共享的只读管线/粒子批，隐藏实例不首建 GPU资源；每个真实 renderer仍独立uniforms、command queue、drawable与帧完成代次。每实例2帧非阻塞 permit 在取 drawable 前获取，提交完成/所有未提交早退都释放；不能据此承诺GPU或系统绝不阻塞。普通既有60/30 cadence、44径向刻线、双眼完整团与同一飞掠/健康吸入、真实采样颜色/光泽不改。Reduce Motion 现在在 Metal 时钟冻结，直接真实聊天姿态终点、眼睛不冻结为半闭、无瞬态动作弹簧；按照 Apple [MTKView event-driven](https://developer.apple.com/documentation/metalkit/mtkview/enablesetneedsdisplay) 实现真正按状态/尺寸更新绘制，依据 [Metal CPU/GPU work synchronization](https://developer.apple.com/documentation/metal/synchronizing-cpu-and-gpu-work) 约束待完成帧，无主动模拟器。普通模式帧率未实测、设备掉帧/温度/内存仍待物理签名测试。
- 已在当地实际源运行全静态通过（168 rail layouts / 67,536反向采样；既有144停靠/2,002光场/2,340拖动/1,616真实几何参考/1,212飞掠/5,324刻线/4,913色素参考及51 Swift/Metal Uniform均保持）。新增实际Mac Foundation宽度、点击轨、日历与render cadence合成断言等待CI，随后正常iPhoneOS Release一次；未签真机UI/帧率、配色、辅助功能实际表现仍待验，禁止以纯数值测试冒充渲染；不主动demo、不发旧包、不动Worker/main。

真机优先勾验：iPhone常规宽度保留既有外观与直接Dock；iPad最窄多任务和最大文字下计时圈不越框、点击圆外不打开；Mori编辑时原生标记文字与光标不重建、发送/收键盘44pt可用、健康卡全部可滚动；任务极窄仍真实左滑后删除独立、更多菜单完成/编辑，二次确认和来回玻璃无裁切；周仍横条、月横向日历每格可点且展开返回源；系统Reduce Motion下完整珠光球与思考同一44线两眼可读，不自循环，改变颜色/状态和退出都保留；个别Metal资源缓存/帧门限代码并不等于真机FPS结果。

## 12 月 26 日 00:24 · #798 实际设备编译与可选后台到点提醒Host通过

- [#798](https://github.com/sleepy177/FocusClock/actions/runs/51812999540) source `78d847f` 两job success，37份Git源对应本地；Mac Host真实合成覆盖同ID专注/休息、正计时/权限拒绝、真实暂停/继续/结束、过期/损坏读取、同namespace替换去重、无关请求保留、晚返前台音效保护，未调用系统通知API。旧静态、隐私、照片、安全设置、Mori视觉全部保持。真实App/Widget设备Release，IPA 135969084 bytes SHA `55def154053b723be8cc1e1a06bcab15c04de6dc5bfd1fd1f0722ee41d7ffb71`，双CRC、双ARM64/PrivacyInfo/Metal/BGE双模型/双LICENSE，以及提醒实际App binary标识有/extension 无通过；主Dot已统一交付用户一次，不重复。
- 用户默认未启用提醒。后续仅测试设备本人启用/明确允许后用合成倒计时验锁屏后台自然到点、暂停/恢复/结束、系统免打扰及Widget真实操作，核是否出现重复/前台声音异常；未授权/关闭及正计时不得发。实际签名和系统呈现不是构建可证明。未触发用户实际通知、模拟器或自动demo。本IPA未签名/暂不能直接上传审核。

## 12 月 26 日 00:15 · 可选系统结束提醒真实源码验收边界

- 默认关闭，用户实际选择、用途说明、系统许可后启用；其他功能和原前台声音/触感/主题圈不变。后台声音仅在已有结束提示音开关与实际系统许可允许时使用系统默认音；安静/免打扰/拒绝/延迟皆按系统，不保证唤醒或必达。
- 正计时无请求，运行中真实倒计时 focus/break 同一逻辑 ID / 确切绝对 deadline 单次请求；新deadline替换同ID，异步核实际pending去重复，真实暂停/终止/复位/禁用取消。未知共享读不造计时也不擅自删仍未知的有效旧请求，明确关闭/权限拒绝取消本功能；未投递可取消但不清已投递/他方提醒。内容泛化，不包含任务、聊天或健康。实际 AppIntent在App进程沿同一协调器，不声称缺AppGroup时可显示实时共享数据。
- 本地静态全部成功，真实合成时钟/通知策略 Host与iPhoneOS Release待CI；不实际调用系统通知、请求用户权限、模拟器或自动录像。设备真机后续只在用户主动启用的测试会话核真实锁屏/后台、同ID暂停/恢复/结束、跨App/Widget、拒绝与禁用和前台重复提醒；测试用合成数据、无个人任务名。

## 12 月 26 日 00:06 · #797 实际开发包完成（#796 前端超时已纠正）

- [#797](https://github.com/sleepy177/FocusClock/actions/runs/51810693085) source `37b1931` 两job实际success、34份源blob，Mac Host实际验证 widget availability、照片真实删除和拒删/保留/retry、在线权限矩阵与旧全套。真实Xcode26.6/iPhoneOS26.5 SDK Release；实IPA 135898905 bytes SHA `13d785c8b13a542b4475fb84cc31543df8dddfcca5ddd0befa76cab2e7fb9cc2`，双CRC/ARM64/Metal/双模型/双PrivacyInfo和双LICENSE均通过；主Dot已通过实际GitHub链接交付用户一次，不重复。
- 设备真实Widget读取失效/缺组降级、锁屏 privacySensitive、明确同意/Late取消、照片暂不可读重试及完整交互仍属物理真机验收，不伪称实际系统显示或签名。无模拟器/demo；全部视觉保持。

## 12 月 25 日 23:58 · #796 真实Mac Host成功，设备前端类型推导超时

- #796 run 51809586013 的34份实际源、全部静态及新在线权限/Widget真假数据/照片实际删除测试均success，设备compile失败于ContentView.swift:5365:16 的超长根modifier链；无IPA。按真实日志仅分拆同一顺序的原生opaque视图、事件回调和既有新增设置区域，不改视觉/实际流程。完整静态再过；设备重编待真实结果。无模拟器。
- 暂不能将前台完成音宣传为后台系统到点提醒；后续可选本机通知独立实现，本纠正不混功能。

## 12 月 25 日 23:47 · 真实隐私设置、Mori同意、Widget降级和本机照片修复

- 切到本机/换服务/撤回时在线任务取消且旧请求ID失效；实际 root 在提交、开始网络调用、收到回复写入前都验证当前模式+规范接收方+明确同意。初始选择联网不等于同意，不自动发，设备端无网络 fallback。设置始终可展开实际“隐私与数据”并保持撤回/清除操作，HealthKit用途和撤权指引可查，公开政策链接仍待真实发布，不能伪造。真实网络不调用、不读用户数据。
- 两个 Widget 的实际 timeline 传递从真实共享观察得到的可用状态。首次合法空记录仍启动；缺AppGroup标明App/可能的灵动岛和本App进程控制；损坏/不可读无假Ready/按钮，App中重试。个人任务标题/实际时间及进度原生 privacySensitive 在系统隐私条件下可遮盖；正常显示与原玻璃不变。系统设置与签名真实能力必须物理验收。
- 背景图库实际文件删除/确实不存在才移除UI；异常/暂不可读索引保留（重试后恢复），未知路径、目录、symlink拒删。只在当前系统picker选择有效、没取消且有容量才创建；不自动擦原先照片；失败有反馈，不把真实存储失败标为成功。保留正常照片网格/动效和用户数据。无模拟器截图/录制。 
- 真机步骤、review notes、隐私/商品页资料候选见 [AppStore-Submission-Draft.md](AppStore-Submission-Draft.md)，正式公开链接、生产日志/保留及签名不是单次构建通过的证据。保留所有此前固定视觉。本地静态通过，实际Mac Host与iPhoneOS Release待验证。

## 12 月 25 日 23:33 · #795 实际设备目标及新跨页Host回归通过

- [#795](https://github.com/sleepy177/FocusClock/actions/runs/51806091555) source `4118339` 两 job success，真实 Mac Foundation 实测任务独立迁移/故障原字节/重试、已删改名/未关联历史、精确短秒数月图、过夜重叠裁切/部分日/非法指标均 success，其余 #794 保存/计时/视觉/隐私静态及 Host 合同保持。Xcode26.6/iPhoneOS26.5 SDK 实际 Release success，IPA两层CRC、ARM64 App/Widget、Metal/双模型/双标准隐私文件通过。IPA 135859795 bytes SHA `cd62ec4c3b9c6462a5853e00182faa0b0f17a94324064ed36f45a49e8bd559d7`。主Dot已一次统一交付用户，不重复。
- 真机待核：任务写失败复原玻璃操作及编辑器草稿、明确截止展示和滚动选时长、已选/解除与Widget恢复正常计划、历史快照、短秒时段和普通深浅色/字号、HealthKit拒权/部分数据/重新读取（无权也不妨碍基础功能）。维持原有玻璃、主题环、Mori全套、原生共享转场；编译成功不是用户视觉验收。签名/AppGroup/真实功能与提审分开。未用模拟器或自动demo。

## 12 月 25 日 23:20 · 真实跨页任务、健康、历史缺陷的源码验收清单

- 任务新建/编辑失败：原草稿可重试不dismiss；已经显示的任务完成/删除、历史通知二次确认如原子写拒绝则不消失，复原玻璃和点击区域。真实可保存后才改集合，单独任务迁移文件保留损坏原文，与历史无串写。截止只在用户确实设置时展示于原有次级信息位置。
- 任务→专注：已选真实标题在现有状态处，闲置现有位置可解除并恢复普通计划；进行中不改归属，任务删/完成也不改变同ID会话历史。不可读文件不抹除共享计划。计时环、手势、按钮、原spring不新增动画。
- 洞察：任务历史按快照关联，即使任务已删/更名。月图以完成时间分组真实秒数（不编造记录没有的停顿时段）；短时记录不因按分舍入变空；总计原始秒数、VoiceOver真实时段/秒数。日期 chevron 有清楚本地化标签，次级点击热区合理。
- 健康：许可请求非同意/成功读取证明；成功失败隔离旧回调，关闭使其失效，重试/停止44pt。没有新数据不显示旧缓存 readiness；真实当前信号与手动选择可用；过夜睡眠对同类窗合并去重、部分日不污染活动。健康权限拒绝、无权限签名设备的正常化验收仍在真机；源码/静态不会冒充真机。
- 上述不改变固定视觉：通知融球玻璃/等高回弹、主题圈、Mori 44径向刻线和眼睛、入口 Sweep、卡片吸入、贴边/柔光/Re Motion、日周月/新任务曲线、主 Dock 无扫掠直接切换。已通过本地源码预检，待实机目标编译。无模拟器、自动 demo、录制。

## 12 月 25 日 23:03 · #794真实计时所有权与开始暂停继续Host完成

- [#794](https://github.com/sleepy177/FocusClock/actions/runs/51802030152) source `92c074f` 两job实际成功，真实Mac新增4组正常start/pause/resume、missing/fail/corrupt/impossible、旧start/phase、同raw终止及legacy owner实际回归均成功；全部上轮终止、原子历史、视觉及隐私Host/静态保持通过。Xcode26.6真实iPhoneOS Release；唯一IPA 135789813 bytes SHA 5decee80a9bca30737d4f0eef11851491a26f22fe74cafd7c6eb7ccc8cf92be1，实际双CRC/ARM64/运行资源与双标准manifest均验。主Dot已一次交付用户。
- 没有任何已确认Mori/44刻线双眼/Sweep、健康卡吸入、光场/竖条、R角、通知、原生任务日周月曲线和四Tab直接切换的视觉源改动。实际存储先于正常原spring表现及Activity提供一致性；损坏/无法读绝不伪成功，原数据保留。签名真机、跨AppGroup/断电/实际光学帧率仍待检查。无新demo或模拟器。大陆正式合规门槛由提审文档另列。

## 12 月 25 日 22:49 · 实际开始暂停继续事务，不改用户视觉

- 真实保存观察先于App UI/原弹簧/反馈/Mori/Activity，避免先改状态后失败；Widget同样确认写入、精确同ID/phase，前台无需命令hint也核实际owner/绝对日期。普通同步不覆盖另一活跃计时、未确认idle保留终止事件；损坏/缺失储存不可清理真实Live Activity。新增真正故障宿主回归待实际正常Mac/device CI，原有32份源码与实际Python preflight全过。无视觉、Mori眼睛/44刻线、Sweeping、吸入、停靠或其它已认可动效修改，禁模拟器/demo。真机签名/共享/断电仍待验证。

## 12 月 25 日 22:36 · #793 完整终止边界真实验证

- [#793](https://github.com/sleepy177/FocusClock/actions/runs/51799493334) source `28e4ab2` 两job成功，真实Mac新增8无历史终止+8写入结果/legacy独立ID/旧first-end/损坏key/新owner保护均过，原有全部视觉及原子历史/健康/隐私Host/静态仍过。Xcode26.6实际iPhoneOS Release；唯一IPA 135765426字节 SHA 4ba3a062101a5f5983dcb71eba40ebe74fa1e51b511a046b4dbee8a3644e8f47，双CRC/ARM64/标准双manifest/Metal双模型实核，主Dot已一次性交付。
- 仅结束计时/本机历史可靠性，用户认可的Mori、通知、四Dock、原生展开/返回、玻璃及真实宽光未改。真实签名/权限/重启/断电/光学性能未核，不能将CI当实机视觉验收。禁止模拟器及主动demo。

## 12 月 25 日 22:26 · 真实终止ID和legacy独立事件（源实现）

- 本轮仅补真实计时可靠性：different-ID exact legacy先持久化再drain其他journal，消费相同命令令牌、旧第一结束和损坏原key保留；所有短/0s/休息终止都先journal，无历史/今日增量/重复学习，真实较新active/idle身份优先。原子history与隐私保持，无用户实际数据访问。
- 静态32份源实际合同及剧本通过，新增实际Mac宿主8个无历史终止组合/8写入结果/不同ID ack/旧47s first-end vs80s duplicate/损坏key、新旧owner等；待设备CI实际结果。不改Mori整球/44刻线双眼、真实健康、浮栏、R角、Dock/任务原生动效，无模拟器/demo；真实签名与视觉/跨进程断电待验。

## 12 月 25 日 22:20 · #792 正常设备编译与历史事务真实结果

- [#792](https://github.com/sleepy177/FocusClock/actions/runs/51797285801) source `3965973` 两job真实成功，新Mac Host35秒第一结束拒绝70秒重复/四写入结果/实际原子历史损坏、迁移、删除、invalid UTF8及阻塞写均过；所有既有视觉、Mori44刻线双眼、材质、交互、通知源合同保留。仅正常iPhoneOS Release、内外CRC及ARM64/Metal双模型/两隐私manifest实核。唯一IPA 135763872字节 SHA 744c23fb2ecee44df3fc9c54b0d520bbe56ca441779040f26fd8b2c8978252c7。真机签名/性能/用户视觉/断电仍待。主Dot已向用户交付真实验证与GitHub下载，不重复发。
- 源审查保留下一项：不同ID旧pending与legacy结束hint并存须先保护exact event，所有短轮/休息结束也须journal，不能因无需历史而重现旧计时。无0记录、无时长/学习重复。按后续实际回归，保留全部用户已确认视觉，不启动模拟器或演示。

## 12 月 25 日 22:10 · 可靠性变更，不变用户已认可视觉

- 只真实记录事务、Widget journal和Legacy恢复，增加真实读写失败时的必要本地化Retry提示。Mori、44刻线双眼、完整弧光、健康卡光学吸入、停靠宽柔色场、同心R角和四页交互源码未改；原有完整33份源级视觉/隐私/逻辑Python合同真实通过。Mac宿主实际文件/第一结束ID/失败分支新增回归，未编译待实际正常device CI。真实签名AppGroup、断电/重启、UI输入/吸入/视觉和性能仍待真实设备。无新演示；#787单次授权已结束，临时文件已清。
- 结束同一ID先已接受的真实事件不可被重复结束覆盖。仅本机原子历史或已接受独立journal让应用结束，双失败暂停原事件、保存异常提示和重试；未来计划还原不改历史。不可读权威记录保持原样，旧UTF8损坏先备份，Widget/AI不收额外readiness数据。真实Host结果待验。不要以源码当用户设备的最终验收。

## 12 月 25 日 21:49 · #791 真实正常设备编译，四组源码修复

- [#791](https://github.com/sleepy177/FocusClock/actions/runs/51793893881) source `035dea1d` 两job真实成功；Xcode26.6 iPhoneOS Release，静态51Float/原有全部固定合同、Mac宿主新增12任务计划重启、损坏/重复task/history，6336实际卡片运动点（412旧52pt越界，全部新界内）；全部上一轮持握、软光、直切、整球飞行、44短径线、通知/健康/隐私数值合同过。仅正常device build，无新模拟器。
- 实际输入正向：当前单一UIKit编辑器提交最终文本，拒绝未确认IME和旧renderer回调；实际收键盘后方允许停靠/发送，停止回复按钮在可见浮栏，真实失败/取消立即恢复编辑和滚动。健康吸入先不插入聊天布局/不跳至顶部，四真实卡按当前frame和方向持续算轴向shader输出/采样边界，原潮汐/色散不变；首次GPU失败允许有效generation/端点再次回调，避免卡死，不假装已呈现。
- 保留全部用户最新视觉：四主Dock直接跳页面，任务新建与日周月原生真实源曲线/回源；默认/独立选色珠光球整球穹光飞掠和真实44短径线眼睛思考；初入仅健康卡与真实输入栏、同心底部R角、单玻璃ID竖条停靠与宽柔流光、通知真实可逆玻璃，未更改用户选择外观。不宣称光学、真实性能、命中和实际送回/吸入在真实设备验收；签名AppGroup、权限、网络/远端策略待核。
- 唯一真实IPA 135719729B SHA256 f38bdc502374c068958057157d0f81d8de990eb6155f1a56e1791ef01a7dcf50，双CRC、ARM64 App/Widget、Metal双模型、标准双manifest通过；主Dot已一次性交付（消息 Sentinel_e82485c7cf748191b06c1524fae27d58）。
- 用户20:53:24要求的唯一#787实录实际未产生视频，第一次仅临时日志API编译失败；一次纠正的 [run51792539738](https://github.com/sleepy177/FocusClock/actions/runs/51792539738) Mac runner排队15分01秒后cancelled（runner_id=0，steps=[]），未实际录制，无MP4。主Dot已解释，临时workflow/driver已删除。此后全禁模拟器、截图、录屏及主动demo，绝不凭旧演示或编译声称新画面已经通过。

## 12 月 25 日 21:19 · #787正常实际验包已一次交付

- [#787](https://github.com/sleepy177/FocusClock/actions/runs/51790099329) source dd90a38da93e44c312cbeddb923597c3fe587a17，真实Xcode26.6 iPhoneOS Release及Mac Foundation/源合同均过；32源/配置准确，真Host 2340持握/2002暖光/9直切保持身份/1212整球飞行/44唯一代表/5324径向线参考，全部计时、缓存、隐私、色材、通知、吸入合同保持。唯一IPA135690685字节 SHA256 f34c7f84cb26fe23c0a1ef4022bd7f5b89da24604a9a5803384e35ab21dd1d91；实核双CRC、ARM64未签名、隐私清单双份、Metal双模型，用户已一次收到。本源代表实际最新视觉修改，非真机视觉验收。#785/#786为真实Mac宿主CGSize/CGPoint bridge编译失败，最终显式CoreGraphics和真实标量比较，不弱化回归。
- 用户20:53:24明确的单次#787真实演示已固定启动 [run51791121821](https://github.com/sleepy177/FocusClock/actions/runs/51791121821)，未共享新源或关闭常规模拟器禁令；等待真实实际画面。不得因用户发送/思考未录成而假造状态或反复演示。

## 12 月 25 日 20:55 · 用户最新明确视觉选择、实际参考与固定验收

- 四主Dock直接选页，禁止旧页面波浪/扫光/羽化/淡入（20:49用户明确），原#781的169.815s白色几何波前确见。新建任务原生展开/返回曲线被用户20:49:53特意认可，继续用于任务与点击真实日/周/月控制的二级详情；Mori独立弧光及其它已认可动效不受主Tab直切约束。保持稳定主题underlay，访问过的真实页面身份及scroll state、exclusive hit/AX/active renderer。
- 20:33/20:33:34底部设备R角自然同心等距、全局视觉对齐：主header/各真实body共享网格20/22/28，520/560/640，Mori健康/顶部控制/底输入同网格；原生UITabBar保持系统。iOS26实际原生 ConcentricRectangle .concentric(minimum:.fixed(24)) 同源背景/焦点/发光，边缘仍真实竖胶囊，fallback适配；不宣称实际已核全部机型物理R、baseline/光学中心及用户端大字号，真机验收。
- 20:35贴边卡顿原#781帧：83–84.5 125帧，P95 28.3ms max45；91–92 110帧，P95 18.3ms max43.3；前序帧有121.7/480ms间隔。真帧83.66横栏出边截、83.95/84.11和91.39/91.51有重复材质/鬼影，不能简单怪录屏。实际保留native同一个UITextView；真实持握姿态均匀尺度/限位，离开冻结最终姿态；iOS26一个GlassEffectContainer、唯一ID和native match，fallback才用matchedGeometry，非两系统叠加；测量与scroll margin待handoff、前景不提前出现，光在拖动及handoff停帧，边缘回位可打断，不掩草稿和触摸。需真机确认性能。
- 用户20:35:54拒绝跑马灯：真实 [junqhao 参考](https://xhslink.com/o/7BqvxAC7PpX) 0:08 KeyframeAnimator，1:21–1:25真实三相关 AngularGradient；1:58浅底宽左上玫粉橙弥散、2:01暗底宽上沿柔紫橙，非亮段巡回。新只真实shape上宽 glow/border/diffusion 三字段同慢相位、宽色场呼吸、不trim、不追逐、不白亮尖端；light mask只限光层，保持玻璃和实际触区，Reduce Motion静止。
- 20:52:49用户改Mori入口不再粒子主导。实际完整35秒 [Sweep原帖](https://xhslink.com/o/8HfbuHvOkuN)，官方 [Sweep](https://liquidglass.onemorethink.dev/docs/sweep) / [changelog](https://liquidglass.onemorethink.dev/changelog?c=sweep)；3.0.0宽穹形色光、3.0.4替换为[Distortion Waves](https://libraries.dev/waves) MIT原生Vendor已在工程。真实当前目标底/健康卡局部弯曲/折射/有限模糊色散，窄亮白线/额外散点禁用；完整可选色珠光球同一真实粒子集合（保持紧密，不散掉）有两只表情眼沿真实测量起止点前景弧掠，轻透视放大/倾斜回位，方向连续可逆，一球。不接入web或使用图像。
- 20:55:22–20:55:49真实用户造型 [Thinking Orbs](https://libraries.dev/orbs)，旧60珠点被明确取代：44均匀径向短圆角刻线围成透明空心环、真正两眼在中心保留眨眼/注视，思考真实请求状态才变，回复/失败/取消回复球。固定真实身体代表每槽1个、follow同场而淡出；低饱和缓慢宽域呼吸，不追逐不跑马灯、不加Thinking…/第二球；主题与选色真实可读，Reduce Motion静止。原图不复制进项目，依据原图和官方UI目录独立实现，未引入新许可证代码。
- 本轮实际source-only与正常device/host CI；20:53:24用户明确只授权**改完后一次实际demo**，先验真正完成的源码，真实输入离线安全消息、不预造思考/回复、取原VFR，清理临时workflow后恢复所有日常模拟器禁令。旧演示缺项不能宣称本版真机已通过。

## 12 月 25 日 20:33 · 设备底部R角同心等距与全局视觉对齐（用户最新明确）

- 用户20:33：“对齐一下r角，就是那个设备底部那个四边等距”；20:33:34：“有些地方视觉对齐”。底部浮动Dock、Mori底部输入栏及适合的浮层，外轮廓对所属设备/容器的圆角采取同心等距自然内缩，而非一律固定R。检查home indicator安全区、横竖/窄宽/大字号/iPad，公开原生 containerConcentric/concentric形状或可靠的有限 fallback；不要私有物理圆角API或声称已测所有机型物理R。仍在原材料、触区和可逆动效中完成。
- 对四个主页面及相关二级页做一致视觉网格审查：主内容横边、标题/同行文字baseline、图标光学中心和实际命中、卡片/胶囊边缘高度以及底部Dock/composer的共同布局间距；不盲目统一值或把触区变小，不破坏已认可任务/通知/Mori/日周月/Dock，保留主题、Reduce Motion与动态字号。同一轮仅修改有源码证据的错位，用户真实设备验收光学对齐。
- #784已实际通过32停靠恢复组合和本地历史迁移/失败保留/明确清除/按接收方wire宿主Foundation、31源/配置、所有既有固定数值合规和真实iPhoneOS Release，唯一IPA135720505字节已验证并由主Dot一次性交付用户。此次圆角/视觉对齐是之后要实际审查的反馈，不误称本包已做。没有新模拟器。20:34用户提醒切换界面“扫一道白”，并纠正初步猜测，须独立检查现存Dock wave、亮边/光晕、overlay、blend/主题及已录真实帧；与之前#775整页白闪分开，不凭猜测删光/简化已认可动效。若未确认具体层，诚实记录待真机，不新录。
- 此前演示键盘/发送均真实未完成；本次#781手机VFR实录/原版已交付用户，真实位置、柔和预设、实际竖条和光边可见，原6161帧全部保留（12同刻仅0.167ms调整），不存在插补帧。正式签名设备仍需实际验收真实键盘发送/吸入。

## 12 月 25 日 · 回位边界与本机聊天/授权固定验收

- 用户此前认可的正常12×48竖停靠/44×60真实热区、纵向流光、滑动回位、原生单编辑器保持；已停靠或未完成拖动时有效布局变窄/高不足自动返回同一个底部栏/取消无效停靠，保留草稿、选区、现有焦点，不额外弹键盘/震动，不破坏真实安全区，减少动态维持原约束；纯Foundation状态32组策略待实际Mac CI，签名真机极端分屏/动态字号仍待核。
- 检查本机历史：旧数据完整迁移、稳定消息 ID、原子持久化、未授权和网络变化不会清除；不可读/写失败明确可重试，不自动创建空副本或丢草稿。设置独立破坏性确认只清本机历史/草稿/拒绝迟到结果，必须真实持久化成功后才更新 UI，不影响任务、计时、健康、Mori外观、在线授权，绝不称以前备份或云端已经删除。
- 在线AI需要当前真实规范 HTTPS 接收地址的明确新同意，旧 v1 不视为许可，切自定义服务器不能自动分享其他服务/旧无标签/本机历史；只发用户主动同意的当前文本和相同真实接收方上下文。拒绝继续本机，撤回阻止新发送/本机在途结果；自定义后端和实际数据保留明确未知。不自动附加健康、计时/任务。保留所有原有视觉，生产 Worker 不改/部署：[实际隐私核查](Worker-Privacy-Audit.md)。
- #781主动演示实际键盘/发送未完成，不能以正常源码改动算作真机已验；后续检查实测设备命中、真实收键盘/提交、健康卡吸入与回复。当前无证据支持削掉已认可动效或重录。

## 12 月 25 日 20:18 · 本次主动演示实际结果（非通常 QA）

- 当前 #781 固定产品源码实际录到色板、桃/默认/薄荷、健康页、竖向停靠与回位、真实原生键盘草稿、退出/任务。录制中未实际成功收键盘、发送、吸入/思考/回复；实际可见长期草稿和日志相符，后续按真实源命中路径和用户真机反馈核实，不把录制脚本触发失败假称已证实生产bug。未经用户重新主动要求不再运行录制，临时workflow/驱动已删除。
- [实际 run/原片](https://github.com/sleepy177/FocusClock/actions/runs/51781170844/artifacts/17848065646)，原1170×2532、170.756667秒、6161帧，VFR平均36.08fps，帧间隔中位16.667ms、P95 66.667ms、有真实较长间隔；选取六段连续缩图哈希无相邻完全相同。用户指出之前录制卡顿，原始帧率和画质保留，本次不插帧、不假称60fps或真机结果。

## 12 月 25 日 19:26 · #781三项目真实编译验包，用户真机待验

- source bac29931b0032eb6e947476d6c85c0d896c1c2de，[Release #781](https://github.com/sleepy177/FocusClock/actions/runs/51776353036) 两job实际成功；已核唯一135669577字节IPA及SHA/双CRC、ARM64、Metal、模型、隐私清单，用户已收到。实际CI运行144边缘参照、5005轮廓seam、4913色域、51Float布局和真实宿主颜色6 invalid/6 roundtrip等，之前全部固定视觉/恢复合同也通过。无模拟器、UI截图或录像；数值不等于真机画面。
- 已合并用户明示的12×48极细竖条/真实44×60点击、局部紫粉暖橙闭合形状轮廓流光+只在实际光层内裁的柔光，独立Mori默认/预置/原生ColorPicker、同一Material活预览和保持暗眼的实际色材质。保留用户认可#776其它动效。与读过的位置交互原片和部分读过的真实流光原帖对照按19:06段落，不复制资产、不称完整视频教程读完。
- 尚待真实签名设备：竖贴边、反向回位、空闲流光及实际命中、色相/光泽全阶段、键盘/发送/吸入。源审查发现已停靠后极端分屏/大字号可能让原有 hasRoom 变 false 无自动回位，下一轮相关源码可安全恢复同一个底部控件而不改变默认视觉；尚无真实设备故障报告。禁止为此主动重新录制演示。

## 12 月 25 日 19:15 · 已实做竖条、连续流光与角色独立颜色三项合并

- 竖外观12×48pt、内芯3×34pt、命中44×60pt，物理外向对齐，右边实际可视觉贴近屏边，左侧保留系统28pt返回余量；目标预览和正式条使用同源visualCenter，真实上下空间限制，缩屏不足时不允许停靠。原底部横握持/编辑器、同一玻璃ID、拖动中/回撤/回位与真实草稿/安全键盘保持。静态144组参考已过，不代替真机手感。
- 原生 Capsule.trim 实际闭合周线扫掠，seam分段不断；只有薄柔 inward halo 被自己的 Capsule 裁边，玻璃/正文/原生输入及事件不掩盖。局部低饱和紫粉暖橙 AngularGradient、较短亮头和慢速真实路径，非满圈彩虹厚边，TimelineView仅实际可见扫掠活动，闲置间隔无逐帧，Reduce Motion静态。5005组seam长度和端点通过实际源级数值检查，未重新制作Demo。
- 仅设置增加真实本地独立Mori外观，默认珠色、6柔和色、原生ColorPicker及恢复默认、同一Metal预览；真实RGB uniform 一致进入源/目标/全屏旅行/思考组/halo和返回。原36864点/每眼1401眼/60代表组不变，用户可见自选色是柔和有阴影与可读暗眼的实际珠光色，非平涂或额外球。默认强度0精确保留旧材质。暗亮运动点参考与眼部对比经实际4913组色域数值检查，仍需用户视觉/真机验收。未改其它已认可动效。

## 12 月 25 日 19:06 · 两条原帖已获真实局部读证，覆盖此前未读状态

- 根 Dot 已通过公开浏览器实际打开并读 [《输入框位置交互》momoKiller](https://xhslink.com/o/lTiAIPOAl)，正文说明阅读场景可拖移输入框以减干扰。9秒视频实际播放/取帧：约0秒底部横栏、3–4秒按住沿内容区域移动、约5秒右侧显示极细深灰竖条（约屏宽1/40、估计40–50pt高，非系统私有精确参数），正文仍完整可滚动，约8秒回原底部。评论指出编辑长按冲突/帧率下降，支持保留独立握持区、输入时不触发停靠、真实≥44pt热区与轻量渲染。此证据验证用户19:00修正方向，拟12×48pt外观、44×60pt真实热区、左右外向对齐兼顾返回安全区、同源竖向预览，底部横栏不改变。不复制任何参考截图/品牌。
- 根 Dot 实际打开 [junqhao《【SwiftUI】手把手实现流光边框》](https://xhslink.com/o/7BqvxAC7PpX)，公开题/描述/封面可读：柔和粉紫到暖橙高光集中在输入框顶部/左角、向内扩散，其他边保持淡灰，不是粗满圈彩虹。实际播放2:12教程开头，见 rounded rectangle/overlay 原生 SwiftUI 代码；后续浏览器播放器超时，**未逐帧完整读教程或复制代码**。之前 LinkDigest额度耗尽/open inaccessible 是早期尝试，现以这份实际部分读证覆盖。结合 [Apple AngularGradient](https://developer.apple.com/documentation/swiftui/angulargradient) / [TimelineView](https://developer.apple.com/documentation/swiftui/timelineview) 自行实现低饱和 violet/rose/amber 局部实际闭合轮廓路径、缓移亮点/薄内向光晕、空闲底部与竖停靠同一逻辑；不干扰玻璃、文字、触摸；减少动态静止，非活动不请求帧。用户已认可原#776整体，其它元素不重做。

## 12 月 25 日 19:03 · Mori 自选珍珠色与真实流光边框

- 19:01:39 用户：“让mori像你一样可以挑颜色，然后像你一样有光泽”。保留已认可原默认柔和珍珠色、深色双眼、同一真实36,864主体/每眼1401点、局部60代表珠点与物理全页往返。加入独立于App主题的本地持久化颜色、原生色板/选择器、真实同源材质预览和恢复默认；选色属于本地外观，不授权其他数据。色相真正进入 Metal 点材质，真实柔和方向光、阴影和细腻珠光，不加贴图/重叠圆盘、彩虹塑料或替换角色；暗/亮背景眼部和运动点保持可辨。默认不为新增选色破坏现有接受画面。
- 19:03 用户明确流光参考：[【SwiftUI】手把手实现流光边框 科技感拉满🌈](https://xhslink.com/o/7BqvxAC7PpX)。主 Dot 实际 LinkDigest 免费额度耗尽，公开网页 open 返回 inaccessible，**原具体教程未读**，不冒充复刻。已核 [Apple AngularGradient](https://developer.apple.com/documentation/swiftui/angulargradient) 与 [TimelineView](https://developer.apple.com/documentation/swiftui/timelineview) 公共原生 API。按用户所述效果在真实玻璃胶囊轮廓实现沿周线移动的连续流光（实际轮廓、光和柔和 halo），空闲底部输入与竖向已停靠条均沿各自形状；不是宽矩形扫过、粗彩虹、不可见覆盖层或简单换色。忙碌、真实输入和无可用控件时停下；减少动态为静态提示。保留实际44pt以上点击、边缘拖动、键盘、焦点/隐私语义及现有其它用户认可效果。与竖条及独立材质颜色合并为下一轮正常设备 Release，不启动模拟器。

## 12 月 25 日 19:00 · 用户实际看 #776 演示后的最新边缘形状纠正

- 用户：“完美，但是那个横条不是这样横你知道吗，是竖着”。只改贴边后可见轮廓：竖向细长胶囊，长边与左右屏幕边缘平行，替代 17:00 记录的水平60×18pt形状；不是圆。真实可点热区仍≥44pt，保留边缘安全区/返回手势余量、按住拖靠边缘、回撤可打断、点击回底部、真实草稿与原生键盘；引导/停靠的 Neural Expressive 光沿竖形轮廓自然运动。短条落点预览与正式边缘控件必须同方向同源，底部输入栏及其实际把手仍水平。整体实际演示获得用户认可，不重做用户认可的视觉，不把未录到发送/吸入/思考及真机能力当成验收。#780 已启动实际设备构建，反馈将在之后有实质源码变更的正常轮次合并，不为此重复制作演示。
- 本次仅补 Mori 的唯一短续录 [run 51772448429](https://github.com/sleepy177/FocusClock/actions/runs/51772448429) 已结束 failure；模型准备完成，macOS ARM build 排队约15分钟后 cancelled，无 steps、无日志/视频产物，原因未证明。原真实148.433秒片段仍是唯一此次成片。临时工作流与驱动早已移除，未重跑，不允许第三段或自动模拟器。

## 12 月 25 日 18:42 · 本次用户主动要求的 #776 真实片段（非全量验收）

- [真实 Apple Silicon 录像](https://github.com/sleepy177/FocusClock/actions/runs/51770264026/artifacts/17843416070) 原200.233秒，已实读33个抽查帧，去掉无动作停顿后148.433秒已交付。主题环和真实计时；日、周、月实际日期详情展开返回；真实历史记录左滑显示红删除与二次确认；Mori 初入健康卡、珍珠球（最新明确 owner 方向）、拖动真实短横条停靠与回位、键盘升起且实际完整输入、退出；新建任务面板出现。不能仅凭帧/日志确认所有材质、拉丝手感、快速四页、真机键盘/权限等已验收。
- Mori 入口有短瞬密集颗粒（原74秒抽帧），用户既往不喜欢过密颗粒，需后续审美验收；静态60代表珠点通过不等价于全部真实运动已好。原85.8秒边缘停靠短横条，88秒回位，108秒输入栏键盘 icon 和蓝色发送均在真实画面，但 XCTest 请求按钮未识别/命中；当前实际 SwiftUI Button 具备44pt contentShape 和 identifier，不能据此断言触摸绝对可用或实际故障。任务编新面板自动键盘已出现，驱动未保存；设置未录到。健康吸入/思考/真实回复尚无画面证据。
- 用户本次明确授权唯一短续录，只补真实 Mori 收键盘、发送、健康吸入及自然回复。该 [run 51772448429](https://github.com/sleepy177/FocusClock/actions/runs/51772448429) 固定原 #776，未改 App；18:56仍在 GitHub runner队列，模型准备已成功，不宣称第二段。后续仅检查这个既有 run，禁止第三次或任何自主模拟器；临时工具从活动开发分支移除。

## 12 月 25 日 18:00 · 退场状态保持（已有要求的稳定性修正）

- 真实源码证据：等待旅行 renderer 的退场途中 moriSpaceContentVisible 被设 false，并不代表用户页面已经移除；旧子界面此时却重置健康/历史、阅读、停靠与拖拽，且显示分支切换重挂原生编辑器。新实现保留实际 UIKit composer 层级与最后可交互排版，边缘短横条和底部输入栏用同一可逆的 reveal 曲线退场，渐进 frost 不在关闭开始瞬切。实际取消请求、候选/草稿、权限和不可命中仍按真实状态。退场保留视觉不等价于继续假思考；重新进入健康页初始规则不变。未改已有黑洞吸入与日期、任务、Dock 效果。真机重点：贴边/阅读/键盘/思考半程关闭、回位后直接输入、逆向光学路径、快速再次打开及减少动态。仅后续用户真机确认，不重新制作 Demo。

## 12 月 25 日 17:18 · 已有要求再次纠正，固定防退化验收

- 用户再次说明此前已要求过的 Mori 初始仅健康卡、发送后进入真实思考同时健康卡被吸入，并要求从实际位置像黑洞潮汐拉伸、扭曲及克制色散，而非堆叠后缩小或渐隐；进出 Mori 同一物理光学风格。明确不可重现旧图层遮盖、白底或切割。此次记录为漏项修复，非新功能。保留历史会话但首次不自动展开，健康入口/对话历史明确可切换；隐私、权限、原生输入、粒子身份都保留。
- 四个 Dock 切界面用户此前已反复指出白闪，要求彻底修，不可删动效掩盖。检查选中与显示一致、相同背景/主题、不露底、不双字。源码证据：先减去半透明覆盖再叠合，交界 a=0.5 时可产生 25% 缺口；以不擦除旧页、来页带同样不透明主题背景并按连续波前覆盖解决此情况。只是真实源码发现，不宣称所有设备原因唯一。
- “点击日周月的那个展开，可以像任务那里一样的动效，效果非常好”。原生 New Task 的 sheet(item:) 与 focusNavigationSource("task-create") / destination 已被用户认可，实际日/周/月份日期控件均应注册唯一 active Dock source；复用同一原生系统 zoom 的 sheet，返回真实日期控件，去掉自绘覆盖层与全页淡出；不改 New Task。取消、滑动收起、减少动态以及日期可点热区照常。
- 以上与早前液态玻璃/边缘渐进模糊/图片不遮挡、Mori 60 大珠点、输入栏短横条和用户接受的专注胶囊一致，全部是长期验收项目。每轮改相关模块必须实查，并在 AGENTS.md 记录为不可退化。只做静态、设备 Release 与包完整性验证，不启动模拟器/演示。

## 12 月 25 日 17:02 · 全项目 Apple 视觉规范与 17:00 Mori 纠正

- 用户：“你用apple设计时只能用ios26和ios27的，代码的话自己按需要使用，但是最新系统的视觉效果肯定要对齐最新的设计语言液态玻璃”。已同步 AGENTS.md。Apple 视觉基准只取 iOS 26/27，当前系统采用对应的官方 Liquid Glass，保留已明确偏爱的 iOS 26 渐进模糊。按兼容性、安全与性能自主选择底层 API，保留旧系统回退，不将旧系统回退写成长久偏好。尊重用户主动选择磨砂、降低透明度和减少动态。核读 [Apple 材质规范](https://developer.apple.com/design/human-interface-guidelines/materials) 与 [SwiftUI 自定义玻璃容器](https://developer.apple.com/documentation/SwiftUI/Applying-Liquid-Glass-to-custom-views) 的形状合并和间距说明。
- 用户纠正：“人家是变成一个小横条吧，你做成一个圆干嘛”，要求未输入时和停靠后都以 Neural Expressive 流动光提示，另可直接收起键盘，避免与滑动交互竞争。可能的[小红书参考](https://xhslink.com/o/4xkjFUAYmau) 未确认是原横条视频，本轮未获该片画面，不声称复刻。本轮核读 [Google Neural Expressive 原文](https://blog.google/innovation-and-ai/products/gemini-app/next-evolution-gemini-app/)；[Google 演示](https://www.youtube.com/watch?v=fQqDN-3dfB4) 为主窗口核对的出处，本窗口未直接播放。采用自有主题色、柔和光泽和原生轻触响应，不用他方资产或彩虹描边。
- 停靠效果：同一玻璃回缩为 60×18pt 短横条，内部 38×4pt，实际点击 68×44pt，长按拖动时显示横向预览，左右都能停靠。空闲空栏与已停靠横条间歇出现沿轮廓的光，不盖字、不代替思考；输入、忙碌、权限提示、离屏时停下，减少动态提供静态高光。收键盘用发送按钮旁独立 44pt 控件，直连真实 UITextView；不发送、不清草稿。验收包括中文输入、三行选区、键盘收起、单击恢复不自动弹键盘、两种主题与 VoiceOver。
- 通知删除：原实现为每个玻璃效果单独裁半圆，深拉时删除和编辑仍保持固定距离。新实现让同一个原生容器里各控件用一致的连续圆角矩形与真实等高表面，不再逐张裁切或整体渐显。动作逐个从原宽卡片下露出，深拉时真实缩短相邻间距、合入删除并展至整行，返回逐点反向，松手不删除。确认阶段左右分设取消和明确删除，触控与读屏使用一致的可用条件。保留专注动作胶囊间距与新建任务动画。静态验算 96 个尺寸/动作组合、38,592 个双向采样、120 个边缘停靠位置已通过。原生合并的最终形态、回弹、误触和光感仍由真机验收，公共 API 不保证私有通知中心逐帧一致。

## 12 月 25 日 16:55 · 用户纠正通知删除、液态玻璃与圆角（优先于下方旧胶囊描述）

- 用户原话：“你看看这个通知删除是怎么样的，按着做就是了。你把液态玻璃效果都弄没了，还有那个圆角太不和谐了。” 原始来源是用户直接附的 iOS 通知中心录屏（无公开 URL）。已实读该附件，ffprobe 确认 512×1112、30fps、11.033 秒；对照 2fps 整体过程及 5fps 选段接缝。仅留动作观察，严禁上传原视频、帧、通知正文、用户资料或下载凭证。
- 开始时卡片透出真实背景，边缘柔和。约 3–4.6 秒可见原宽通知向左移动，右缘与动作从同一材质连续收颈，远端先分离、再露出靠近卡片的动作。约 4.6–6.5 秒可见动作向删除合并、宽化和反向收回；约 7.7–10 秒另一张卡再经历分离、展开、邻项让位。动作与卡片同高，较高卡片的角没有跟随高度变为半圆。按实际帧估测，约 100px 和 168px 两种高度的圆角都约 30px，分开后缝约 10–12px。这些是视频像素比例参考，不等同于 iOS 布局点或系统私有参数。
- 知序任务和历史均需恢复真正可融合的公共原生玻璃，保持可逆，形状为协调的连续圆角矩形，杜绝单独裁切材质或假桥。任务按状态提供完成、编辑、亮红删除图标，历史仅删除；深拉能宽化但必须点击明确确认才删。保留用户已认可的专注胶囊与新建任务展开。#768 和本轮仅改 Mori 的 #772 均不算左滑验收。仅使用该现成用户片段作参考，未启动任何模拟器。

## 12 月 25 日 · #772 复核输入栏回位、中文候选与思考过渡

- 本轮依据是已经结束的那次授权实录，未另录。核读[旧驱动第 21 行](https://github.com/sleepy177/FocusClock/blob/186809d46f437fbf2d6e44410d6f24d93b6c7afa/UITests/OwnerDemoOnce.swift#L21)、[输入路径](https://github.com/sleepy177/FocusClock/blob/186809d46f437fbf2d6e44410d6f24d93b6c7afa/UITests/OwnerDemoOnce.swift#L50)与[原始工作日志](https://github.com/sleepy177/FocusClock/actions/runs/51754413146/job/159994642807)。80.75 秒点回位，83.47 秒查找 TextView，83.59 秒直接进入关闭按钮查找，没有点击 TextView 或等待键盘的日志。脚本对存在的控件仅取一次 isHittable；未能证明实际键盘、发送或回复故障。既往录制授权已用完，禁自行模拟器操作、截图、测试、Demo。IPA 继续正常自主构建和适时交付。
- [本轮代码](https://github.com/sleepy177/FocusClock/commit/dea1825c22be2907f2c1ff20f928d9dae89e4263) 将原生编辑器留在同一视图位置，只有背景玻璃在底部与边缘间共享几何。阅读收起与停靠均关闭隐藏编辑器的触摸和无障碍访问。回位仅还原输入栏，避免强弹键盘。焦点由原生编辑事件反馈，移除每次更新中根据旧焦点异步收键盘的路径。回车与箭头检查真实候选状态，准备发出期间短暂锁住该次编辑；开始关闭时立即取消延迟任务，匹配待发消息 ID 后才移除并恢复草稿，提交前复核页面和联网授权。
- 首次握持区可用且持续 550ms 后给一次克制单色提示；键盘、聊天忙碌、权限说明、阅读收起、停靠中、拖动中、页面非活动时等待。拖动时仅跨过有效阈值才预览目标侧，回撤消失，与释放共用位置函数，左侧预留返回手势。保留原生选字、44pt 触控区、VoiceOver 双侧动作、减少动态和单色反馈。
- 思考时 60 个代表点由北极小片改为分布全壳，每组恰有一个主体原点。每个其余点按固定相位连续减弱，眼点先缓和深色，不另加图层。按已提交源码逐点验算 39,666 个 Float32 索引，聚合度 0.36 时非代表权重上界约 0.0625，0.48 时约 0.00452，低于片元丢弃线 0.005；这个数表示聚合进度，不是秒数，也不能保证观感。完整静态预检通过，包含 120 组停靠、96 组胶囊、30 组回收几何、每眼 1,401 点、47 个跨语言参数。
- 真机待验：新装时立即输入，收键盘后首次提示能否出现且不反复；长按左右拖动、回撤和旋转，停靠后能否正常滚动，点回位后能否直接点入编辑、中文组词/改选、三行草稿和选区；发送与中途退出、授权撤回及重试；浅深色、减少动态、VoiceOver；观察思考开始、等待、取消、回复和回收有无瞬间黑点、跳变或残影。未确认实际网络往返；不得以日志、公式或编译代替真机确认。

## 12 月 25 日 14:46 · 悬浮输入栏和人的真实感受

- 用户明确指出之前参考的浮动输入框要求：长按后可拖动并吸附屏幕边缘，再点一下自动回原位，并要有输入框光效提示操作。实际原版只实现底部滚动折叠/把手点击，缺少边缘停靠。新实现应保留原生 UITextView 的真实输入/选择/IME 和键盘跟随，不抢文本选择；使用可发现的长按握持区，握持和停靠/返回的真实状态驱动柔和单色光提示、触感和物理转场；停靠后真实可点击的边缘控件，不用遮罩或不可见热区，不丢草稿，点击回到底部而不强制弹键盘。小屏、旋转、深浅色、Reduce Motion、健康/AI权限和阅读模式保持可用。
- 用户进一步要求主动思考用户看到会有什么感受。对知序的具体验收：等待应平静有希望，非密集黑噪点；光不喧宾夺主；控件的出现/消失有明确原因与回路，用户无需猜隐藏手势；动作安全、信息清晰，视觉仍服务真正的专注与自主。保留已获认可的专注胶囊融球与新建任务展开，不把视觉问题以编译成功掩盖。用户禁模拟器。

## 12 月 25 日 14:44 · Thinking Orbs、真实思考态反馈及轻光

- 用户先提供 “thinking orbs”，随后发实际截图并明确细粒子密集导致强烈不适，又要求“可以带点光效，像siri ai一样”。实际图片仅审查角色：浅底的小圆中有大量几乎像黑色噪点的过细粒子；不能把这种旧 36k 微点云当成合格思考态。不要保留/分发截图中其他私人文字。不知道该实机图确切包号，不把它误称为 #762 新版。
- [Thinking orbs — Libraries.dev](https://libraries.dev/orbs) 与 [Jakub Antalik 开源仓库](https://github.com/Jakubantalik/thinking-orbs) 已核实，MIT（[许可](https://github.com/Jakubantalik/thinking-orbs/blob/main/LICENSE)），有 SwiftUI 支持，九种语义动效、按尺寸单独调参、主题/减弱动态/离屏暂停。另有同名 [Thinking Orbs](https://www.thinkingorbs.com/)；结合用户此前 Libraries.dev 与 Jakub 链接，优先理解为前者。不复制其产品图像/付费素材，也不引入 WebView 或第二套角色叠在本体上。
- 新思考态严格保持珠白Mori的真实同一粒子群：高密度仅用于静态实体；运动时原点真实汇聚成少量可分辨的较大圆润珠点，在有节奏的三层轨道中转动，思考完成沿原点重组；点的轻微冷色光晕来自同一粒子渲染器，不新增彩虹闪烁、遮盖或随机假AI进度。根据实际已存在 chatPhase 表达思考/返回，不假编查询、分析等工具状态。尊重深浅色及 Reduce Motion；保留全屏扩散和真实用户已认可的任务新建、专注胶囊效果。No simulator.

## User's exact in-app interaction reference — 2026-12-25 14:34 (Asia/Shanghai)

The owner specifically praised the existing **新建任务** expansion and the real merging/stringing when the two **专注开始后的胶囊** approach. This is stronger evidence than another approximate external mockup. Preserve the original create task `focusNavigationSource("task-create")` / `focusNavigationDestination("task-create")` implementation unchanged. For task/history swipes use the same actual focus controls' native capsule glass material family, `adaptiveCapsuleSurface`, `adaptiveGlassID`, real material container spacing (14pt ordinarily), and stable identities. Let the physical card translation and actual native glass surfaces approach, merge, stretch and reverse; do not substitute a path drawn over the row or a fading fake mask. Keep equal actual heights, correct touch targets, complete/edit/high-red delete and explicit confirmation; no drag-to-delete or loss of accessibility. Existing task-create animation is an explicitly accepted reference, not a target for redesign. No simulator.

## Latest owner visual correction — 2026-12-25 14:30 (Asia/Shanghai)

The owner rejected current Mori outright and suggested Dot-like simplicity as a fallback. The verified current Dot appearance was a glossy white circular figure with two dark ovals, no accessories. Treat that as a direction, **not** an asset or a trademark/name to reproduce. The new independent Mori uses a soft pearl/porcelain-like sphere and quiet oval eyes; this supersedes the older mandatory black body/white eye palette. No mouth, ears, clutter, photo, mask, analytic disk or old PNG. Core requirement remains unchanged: each visible point belongs to the same stable, real GPU particle population; during tap/movement/thought it deconstructs then physically reassembles.

- Implementation: `7a3e519` per-site coherent projected normal and soft light (not a separate gradient disc); restrained slate color while sites detach with the same real motion; dark oval eyes join the same field.
- `84dc4ad` native dense oval sampling 16 by 28, 1401 deterministic sites per eye; body 36,864 unchanged. `21d5b43` updates future geometric regression definitions, but **not** run under the owner's no-simulator rule.
- `1d783ca098d4f2b474a13b776413259b43578bf9` #759 run 51740260216 queued, device-target Release and source checks only. Static reference contrast measured 4.17:1 on default light, 3.90:1 on dark for the dispersed slate, and 7.41:1 eyes on low pearl tone. These are numerical reference values, not actual render validation. Keep photos custom and the actual black-orb historical build if the owner wants a comparison, but no new shipment without verification. User’s own device is the visual acceptance gate.

## User reference — 2026-12-25 14:27 (Asia/Shanghai): parallax scrolling

- [枯白啃设计：用上视差滚动，UI 立马精致](https://v.douyin.com/F_UFHVGFBhA/), resolves to [Douyin video](https://www.douyin.com/video/7721143172130147647). The public page returned no readable video/text; the transcript connector has exhausted its free allowance. Do not claim the exact example or video has been inspected. The user-provided title identifies the intended parallax principle.
- Independently verified Apple’s [Create custom visual effects with SwiftUI](https://developer.apple.com/videos/play/wwdc2024/10151/) (3:15–3:26 illustrates an image traveling at a different rate inside its stationary clipping shape) and [scrollTransition](https://developer.apple.com/documentation/swiftui/view/scrolltransition(_:axis:transition:)) / [VisualEffect](https://developer.apple.com/documentation/swiftui/visualeffect). Native scroll-driven visual effects can change presentation without changing layout.
- Candidate for 知序: the subtle depth of an existing decorative/photo background on long insights scrolling, or within a future genuinely useful visual-card illustration. Use the actual scroll position, bounded offset rather than time-loop animation; a slower background than content; unchanged text and card geometry; no new ornamental images just to manufacture parallax. If a user-selected photo is moved, its existing crop must retain coverage at both limits. Respect Reduce Motion and background appearance preferences. Keep the Mori orb and date source geometries accurate, avoid moving data charts, labels, buttons, swipe hit areas or keyboard chrome. Do not add a parallax layer that hides content or conflicts with the progressive frost. No simulator testing or screen recording per current user instruction.
- Implement only after reviewing the active development branch's scrolling/backdrop ownership and current device Release. The effect should remain subordinate to the existing information hierarchy. The reference is a design inspiration, not a requirement to recreate protected media or every motion in the author’s example.

## Visual reset — 2026-12-25 00:18 (Asia/Shanghai)

The user rejected delivered #644 on actual device and reiterated learning Claude and Gemini's aesthetic judgment. #644's successful compiler/121 unit tests were not proof of acceptable visual design. Do not send incremental IPA merely because it compiled. Do not add decoration to disguise visual defects, or remove required interactions.

References (study the principles, not protected brand assets):
- [Anthropic: Harness design for long-running apps](https://www.anthropic.com/research/harness-design-long-running-apps): inspect actual rendered output and interactions before evaluating coherent identity, originality, implementation and usability. Be skeptical of the generator's self-assessment.
- [Google Design: Material 3 Expressive research](https://design.google/library/expressive-material-design-google-research): use shape, color, scale, motion and containment to highlight important actions and organize information, not decorate every object.
- [Google Gemini Neural Expressive](https://blog.google/innovation-and-ai/products/gemini-app/next-evolution-gemini-app/): coordinate type, color, motion and haptic feedback into one visual system. Preserve Zhixu's identity, native SwiftUI/Metal and iOS interaction conventions.

### Visual acceptance contract

1. Quiet, focused identity and clear focal point: timer digits plus one theme-color ring, or the actual content of the page. Glass remains consistent, supporting surfaces recede; no identical high-contrast outlines/shadows on every element, arbitrary gradients, competing highlights or unnecessary labels.
2. Shared margins, consistent spacing and optical alignment, content grouped by meaning, clear type hierarchy, natural whitespace. First essential control and meaningful content fit the usable screen including smaller devices and large text. Do not crop content to fit decorative chrome.
3. Notification card and action lobes truly unite/split continuously during reversible drag. Actual content scrolls under sharp fixed controls with progressive material blur, not alpha clipping. Date detail transforms the visible source only; no large glyph or wallpaper snapshot. Mori is built from the same live moving particles even when dense and solid; no separate black disk or pasted overlay.
4. Readability, target hit areas, keyboard, scrolling, dark/light, Reduce Motion/Transparency, local core features and informed permissions. Motion must clarify the action instead of distracting from it.
5. Inspect actual rendered screenshots against previous real-device recordings and the user's iOS notification/StressWatch reference. Record defects with specific evidence/state, identify source, fix, recompile and compare. Challenge the latest implementation rather than praise it; keep prior requirements. Static simulator stills are not recordings and do not establish real-device acceptance.

Current QA instrumentation: `6d4e109` independent native XCTest walkthrough for timer, tasks/editor/swipe, settings, insight/day detail, Mori idle/detail/composer/keyboard/return, captures rail before geometry assertions so failures preserve evidence. `768a4f7b1b2a6bd8793db1c216ea6579d66458d1` runs light and dark appearances and saves static stills/xcresult apart from functional tests; no video. Pending build, not yet visually inspected. Review actual screenshots before sending another user-facing package whenever possible; never claim visual acceptance just because screenshots exist.

## User reference update — 2026-12-25 00:28 (Asia/Shanghai)

- [像素无限Pixel Infinity: 别再让AI给你做「苹果风」了](https://xhslink.com/o/17yLSUKJDeI): read all eight note images and caption. Use platform-appropriate control/navigation, supplementary surface and content layers; content/data takes priority. Original native components and materials, semantic color, continuous and concentric corners, defined typography and spacing. Adapt to light/dark, Reduce Transparency and Increased Contrast. Verified from Apple itself: [HIG materials](https://developer.apple.com/design/human-interface-guidelines/materials) and [Meet Liquid Glass](https://developer.apple.com/videos/play/wwdc2025/219/). Liquid Glass should identify interactive controls/navigation, not be applied to static data blocks by default. This supersedes indiscriminate use of glass everywhere; **do not delete the notification-style swipe fusion or other specifically requested real motion**.
- Implementation `297ff460370f6f25957b002d35bc65f4625489d6` and `3c46b0370b0da26db8f1449a21adcb051e5ccef8`: explicit semantic `FocusContentSurface` replaces static glass layers in 17 data/settings/insight panels + 6 task editor/empty regions, uses native regular material and subtle tonal separation, increased-contrast border only when enabled, opaque neutral fill for Reduce Transparency and health tiles in masked compositing. Health tiles no longer have artificial gloss gradient; Mori conversation bubbles use restrained content surfaces and theme tint only for user message. Settings endpoint uses a low-key input surface with existing focus outline. Keep actual interactive glass on Dock, back, primary timer actions, new task control, Mori composer, swipe actions and transient morph. #654 run 51624540178 queued.
- `a592deb9afe83cf67c2b67a3b08e2ab8caabe5a4` neutral canvas: default light 0.985 white, dark 0.115 neutral charcoal (preserves visibility of pure-black Mori); custom background colors and images remain respected, theme accent stays on actual interaction/data. Remove blanket radial accent wash. #655 run 51624741491 queued. Not yet visually verified. Compare with #652 stills.

The user also shared [2400多个UI交互，给AI当参考](https://xhslink.com/o/A8embytxHGd). Original post not directly retrievable after LinkDigest free credit limit; verified independently that **[Open UI](https://github.com/21ar/open-ui)** is the matching likely collection (repository describes 2,400+ examples from 500+ apps). Read its AI guide and app/entry guides; study behavior, not copying media/assets or code. The project's public repository has no verified redistribution license, so original native implementations only.

Selected reference guides for further visual and interaction audit:
- [Claude voice pulse, 1337818283](https://github.com/21ar/open-ui/blob/main/guides/references/1337818283/DESIGN.md): actual poster inspected, understated light neutral canvas, selected tile only has warm subtle glow; regular rows do not compete for emphasis. Reference guide describes swipe snapping and state-dependent border. Keep the user's single theme-color input feedback; no rainbow.
- [Gemini input, 1636643394](https://github.com/21ar/open-ui/blob/main/guides/references/1636643394/DESIGN.md): actual poster inspected, large calm dark canvas and one floating composer; guide describes keyboard and ambient feedback moving forward together. Preserve composer hit areas, focus/draft, keyboard tracking and no overlapping layers. Do not recreate Gemini trademark colors/gradient as a global effect.
- [Things 3 new task, 1926076783](https://github.com/21ar/open-ui/blob/main/guides/references/1926076783/DESIGN.md): actual poster inspected, one prominent new action, content/whitespace hierarchy; guide describes real action expands into editor while keyboard tracks, saved editor turns into list item, action returns. Apply shared anchor to our existing new-task flow rather than importing designs.
- [Bevel personality, 1199711133](https://github.com/21ar/open-ui/blob/main/guides/references/1199711133/DESIGN.md): actual poster inspected, restrained panels and a compact visual companion; guide describes subtle idle expressions. Mori remains our single black live particle sphere, not Bevel's colorful orbs. [Bevel metric scroll 1931303281](https://github.com/21ar/open-ui/blob/main/guides/references/1931303281/DESIGN.md) and [Apple Playground scroll 1150888246](https://github.com/21ar/open-ui/blob/main/guides/references/1150888246/DESIGN.md) for scroll continuity and anchored transitions. [StressWatch splash 1277955982](https://github.com/21ar/open-ui/blob/main/guides/references/1277955982/DESIGN.md) for single visual anchor, not the previously provided actual StressWatch blur screenshot. Guide's sampled timings are approximate; no claim of observing full reference recordings.
- Prioritize real bug/interaction states: trigger, persistent anchor, interim movement, release/commit and cancellation, keyboard/reduced motion, data and controls; use the user's real-device target first, comparable examples second. No video or music assets fetched/embedded.

## Brand restraint — 2026-12-25 00:34

User shared [SOOdesign: 为什么高端品牌都在降低设计感？](https://xhslink.com/o/ATaDhk6G6QJ). Direct RedNote page and title verified, with author comment endorsing understanding why a brand can simplify rather than simply copying the reduction. Full video/transcript was not available; no claim to have watched it. This reinforces a product principle: make the software sufficiently functional, coherent and reliable that decorative explanations can recede. Leave room for the user's content. Do not equate reducing visual clutter with removing meaningful animations, capabilities or necessary helpful instructions. Treat reductions as deliberate changes backed by actual state/interaction evidence, not as a shortcut to looking minimal.

Current CI status: #650 Release build passed, independent local UI running; #652 Release passed but unit/visual job canceled before its visual baseline. #654 Release passed; #655 Release passed, unit_tests running. Prioritize #655 actual design stills and trace failure evidence; do not send another intermediate build purely because its binary exists.

## Additional interaction research — 2026-12-25 00:49

User's ongoing references, prioritized by relevance rather than implementing every effect. LinkDigest quota exhausted; read the public RedNote pages and original sources where possible. Full videos were not downloaded/watched; direct notes with only a title or poster are marked accordingly.

- [Day660 AI dialogue animation](https://xhslink.com/o/9l0maIzx3iw): public note and cover from 设计狮啊灿 inspected; dark calm canvas, central assistant orb, one greeting and floating input. Adapt clear layout and visual anchor, not the bright blue orb; Mori remains pure black from its single GPU particle population. Full sequence not confirmed.
- [Liquid scrolling fusion](https://xhslink.com/o/2GHTYPkqT6F): public note by Adam拾帧, attributed to Deslinz (X); author specifically describes adjacent shapes merging, drawing a fine neck when separated, then cleanly snapping apart. Comment also stresses aligning the fusion timing with scroll velocity. Preserve simultaneous reversible drag, continuous unified contour and crisp text; compare the existing notification fusion with this reference rather than paste effects. No full recording watched.
- [Health experience redesign](https://xhslink.com/o/4gWfipJO4hA): public caption read in full and first poster visible. Prioritize understandable evidence: device/data available or not, what action is needed, what result means. Key metrics first, less relevant details progressively disclosed, one main action; keep AI subordinate to the user's task. Do not falsely call FocusClock a medical device or diagnose. Preserve optional HealthKit, honest no-data/permission status and consent.
- [Thinking Orbs SwiftUI](https://xhslink.com/o/8WeMnaQHHnK): actual caption confirms Jakub Antalik's nine states/two sizes/light/dark. Source [Thinking Orbs](https://libraries.dev/orbs) and [native implementation guide](https://github.com/Jakubantalik/Libraries.dev/blob/main/skills/libraries-dev/references/02-thinking-orbs.md) reviewed: semantically different particle paths, restraint for short waits, pause when hidden, static reduced-motion frame. Use behavior ideas with our existing same population Metal engine; do not introduce the separate 20/64px orb over Mori, switch to Canvas, fake tool phases, or copy other brand colors.
- [Gemini gloss and movement](https://xhslink.com/o/5jUO1gR3XA4): title/caption confirmed (material, light, shadow, motion, color); [BUCK × Google visual system](https://xhslink.com/o/1yVXmBvFe0M) actual caption read, emphasizing warmth, clarity and direction in the whole visual language. [BUCK's own capability description](https://buck.co/agent-first-inquiry-protocol) confirms its Gemini design work. Use coherent state-dependent light, not gratuitous gradients. The user's one theme-color feedback constraint stands.
- [Progressive blur](https://xhslink.com/o/6fPDVscaAEy): exact author's published written version [Cantrip](https://cantrip.cn/v/progressive-blur) gives roughly 120pt feather and 0→16 blur intent, no hairline, controls remain sharp. [Original Ritesh reference](https://cantrip.cn/i/progressive-blur-feed) links [MIT expo-backdrop](https://github.com/rit3zh/expo-backdrop), actual public iOS source `290576ef2f8365898f7ca68a0cec2b407c3a8d93/ios/Views/ProgressiveBlurView.swift` studied (coverage fade only when content extends under edge; public UIVisualEffectView/gradient masks; distinct soft and hard edges). Native FocusClock implementation independent of React Native and private API; do not use author assets, snapshots, or clip content. Reference radius is a design target, not a claim of exact Gaussian radius from native materials.
- [AI overlays](https://xhslink.com/o/4xkjFUAYmau): public note credits @trpfsu and visible discussion identifies excessive interruption/coverage. Preserve meaningful context, visible dismissal and intentional invocation. Full-screen Mori is intentional on direct user tap; don't transform unrelated small actions into global modal interruptions.
- [SwiftUI distortion wave](https://xhslink.com/o/21Lc5hltSEk): original post not read; [upstream Distortion Waves](https://libraries.dev/waves) verified, SwiftUI/Metal MIT, source rect and touch focus, reversible wave, Reduce Motion. Repo already integrates vendored DistortionWavesKit; inspect actual usage and improve existing live Metal transition, no duplicate library or snapshot of UIKit/material-backed view. Upstream explicitly notes that SwiftUI shaders cannot capture UIKit-backed views and materials.
- [Hit area](https://xhslink.com/o/X3JuC8lZWh): [author's exact written Cantrip version](https://cantrip.cn/v/hit-area) read. Expand small touch targets without covering adjacent buttons; no dead gap where adjacent row targets are intended; hover safe triangle only relevant on pointer-operated menus, not arbitrary iPhone gestures. Test row visible/AX/hit geometry and scroll vs swipe intent. Prioritize native 44pt minimum.
- [Sweep](https://xhslink.com/o/8HfbuHvOkuN): direct note not retrieved but [original Liquid Glass UI Sweep docs](https://liquidglass.onemorethink.dev/docs/sweep) verified. One directional source-anchored wave only when real work finishes; live control maintained, actual action succeeds before change, no duplicate submit, reduced-motion fallback. Existing wave engine may be adapted; avoid blanket flashy sweep on every tap.
- Additional user links retained for selective visual comparison; not yet read in full: [eclipse](https://xhslink.com/o/8aOQbTNWhYw), [AI thinking made tangible](https://xhslink.com/o/mvJcIyGs4G), [recent interaction ideas](https://xhslink.com/o/5b8aBQXIDcI), [position scrollbar](https://xhslink.com/o/3Phynlo29rl). Don't claim details before reading; use native scroll indicators where useful rather than add permanent clutter.

Actual implementation from progressive blur + hit-area references: `c1d0582` ScrollGeometry-based smooth coverage 0→1 over 24pt, no blur when content is not beneath that edge, width/ramp scales to viewport (44–120pt), original native backdrop layers only (not a viewport mask). `465b8a0` applies coverage to per-tab, day detail and Mori scroll; keeps measured insets, sharp fixed controls, keyboard-safe input and suction suppression. Mori send 36pt visual circle now has separate 44pt non-overlapping target; duration Done minHeight44. `371718d` tests at rest, short/undersized content, reversible fade and device-dependent feather; `d579fde` expands real native static QA with actual insight scroll and confirms composer send target. `b7889f712a163f2e5e61af684d237065a82bd039` updates preflight to enforce actual scroll geometry and all existing checks, #660 run 51627947677 queued. #655 built and Run unit tests passed, visual stills step executing; get and examine actual results before any new user IPA. No simulator recordings or fake images.

## Physical interaction references and actual QA evidence — 2026-12-25 00:57

- [Spring animation](https://xhslink.com/o/5r78NApyElc): LinkDigest quota was exhausted; author's exact [Cantrip written explanation](https://cantrip.cn/v/spring-animation) and Apple's [Animate with springs](https://developer.apple.com/videos/play/wwdc2023/10158/) / [continuous gesture animation](https://developer.apple.com/videos/play/wwdc2024/10145/) read. Follow finger directly; retain its release velocity, then settle without gratuitous bounce. Color/opacity may fade separately. The former swipe settlement used a cubic easing with a preset velocity. Replaced it with a critically damped solution sampling the actual onEnded drag velocity (bounded at rail edges, preserves current presentation on retouch); source commits `d9cb203`, `e85980b`, `fbdd561`, `2ac5f4c` (#664 run 51629490684). New XCTest and build-host verification cover derivative, initial/final state, a small physically correct reverse and rail limits. Await CI and real gesture acceptance; no claim all floats have this fix.
- [Q-elastic liquid glass buttons](https://xhslink.com/o/8SmusDYX5BM): original note not read (quota exceeded). Preserve source link; review bounded physical press/release and live glass refraction when available. Do not paste an imitation or add an animation to static content.
- [Instant physical feedback](https://xhslink.com/o/AcgeEiQWEaz): author's exact [Cantrip written explanation](https://cantrip.cn/v/instant-feedback) read. Show immediate pressed response before async results. Pressed state is not proof of success; prevent double submit; use consistent small deformation and occasional haptic on real state change. Inspect existing SpringCapsuleStyle and native interactive glass before adding effects; no redundant flashes.
- #660 Release build successful; unit tests queued. #650 local motion diagnostic artifact 17786585374 SHA256 verified and actual log examined: timer/creation/settings/insights date tap and ordinary back succeeded; second day detail presentation succeeded; then XCTest edge drag (x=0.02→0.78, 500px/s) failed to synthesize event after 160 seconds. App log records SystemGestureGate timeout, not an application assertion or confirmed visual failure. Keep right-swipe regression; investigate device interaction and isolate gesture reproduction, no weakening assertions or claiming it passed. #655 native design screenshot audit running; inspect images before another delivery. #664 queued, no new IPA sent.

## Original visual language — 2026-12-25 00:59

The user explicitly authorizes original illustration and drawing when genuinely useful for 知序. Choose native SF Symbols for familiar actions; create purpose-built SwiftUI vector paths, procedural Metal materials and scalable shapes for meanings that ordinary symbols cannot communicate. Original raster art is appropriate only when the task actually requires a bitmap, never an imitation of a live interaction, a shortcut for a missing particle effect, or pack-size filler. Avoid copying other products' proprietary marks or assets. New artwork must improve understanding, hierarchy or identity, adapt to light/dark, and be inspected in the real UI. Keep Mori's solid silhouette composed entirely of the same live particle population, not a painted disk. All additions serve the product's utility and coherent identity.

## Mori correction — user real-device screenshot, 2026-12-25 01:03

The user explicitly corrected the target repeatedly: at rest Mori is a visually **solid, pure-black, magnetic sphere with two white eyes**. It is not a semi-transparent speckled ball, nor a separate solid black overlay fading on top of particles. When an actual movement starts (especially a tap), the sphere itself releases its entire population into particles; those same particles magnetically reassemble into the solid sphere once the action ends. Thinking and expansion remain real deconstruction/reassembly. Ordinary resting/blinking is compact; no detached specks, secondary orb, painted disk or decorative pasted image.

Real-device still IMG_7908.jpg (user file `libfile_1246582df16081919c4bcbc8625b8cd6`) inspected 01:01: idle globe on the Insights page has abundant pale pinholes across its interior and visibly ragged silhouette; it looks coarse and porous rather than solid. This is a concrete failing visual requirement, not a subjective approval or acceptable particle effect. The screenshot also shows many competing outlines and rounded calendar controls; compare content hierarchy with #655 stills, without removing calendar functions.

Source correction `633c4729`, `517bdd03`, `76892885`, `c9cd6e52aa6208ea7003c5ec9242b5247ca2c67b` (#668 run 51630499299):
- The same 36,864 body sites are now a uniformly packed Fibonacci shell, no independent position jitter/curl/phase noise in resting mode; coherent low-amplitude posture remains. A conservative phase-independent footprint overlaps opaque interior sites; taper near the rim for a smoother silhouette. No new image, disk, overlay or analytic filled shape.
- Shader releases all sites through existing thought/expansion fields. Deterministic 0.72s release-recapture envelope on actual local touch/stretch/settle movement, continuous retrigger; fullscreen uses its own release/reassembly field, no duplicate local action release and reduced-motion suppresses local burst.
- Native 336px (@3x) geometric test requires every interior pixel covered within the inner opaque 70% of actual sprite footprint (previously tiny 128px/99% model); release, return and retrigger tests. Source/Metal preflight asserts no rest jitter and same population; compile/tests/actual screenshots still pending. Coverage simulation is not proof of GPU rendering. Review actual pixels, including a true rest screenshot and movement boundaries, before claiming this fixed.

The user also specifically warned that dragging Mori and notification cards often introduces an occluding mask. Never use a mask as a substitute for geometry or to conceal clipping, seams, rectangular panels or broken state transitions. Audit actual intermediate drag states, not just endpoints: source stays live, card/action silhouette unites via continuous path, text legibility remains, reverse drag follows finger, no full-screen opaque cover or stale duplicate. Backdrop gradient masks are only legitimate for progressive material blur, not to hide scroll content; distinguish actual shape clipping and material-only masks from masking away the problem. Revisit original user real-device notification and StressWatch references daily. Current swipe source still contains a content viewport/gradient edge mask — inspect it against visual evidence and redesign if it gives the reported result, do not label it accepted.

## Whole-app release gate — 2026-12-25 01:15

The user requires all previously reported defects to remain fixed, not another one-feature build. This table is the active cross-feature acceptance matrix and supersedes obsolete historical descriptions below. Use the original real-device references + user links first, and independently find original GitHub/Apple/Google documentation, check licensing before reuse. Package budget is **500 MB**, allowing useful original assets, Metal effects and models; no filler, no sacrificing performance or meaningful motion for size.

| Scope | Required acceptance (no regression) |
|---|---|
| Focus | Keep the theme ring and uncomplicated timer, both modes, pause/resume/early end/natural completion, one meaningful action feedback, no extra lines/interrupt card/duplicate round capsule; restore across launch, midnight, offline and foreground. |
| Tasks / history | New/create/edit interaction, no long-press editor, task left swipe complete/edit/delete; completed edit/delete; history delete only, actual high-red round actions align with row, underlying true connected contour and reversible interruption; no clipped panel, overlays or obstructed vertical scroll, never trigger tab or action just for dragging. |
| Insights | Clean calendar, day/week/month and actual record data; tap date transforms from real anchor, left-edge back with live preview and preserves scroll/source position; light/dark and actual scroll coverage-aware progressive blur while fixed header/Dock remain crisp, no hard cut or cover. |
| Mori | Pure-black dense magnetic sphere + two eyes, no holes, no discs/snapshot substitutes; same population full-body release and reassembly after real movement, fullscreen entry/return, thinking, health card suction only when relevant, no second orb and no clipping; compose above keyboard, readable draft, valid cancellation/retry, single-flight. |
| Health / AI | Honest opt-in disclosure of data, purpose, frequency, storage/third party, no fabricated health values, optional authorization; local core without network/HealthKit, explicit online consent/revoke, no unapproved forwarding; no fake reasoning states. |
| Widgets / island | Real actions, absolute time, start/pause/resume/end and recorded completion idempotent across app/extension; adaptive Live Activity; accurately disclose free-signing entitlement limitations. |
| All pages | Native semantic material roles, coherent spacing/type/icons/contrast, four-tab navigation without flash, no pointless labels or border rainbow, 44pt controls, system localization, reduced motion/transparency, large text, iPad and smaller devices, no unneeded global animation. |
| Release | Source tests, compiled source, actual visual state and physical-device acceptance tracked separately; verify dependencies, permissions, privacy manifests, App Store readiness and signing blockers; do not claim upload or approval. |

Additional independently found primary implementation references:
- [Apple custom Liquid Glass](https://developer.apple.com/documentation/SwiftUI/Applying-Liquid-Glass-to-custom-views) and [Landmarks badges](https://developer.apple.com/documentation/SwiftUI/Landmarks-Displaying-custom-activity-badges) show multiple live surfaces merge/separate through native container spacing and identity. [MergeableView](https://github.com/noppefoxwolf/MergeableView), MIT, iOS26 / Swift6, illustrates shared glass coordinate space and merge callbacks. Study actual native interaction, not its drag-to-merge data semantics; don't import a new dependency blindly or allow destructive completion by merely dragging.
- [VanishKit](https://github.com/jhao941/VanishKit), MIT, stable per-instance GPU separation/reassembly from a source texture. **Do not adopt for Mori**: the project explicitly captures a frozen ImageRenderer texture; the user's Mori must be the same live particle object. Learn stable reversible motion/one GPU draw only.
- [Gemini3Particles](https://github.com/babanikrishna/gemini3particles), MIT, describes GPU state/velocity integration followed by point sprite rendering, target and scatter/reform. This is an independent example, not official Google code; study compute approach if needed, do not copy logo/assets, color schemes, photos or fireworks. [Fierro](https://github.com/Caraveo/fierro) is ferrofluid-style and noncommercial only, not eligible for redistribution; do not import it.
- Apple [test execution time allowance](https://developer.apple.com/documentation/xctest/xctestcase/executiontimeallowance) and [Xcode test plans](https://developer.apple.com/documentation/xcode/organizing-tests-to-improve-feedback): a runaway individual visual state must not prevent collecting all unrelated states. Keep real assertions, isolate independent baselines and report timeouts as failures, not passes.

## Native QA evidence and foreground integrity — 2026-12-25 01:49

- #673 actual unit test artifact 17789531134 SHA verified; decompressed Zstandard XCResult records contain 128 executed, 127 passed. Verified actual pass messages for magnetic release/re-capture, fully packed 336px body coverage, calendar semantic emphasis, notification path connectivity, velocity inheritance, progressive coverage. Exactly one failure: previous retouch test at absolute time 1.42 seconds expected endpoint 0 and got 0.041169262 (floating representation of 1.42−1.12 just below duration). Source `d83b069` corrects nanosecond timestamp rounding; original assertion retained and duplicate real build-host check added. #683 run 51637711995 queued including current source. No visual claims from this math.
- #650 actual job logs show task, rhythm and online steps timed out before completing their simulator boot/test; no respective artifacts. Original local edge drag event synthesis failed and left xcodebuild running, explicitly in cleanup. #655 actual stills artifact 17786439444 verified ZIP, only 5 startup log files, no PNG; session stuck at app installation. Do not mislabel these as confirmed app-specific assertions or successful visual inspection.
- New independent native still route (`47cfedc`, `60cb330`) only compiled in DEBUG + simulator, actual app pages and real Mori transition. Clean simulator uses explicit route marker and captures framebuffer PNG for each appearance/page, not mockups, never video. It can establish actual appearance only; XCTest tests stay intact. Process wrapper `2eddac9`/workflow `f2216b6` stops each timed-out command's own process group gracefully then forcefully if needed, never stale other tests; timeout still fails. Actual local test returned exit 124 as required.
- User's no-occluding-mask concern: `f0896e9`, `1f4fff2` remove the foreground Mori radial mask. Keep backdrop reveal and real same-particle field; complete stage/health control/composer reveal at different wave intervals, with small actual translations and the same smooth curve in reverse. No foreground cropped/sliced to wave edge. Header hero maintains measured target position and separate GPU handoff. Existing authorization, safe keyboard, accessibility and dismissal remain. New curve unit and source gate enforce one backdrop-only mask. Inspect actual partial and stable states before review, don't confuse a passing gate with physical feel.

## Current source audit

- The task board no longer exposes long-press editing or a task context menu. Existing tasks are selected for focus or deleted; task creation is handled by a creation-only sheet.
- Task and history rows share the same custom notification-style swipe-delete component, 24 pt minimum horizontal movement and 1.75 horizontal-intent ratio. The row follows the finger, reveals one compact delete action, supports confirmation, spring return and animated removal. The delete key uses the measured row-pill height for both width and height.
- The custom swipe implementation is intentional: the user requires the iOS 26 Notification Center interaction rather than the standard `.swipeActions` presentation.
- The Insights readiness subpage no longer contains a second HealthKit permission toggle; HealthKit access is managed in Mori's explained health section only.
- Mori's close control stays pinned above the scroll area. Conversation updates, thinking state and keyboard focus scroll the conversation viewport to its bottom.
- On iOS 26 and later, the Lock Screen Live Activity uses the native SwiftUI Liquid Glass effect; earlier supported systems retain the translucent-material fallback.
- Mori's detail view uses a dedicated safe-area bottom inset for a floating Liquid Glass composer. The composer remains separate from the scroll content and should move above the keyboard.
- Health metric cards are derived from non-nil HealthKit samples. Only metrics with readable values are rendered; the grid adapts its column count to available width. Unavailable metrics are not represented by placeholder dashes once access has been requested.
- Sleep samples include both legacy `.asleep` and staged sleep values. Overlapping intervals from multiple HealthKit sources are merged before calculating nightly totals and the 7-day median, preventing double counting.
- Seven-day personal baselines require at least three observed days. RHR and HRV samples are first reduced to one median per day, so days with more device samples cannot dominate the baseline.
- When HealthKit has not been requested, the health area remains visible with blurred example cards and a permission explanation. After authorization has been requested but no sample is readable, the view explains that HealthKit does not disclose read-permission status and shows no fabricated measurements.
- Mori AI chat requires explicit first-use permission for the configured endpoint. The dialog explains that chat text and recent conversation context go to the configured Mori AI service and DeepSeek, while HealthKit, focus and device data are not included. Permission can be revoked in Settings; changing the endpoint requires new permission.
- Primary-tab top and bottom content clearances are aligned. Pushed detail screens retain their own navigation-safe layout.
- The AI endpoint field now uses the same adaptive Liquid Glass surface helper as other app inputs.

## Requirements intentionally preserved

- The three approved 2048px Mori energy-pose images remain archival/reference assets only; runtime Mori is a native Metal particle organism. Its body, two eyes, top sprout, side leaves, neck cape and chest star are all particle-built. No independent pseudo-random idle-action scheduler is used.
- The old illustration renderer and previous whole-character wave are not used at runtime. The current full-screen interaction uses an anchored particle expansion and reverse-collapse, with the particle eyes moving with the body toward the responsive hero position.
- The dedicated Mori detail page, close button, left-edge return gesture, HealthKit permission disclosure, chat cancellation and retry behavior remain.
- Task model fields, historical records, custom duration, timer modes, widget synchronization and Live Activity code are not removed.
- Main remains unchanged; all changes are restricted to the development branch.

## Required runtime QA before release

1. Verify Mori particle expansion and reverse-collapse, including continuous eye tracking, close button, left-edge return, interruption and reopening.
2. Verify the floating composer is visibly detached from the scroll content, respects the Home Indicator, moves above the keyboard, and remains usable with long messages.
3. Verify HealthKit states: not requested, request in progress, requested with no readable data, one available metric, two metrics, three metrics and all four metrics. Confirm only available metric cards appear.
4. Verify small iPhone, large iPhone and iPad widths; light/dark mode; Liquid Glass and frosted fallback; large Dynamic Type; Reduce Motion.
5. Verify task and history row swipe thresholds and animation feel are identical, vertical scrolling remains reliable, and deletion persists after relaunch.
6. Verify all four primary tabs use consistent header/dock clearances and scroll to their final content without obstruction.
7. Verify first-send AI consent, cancellation, endpoint-change re-consent, retry consent and Settings revocation. Confirm no HealthKit or focus records enter the AI request.
8. Verify task creation, task selection, custom duration, completed-task behavior and no long-press editing.
9. Verify day/week/month Insights, seven weekly bars, calendar day detail and history scrolling/deletion.
10. Verify widget Start/Pause/Resume/End against App timer state and Live Activity, including cold launch, background/foreground and countdown completion.
11. Run the full XcodeGen Release build and unit-test workflow. Physical-device checks remain separate from CI.

## Verification boundary

Source inspection and unit tests can establish code paths and model behavior. They cannot establish actual touch feel, visual placement, keyboard avoidance, Dynamic Island rendering or physical-device synchronization. Do not mark those as passed without device testing.


## Superseding source audit — 2026-12-23

- Current Mori appearance is a single pure-black ball with two white pill eyes. `MoriOrbView` is the resting state; native Metal particles are used for thinking and the full-screen entry/exit transition. Any earlier QA wording about leaves, cape, sprout, chest star, blue/teal character structures, or approved pose PNGs is obsolete.
- The Metal renderer currently uses procedural sinusoidal particle motion rather than a full spring-driven SDF morph system. Compare and refine against the MIT-licensed `ThePeeps191/grok-bot-characters` behavior model without embedding its web/SVG runtime.
- Mori's detail layout has four 2×2 health cards and a safe-area-inset floating composer. Its TextField is vertically expandable to three lines. The keyboard-follow behavior and actual visible draft while typing still require iPhone/iPad verification.
- The card stack/absorption sequence is present in source; `onSubmitConversation` is invoked after the absorption delay. Timing, visual suction quality, and whether the UI remains responsive must be checked on device.
- Task-row swipe now reveals only delete; its horizontal intent ratio is 1.75. The history row remains delete-only. Swipe interruption, scroll coexistence, reveal clipping and deletion persistence still require device QA.
- CI #485 is compiling the previous commit; #486 validates the delete-only task-row change. Neither has produced an IPA at this update.


## Latest QA additions — 2026-12-23

- Verify that sending one Mori message disables further sends during card stacking and suction.
- Close Mori during the stacking phase and during suction; confirm the animation task is cancelled, transient card state resets, and no AI request is submitted after dismissal.
- Confirm the AI request starts only after all four cards complete the absorption sequence.
- These checks correspond to code commit `1a4322ec2033bf1078b881b9770f41c822f11aff`; CI verification is pending.


## Latest Mori visual QA — 2026-12-23

- Verify the idle ball remains pure black and single-object at all sizes.
- Verify eye placement is consistent between resting SwiftUI orb and Metal particle state.
- Verify spring-driven gaze transitions settle smoothly without jitter, and deterministic blinking remains natural.
- Verify reduced-motion pauses the TimelineView motion.
- Verify the Metal renderer contains only the single body and two eyes; no accent particles or extra shapes.
- Source commit `dc1f225dbb974cae9508814b450fdf7bb32772e7`; CI run #489 is queued.


## Latest HealthKit permission QA — 2026-12-23

- Before any request: four cards remain visible, values are obscured, and the permission CTA is shown.
- After a request with no readable samples (whether denied or simply no samples): do not display "Connected"; show unavailable values and the explanation that HealthKit does not disclose read-denial status.
- With partial samples: display only readable values and label the overall state as partial availability.
- "Check again" refreshes HealthKit queries without implying that iOS will show the authorization sheet again.
- Verify the focus app remains fully usable without HealthKit.
- Source commit `d0fc6d7ecc42c33854ab235a28eff1396d66c353`; CI run #490 is queued.


## Latest acceptance checks — 2026-12-23

- Verify task swipe exposes only one delete action; the delete surface is exactly the measured row height and width, remains hidden before reveal, and has a clearly visible red tint on iOS 26.
- Verify the task row cannot activate its nested focus-selection button during a recognized horizontal swipe; vertical scrolling over pills remains available.
- Verify Mori remains one pure-black sphere with two white eyes; spring gaze, blink and particle transitions preserve the same eye placement.
- Verify Mori card stacking/suction is single-flight, closes safely, and does not submit a delayed request after dismissal.
- Verify HealthKit denial/no-sample states never claim "Connected", explain Apple's read-authorization privacy behavior, and preserve the rest of the app.
- Latest code commit `3f160595a9ae94f28c03e0601a52687a3b5b04c8`; CI #493 pending. Device QA not yet performed.


## Latest task swipe behavior — 2026-12-23

- Active task rows expose complete, edit and delete actions through the swipe rail. Completed task rows expose edit and delete. Do not restore long-press editing.
- History rows remain delete-only.
- Task rows use horizontal intent ratio 1.35 to better claim diagonal swipes before the nested task-selection button can interpret the gesture as a tap. Vertical-dominant drags must still scroll.
- Delete action dimensions remain exactly the measured row-pill height and width. On iOS 26, destructive glass tint opacity is 0.54.
- Verify the action rail remains interruptible, uncut, and aligned while opening/closing; no focus navigation may occur during a horizontal task swipe.
- Latest source HEAD `750323fa353f70ea94dc02d990c00884ea0e8a76`; CI #496 pending.


## Latest visual QA — 2026-12-23

- In dark appearance, verify the resting black sphere has a subtle edge and remains a single object; in light appearance, the body remains flat black without a visible white outline.
- In particle/thinking state, verify the near-black silhouette rim keeps the body visible on dark backgrounds without appearing as a separate ring or extra object.
- On iOS 26 Lock Screen, verify the transparent ActivityKit container exposes the internal Liquid Glass surface rather than a solid black card. On earlier supported systems, verify the material fallback.
- Task swipe rail: active task = complete/edit/delete; completed task = edit/delete; no long-press edit. Horizontal diagonal swipes should reveal the rail without triggering task selection; vertical swipes should still scroll.
- Latest code commit `a05e4f70a3a0b27a1cbe87b4fb1630a6e7bc5e16`; CI #497 pending. Device QA remains outstanding.


## Swipe action-rail over-drag QA — 2026-12-23

- Open the task action rail, then continue dragging the capsule farther left. The capsule must clamp at the full reveal width and must not cover or cut any action button.
- Drag back and forth while the rail is open. The reveal must remain interruptible, the streak highlight must remain attached to the moving capsule, and complete/edit/delete buttons must retain their full square dimensions.
- Confirm active task rows show complete/edit/delete, completed task rows show edit/delete, and history rows remain delete-only.
- Latest source commit `63556175b387bccb431718b9fd77330f9d7b5004`; CI #498 pending.


## Contrast acceptance checks — 2026-12-23

- Test every accent preset and a very light custom accent in both light and dark appearance.
- Solid accent-filled buttons must use a foreground selected from the actual fill luminance; test Start, Mori Send, Health permission, readiness Apply, Save, widget Start/Restart, and destructive confirmation.
- Liquid Glass primary controls must use adaptive primary text rather than fixed white text.
- Accent-colored labels on neutral surfaces must retain accent only when contrast reaches 4.5:1; otherwise they fall back to primary text.
- Chart labels must select black or white against each segment's actual fill.
- Test widget and Live Activity status accents in their actual dark/light presentation contexts.
- Static source scan after the change: no direct white foreground or unprocessed accent/tint foreground remained in the reviewed Swift UI files. Physical-device verification is still required.
- Source commit `96f31aa506e2298ea8b8d45b5a0764c507330930`; CI #501 pending.


## Vertical-scroll-over-pill QA — 2026-12-23

- In task lists, drag vertically while the finger begins on the center of a task pill. The parent list must scroll normally.
- In monthly history, open a day and drag vertically while the finger begins on a history pill. The day-record scroll view must continue to scroll.
- Horizontal drags must still reveal the correct swipe rail; task selection must not fire; the capsule must clamp at the rail width and never cover its buttons.
- Source commit `cd703cd6e04a5318a2e2a5ab36a5658a119a47d6`; CI #503 pending.


## History/task tab gesture QA — 2026-12-23

- In Tasks and Timeline/History, horizontal row swipes must never trigger root tab navigation.
- In both lists, vertical swipes starting on a pill must scroll the parent list.
- The task row must reveal complete/edit/delete for active tasks and edit/delete for completed tasks; history remains delete-only.
- The card must clamp at the exact action-rail width and never cover the buttons during over-drag.
- Latest code commit `6a1ba2a70e1f48bd21599e6dc8fcbcd2f18fbdf7`; CI #504 pending.


## Destructive-action contrast QA — 2026-12-23

- Check AI consent revocation text and widget End icons in both appearances and across accent presets.
- Confirm destructive red surfaces use readable black/white foregrounds; the icon/text must remain legible in both light and dark glass treatments.
- Static scan found no remaining fixed white, black, or red foreground declarations in reviewed app/widget Swift files.
- Latest source commit `2b7e4adefb94312a5ae32c3d4295a334c0a80e63`; CI #505 pending.


## Mori particle-state and keyboard acceptance — 2026-12-23

- Idle: exactly one flat black sphere and two white angled pill eyes; no secondary character objects or accent parts.
- Thinking entry: body particles separate with a soft spring response (k=170, d=18), remain continuously in motion, and retain the two face-locked eyes.
- Response: particles gather into the same Metal-rendered single sphere; verify no SwiftUI-circle handoff, pop, reset, or eye-position jump.
- Full-screen entry/exit: particle field diffuses from the source card across the viewport, converges at the measured hero target, and reverses on exit without disappearing or leaving a stale overlay.
- Message send: four health cards converge into one compact stack, then enter the single black-hole center in a staggered sequence. The AI request starts only after suction completes. Dismissal during the sequence cancels it.
- iPhone/iPad keyboard: the floating capsule rises above the keyboard, the draft remains visible and grows to three lines, and the privacy note returns when the field loses focus.
- Verify light/dark appearance and Reduce Motion. Device visual QA is still required after final IPA installation.

## Cross-feature regression checks — 2026-12-23

- Task rows: active tasks reveal complete / edit / delete; completed tasks reveal edit / delete; history rows remain delete-only. No long-press editing is used. Dragging vertically from the pill must scroll; horizontal drags must not select a task or trigger root tab navigation.
- Destructive swipe action: confirm the revealed square delete control matches the row height and that its red glass tint is visibly distinguishable in light and dark appearances.
- Mori health: the four health cards remain present before authorization; the permission disclosure is shown above Mori's fullscreen surface; after an authorization request with no readable samples, never substitute demo values or claim the user denied access.
- Mori chat: verify the floating composer remains above the keyboard, expands to three lines, retains the draft, and scrolls the conversation to the latest message. Closing during the card-suction sequence must cancel the delayed request.
- Widgets and Live Activity: start, pause, resume, and end from the widget; reopen the app and confirm timer state and focus history reconcile using the shared absolute dates.
- CI preflight must validate Swift/Metal uniform layout and required source contracts before build and XCTest. A successful CI build/test does not replace this physical-device checklist.

## Final cross-feature regression pass — 2026-12-23

- Mori expression: after a tap, the acknowledgement pose must flow into the Curious look instead of falling back to idle breathing; the Curious state must not be overridden by the ambient observing rhythm. Verify eye angle, spacing, raise, asymmetry and gaze change while the same spring also changes whole-orb lean/roll. Thinking/response/failure/cancel transitions must retarget from the currently rendered pose rather than swap a static face.
- Mori close lifecycle: closing during health-card stacking/suction cancels the delayed request and removes the user bubble that was never submitted. Closing during an active network request cancels the request; reopening exposes Retry for the retained unanswered message.
- Widget expiry: when a countdown expires while the app is closed, both widgets must reconcile completion through the End intent before offering a new session. The expired shared snapshot must never be overwritten by a direct Restart action. If another session is started before reopening the app, every prior finish event must have its own persistent queue key, remain available until its history write is persisted, replay with a stable record ID without duplication after a crash, and be acknowledged individually before the latest active timer state is restored.
- Timer and Live Activity: test countdown and stopwatch, pause/resume, early end, natural completion, widget-originated start/end, app foreground reconciliation and duplicate Live Activity cleanup.
- Permissions: launch with no Health authorization and verify no system permission sheet appears until the user presses the Health access action. Declining must leave timer/tasks/history functional. Never show sample/demo health values.
- Task and history gestures: active task = complete/edit/delete; completed task = edit/delete; history = delete only. No long-press editor. Horizontal swipe must not activate root tab navigation; vertical dragging from the pill must scroll.
- Keyboard: focus Mori's floating composer and verify the capsule stays above the keyboard, draft expands up to three lines, and the latest conversation remains visible.
- CI gates: check Swift/Metal Uniform field order, cancelled-state shader variable, expression parameter parity, swipe/chat/permission/widget contracts, then run the unsigned IPA build and XCTest. Physical-device visuals, keyboard behavior and gesture feel remain separate acceptance items.
