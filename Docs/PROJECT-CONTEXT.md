# FocusClock / 知序 — 项目接续档案

> **当前接续入口（work/visual-native-repair，2026-12-30 北京）**：先核实际分支 HEAD，优先读 [短当前状态](Current-Release-State.md)，只按需读以下完整历史及相应 Interface-QA/Release-Candidate-Plan。下列旧档案原样保留，历史 #828、work/mori-life-system 等不是本分支当前状态。
>
> **#835 真实状态**：源码 `e38a2380fc3a8acf0eb6f8c87b610b06cd2f86cc`，run [52600133753](https://github.com/sleepy177/FocusClock/actions/runs/52600133753) 双任务 success、iPhoneOS27.2 Release unsigned、唯一 artifact 18177999762。内 IPA SHA256 `7b71f9b40c101a077d991ddbc2a5d09bc612849aa0fe7435fa7d729319ba3b2a`，完整双 CRC 验证；正式签名、真机视觉/安装和 App Store 提审仍独立待验。文档更新不得重复触发构建。详见当前短页。

--- 以下为保留的历史档案（其中的“当前”均指记录当时） ---

> 本文件是跨聊天接续工作的入口。每次开始工作先核对 GitHub 当前分支与 commit，再读取本文件；若本文件与代码冲突，以代码和最新用户明确要求为准，并立即修订本文件。不要仅凭聊天摘要推断代码现状。

最后核对：2026-12-27（北京），#828 双任务已实证通过并交付
档案创建提交：`e39747130c82322a7ad95bfae041cdd82bd0a869`（仅文档变更）  
档案创建时分支 HEAD：`e39747130c82322a7ad95bfae041cdd82bd0a869`
仓库：`sleepy177/FocusClock`  
工作分支：`work/mori-life-system`  
最近已验证设备编译源码 `52edc3d03b4cc949122bdc9cbea31eb84b6b4e45`（#828）
稳定分支：`main`（禁止擅自修改、合并或重置）

## 2026-12-27 03:00 · 生产部署触发器的独立安全候选（没有启用）

- 实际仓库原 `deploy-mori-worker.yml` 对 `work/**` 的 worker 变更推送会更新密钥、部署并调用真实聊天 smoke test。为避免未来改源码误上线，独立 [review/mori-response-guard](https://github.com/sleepy177/FocusClock/tree/review/mori-response-guard) 已再追加 `22d4037cf1f0d1543df8987f5a99befe1e18c667`：移除候选push生产触发，只保手动明确布尔确认+精确review commit SHA；独立无密钥的69项本地mock入口测试先通过，才允许部署job进入 `mori-production` 环境。该环境的实际审批/secret保护需账号持有人另外配置，不声称已经启用。没有改变main或work的现有workflow，不合并或运行；当前真实review push runs为空。
- 实际本地YAML结构解析、108组明确条件模型、两个Bash/Node脚本语法及69项原功能检查通过；并非真正GitHub Actions运行。对照 [GitHub官方workflow语法](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax#onworkflow_dispatchinputs) 的布尔inputs和默认分支条件。未来上线需明确授权、检查实际默认分支/环境和当前审核SHA、真实模型隐私和全局配额，不能因源码候选即可代部署。#828仍是最新已交付IPA。

## 2026-12-27 02:30 · 线上数据最小化与请求上传边界（独立候选，未部署）

- 当前 iOS 实际 `MoriAIService.swift` 的 `WireMessage` 只编码 role/content。原 Worker 对合法 role/content 对象直接展开入上游，若变更客户端意外携带附加设备、健康、工具参数等字段，会一并转发。已在同一独立 [review/mori-response-guard](https://github.com/sleepy177/FocusClock/tree/review/mori-response-guard) 追加源 `9a7e5d8a5f97b5c50d1a378c8f0232257e05a120`，重建有明确白名单的 role/content 对象（正文用户自愿输入不被默默删除）；现有 iOS 请求合同不变。请求读取另外设实际 UTF-8 20,000 字节及10秒上传上界、取消逾期流；超时/异常不访问模型。原响应限幅与限流异常安全503保留。
- Node24调用真实Worker入口、合成流及mock provider 69/69通过，验证额外字段没发出、精确字节边界、无长度/短假长度、分段UTF-8、异常字段与恶意长度、停滞的上传和上游响应主动取消。无真实网络/真实密钥/用户数据。该非work审查分支实际push runs为空；正式部署需独立明确授权。#828仍是最新已交付设备包。

## 2026-12-27 02:03 · Mori 服务端响应防护独立候选（未部署）

- 当前 #828 iOS 客户端及已交付 IPA 不变。实际旧源 `worker/src/index.ts`（blob c5a153e0ef4307d61f38122d02a59540c5ddf8e4）曾直接使用 upstream.json()，成功上游响应缺少服务端读取上界；限流 binding 抛错时未明确处理。新增独立审查 [候选 `review/mori-response-guard`](https://github.com/sleepy177/FocusClock/tree/review/mori-response-guard)，源 commit `32d558648f47b9d3d2cff314c045b5778fb61dc8`。逐字节原始源匹配后，实际通过 Node 24 的 Worker fetch 入口进行合成 mock 测试：52/52 实际通过，128 KiB 流式解码上界、12,000 UTF-16 单位正文上界、异常 JSON/UTF-8/非字符串、超长/假Content-Length、真实延迟流模拟取消/超时、限流错误/失败不调用上游、原输入验证和无缓存响应。未使用生产密钥、未联网调用外部模型，非真实 Cloudflare 运行。
- **实际工作流边界：** `.github/workflows/deploy-mori-worker.yml` 在 `work/**` 的 worker/ 推送时自动部署、更新密钥并真实生产聊天 smoke test。因此候选故意只在 `review/` 分支保存，未提交到工作分支，已确认该候选没有 push workflow run；本次工作分支仅文档，不触发部署/IPA。未经单独生产上线授权不得合并/触发该流程。仍需全局费用/身份准入、生产保护与供应商真实留存政策，不能把此次限制当成所有上线阻断解除。

## 2026-12-27 · 最新真实构建与驻边对称修复

- #828 run51977912451 真实两 job success，完整源码门槛、Foundation 宿主回归、双 BGE CPU、Swift UI parse、Metal、iPhoneOS SDK27.2 Release 与唯一IPA打包上传均成功。外ZIP SHA256 `ed9c6508f0f52b4c202da86ad2a954ebc90d886e2db8d8cb0bd33ad1f53b8724`；IPA 136373594B，SHA256 `f45c394256afe0f58dc2ddbc9978986d6b3867841600dc4ed64cc9fded5f3254`，App/Widget build828 ARM64/min17、双隐私、Metal114796B及双BGE权重，双CRC过。唯一artifact17923633831，Library `libfile_7f05b5cd4fbc8191bbf75057ccb4c0e2` 已交付，不重复发#826/#828。未运行模拟器；真机签名、视觉、Duo与正式上架均未确认。

- #826 run51975483955 两 job 实际成功，唯一artifact17922889086，真实IPA 136374551B，SHA256 `4a2244df09e65c9ec01a44fedc8649df734a87cee5f5e1b87783ea7a7cfd7412`，App和Widget ARM64/SDK iPhoneOS27.2/min17，双隐私、Metal及双本地模型存在，unsigned；文件已交付。用户仍须真机验证视觉、签名及设备适配。
- 新一轮仅修正原来左侧额外28pt边距与外层返回命中冲突：真实竖胶囊12×48，44×60命中，左右等2pt；原生同一玻璃保持连续物理轨迹，边缘返回移到真实composer前景下层，保留原返回阈值与右侧正常行为、键盘与发送，不新增常驻提示条。不因修本项删任何#826动效。追加9种pane尺寸、左右全命中与中心镜像严格回归。中间源提交 #827 因没有最终构建标记，两个任务均 skipped（不是编译失败）；此轮显式构建标记只执行一个完整Release。完整CI/真机未过之前不可说已完成。
- 用户要求学习 Claude 官方前端审美。实际下载并审核 [Anthropic frontend-design Skill](https://github.com/anthropics/skills/blob/main/skills/frontend-design/SKILL.md)（Apache-2.0，Git blob a5333457c414d20d625f307df945842c0952ecc3）。学习设计方法，不照搬网页代码或Claude品牌，不执行第三方代码或泄露项目：先理解核心用户任务并定知序自己的色彩、字级、间距、层级和交互；拒绝模板化重复卡片/标签/图案；把主要表现力集中在有意义的状态转场和Mori人格，而非每处都动画。真实渐进模糊、独立圆形和R角等距、原生液态玻璃、Google/Gemini表达语言、可打断优雅物理与隐私说明不可回退。编译通过≠视觉已验，按用户要求不启动模拟器/自动演示。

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

## 12 月 26 日 17:18 · #819 最终合并候选真实验收（不是签名或真机验收）

- [#819](https://github.com/sleepy177/FocusClock/actions/runs/51926319118) `3a6416610b4eb05ea7a09b1a4325bd658b4a284f` 两真实job success；真实Apple Silicon Xcode27.2 build27B52/iPhoneOS27.2 ARM64 Release132s，source-only 51 Float uniforms及完整用户视觉/行为静态合同、真实Mac Foundation既有恢复/终止/任务/权限/轮盘/健康等宿主保留。新增336实际同源墙纸crop/scroll viewport/透明tile、423真实单玻璃手势速度/临界阻尼/连续反向含#817原严断言、4无空目标历史入口状态，79实际回复边界/自动路由及取消、115实际Mac CPU双BGE/前后台历史校准（中文512余弦1.0、英文384 0.99999964），ImageIO55/健康59+50+23、Activity52及已有其他宿主均通过。不调用实际用户数据/HealthKit/线上服务，不使用模拟器；Mac数学与实际设备编译不是GPU/真机渲染验收。
- 唯一真实 [artifact17903278825](https://github.com/sleepy177/FocusClock/actions/runs/51926319118/artifacts/17903278825) 已实际下载，外ZIP136092845 bytes SHA256 `fa2e7c44cc69f617ea3644a957fbfdbc06e0801035a0f42a27fe812e3c90f2dd`，两级CRC通过，唯一IPA136375983 bytes SHA256 `7d8d6e0347fd01f826f9e7d6e028f41fa9470dbb35fa85340fc46f0c42d55ab5` 与CI一致，App+Widget ARM64无签名/profile、1.0/build819、实际SDK27.2/min17、iPhone/iPad支持、双PrivacyInfo源值、五语15表135值准确、2个FP32真实权重与原包逐字节一致、原固定模型manifest和两准确MIT许可（两编码器共享BGE版权，另原生DistortionWavesKit版权）；Metal93664 bytes实际四shader入口，实际App原生UITextView/MoriComposerGlass及同源physics符号可见。已保存Library `libfile_4a8f5d2af5f481918c6c4a810ccf2148`，主Dot已实际向用户发owner Library链接与GitHub备用（`Sentinel_17a03071aeac819197a6b2980affc9b2`；超过20MiB原生附件限制，链接交付非直接附件）；#815中间未发、#816旧合同与#817严几何失败无包、#818设备job排队cancelled无执行/IPA，勿重复发旧候选。
- **物理设备验收待实测：** 58.867s及7.866s用户真实录屏未见版本号，针对源和视频的明确缺陷修正已编译。检查同一照片背景上下外侧真正连续、正文与Orb/Composer不重叠、键盘文字/发送/dismiss清晰、初入健康同时穹光过程中无黑矩形、真实卡片吸入、日期同一来源返回及R角、真实整栏长按→唯一竖玻璃→点回位、快速打断/滚动隔离与Reduce Motion；无空目标/无重复图标但独立删除/确认均保留。Mori本机可答始终本机，不提供手选模型；确需实际线上才经新范围/精准接收方明确授权，旧手动授权不足，拒绝保本机及历史；真实生产/隐私与正式AppGroup签名、设备Duo姿态、App Store gate独立，不能由IPA推定完成。

## 12 月 26 日 17:02 · 同一实际动作仅一个合适入口（源审计与有界修正）

- 用户明确「有些地方删除键和图案多余了」「可以保留一个」。逐查主App任务/记录 `NativeSwipeRow` 现代/17fallback互斥，每真实对象只一处删除入口与实际二次确认；Mori私史清除只设置按钮及必要确认，背景每张照片有各自独立x→确认垃圾桶（不同对象不是重复），专注当前任务旁x是解除选中、不删除对象。Widget/Live Activity不同系统家族动作各有实际功能，不合并/删除；保所有批准通知玻璃拉丝、编辑/完成/删除及真实确认、AX、用户数据权限。
- 已证最小项：Mori初入健康且毫无历史时，原左上切换按钮的动作只滚到已显示健康，无第二目的地；`FocusMoriHistoryControl`按真实有历史/显示对话才显示此入口，overlay使球/正文几何不跳，有新真实历史入口恢复；保关闭、明确授权及原上/下布局。新建任务同一按钮plus+标题+尾部chevron，保前二元素、匹配来源及原展开动画，仅撤重复方向图案；任务汇总标题纯装饰checklist去掉，设置真实已保存反馈保文字及淡入，不另加重复勾；同一设置区原有`moriHistoryHint`两次，保真正清除旁完整范围及确认/其他权限，仅去展开中的相同一份。
- 按确认的克制范围，#816旧源码合同失败，#817合同修正后真实Mac物理验证暴露零时间精确矩形 round-off；#818 `821d8cb509e34e73b454e0a7e0f58707a017995f`保原严格合同并修正零时间/合法presentation矩形原值传递，实际[run51924313590](https://github.com/sleepy177/FocusClock/actions/runs/51924313590)模型准备成功、设备job排队后cancelled，steps:null、无IPA，不能归因产品代码。仅此一次合并最终候选，原严格宿主断言不删、不重复启动#818。新四种真实Foundation状态、静态删除各入口、任务原生匹配与无冗余图案合同；不改变任何硬件/系统能力、真实功能、动效源或权限，不模拟器、不重复发半成品。真实设备验收仍必要。

## 12 月 26 日 16:34–16:45 · 第二段真实录屏、单玻璃物理与自动隐私路由（本轮待完整CI）

- #815实际[run51922372324](https://github.com/sleepy177/FocusClock/actions/runs/51922372324) 源 `b8f431e2b183810d3d7741ddd59a6bd0317d33d3` 已实际通过全部native source-only/真实Mac Foundation、双真实CPU BGE、Swift/XcodeGen与iPhoneOS27.2 Release；随后用户新的实机录屏与明确修改要求，**中间#815不交付**，待最新完整候选。仅此一次后续实际价值修订，不重复无关构建。
- 第二段实机7.866s浅色录屏，协作者实际6fps逐帧看：0–0.5秒只有小横划、原栏极难辨；0.75–1.5s长按横形空壳，1.5–2.5s横壳与极细右侧竖线/灰色重影并存，竖条渐至不可见；3秒回位又见独立壳，4秒正文跳/穿越顶部，约5.75–末尾重复。实际旧源两个条件玻璃实例合成/Anchor生命期可重叠、折叠时仍能发起长按但缺真实目标、scroll与gesture未严格隔离。#815已分离玻璃前景/实际viewport，但另有清晰可证的双条件实例问题；用户16:34明确「长按输入框，不要加个条」「模型自动分析切换，不用给用户选择」，16:35明确「动画要优雅，不要线性动画，根据现实物理规则做一个非线性」。新要求覆盖更早的常驻小grip与阅读自动折叠/手动模型菜单；保真竖条，不把驻边竖条误删。
- 实源单一稳定原生GlassEffectContainer只绘一个`MoriComposerGlass`，动态真实同心尺寸/位置，保持独立前景和实际键盘/文字/发送/停止；真实未编辑UIKit输入长按由UILongPressGestureRecognizer识别（编辑中系统选词/IME/短按及独立按钮保持原生）；真正空白栏表面共用物理轨迹，VoiceOver同实际输入器提供驻边动作，不增可见grip。原额外小横条、滚动自动隐去及拖动预画独立竖线删除。单材质真实纵向12×48透明玻璃体加克制实际对比边缘、轻光，44×60独立透明命中；无第二横壳，点击回位原栏。
- 真实跟手用当期手指坐标即时响应，靠近目标才随空间smoothstep连续收窄转竖；放手从实际时间戳估算速度，临界阻尼解析方程`MoriSingleGlassFlight`求同一矩形中心与尺寸（非线性时域），在0.64秒精确落位；返回途中透明命中跟着实际presentation frame，长按打断从同一真实采样位置继续，用户Reduce Motion直接清楚到位。只真实拖动/settling锁正文滚动、冻结原布局预留，真实返回再给输入空间，不以强制scrollTo掩盖。两段实际录屏的其他第一轮修复保留（不是新旧效果替换）。
- 取消前景手动模式/模型选择与其重复说明；实际BGE双本机向量模型先执行真实语言/意图与完整context判断，直接问候/编辑建议等当地可答即停留设备；长句超限/域外/真实模型不足才考虑线上。新`MoriAutomaticRoutingPolicy`只有确需且当前规范HTTPS recipient、原recipient同意、**新的自动辅助权限**全部匹配才可线上；即使旧手动选云时曾同意也不能默默扩大。首次确有必要才说明真实Cloudflare/DeepSeek（或实际自定义接收方）、本次及以后本人主动发出确需消息、最多20条同recipient在线上下文，连接IP/可能保留/未验证期限、不附Health/任务/专注/本机消息、可以拒绝而保本机建议或撤销。之前明确设备端选择、拒绝/撤回、不同/无效recipient均不传。真实同意先本地记录；线上前只给**当前最新确切ID**标记实际recipient并再次持久化，发送和回调前再核活跃请求、当前授权，之前未经同意本机或其他recipient记录永不上传，不自动重试/调用其他服务/造任务。等待权限不是AI思考；旧真实历史保留，存档、取消、早期健康备份限制不变。未调用真实服务；不声称账号/Worker正式可用。
- 新实际Mac纯Foundation物理时间/速度/端点/中断反例、自动授权门槛与旧同意隔离、双实际CPU reply decision和旧记录隐私回归、完整iPhoneOS27.2 Release后才交付。仍无模拟器/新录像/主分支/真实数据／网络/签名发布；两段真机用户反馈为行动依据，修后必须真实用户再次核对浅/暗/照片主题、键盘/IME/滚动/对话/驻边反复中断、选择同意/拒绝及核心原动画。

## 12 月 26 日 16:18–16:35 · 用户本次58.867s真实设备录屏纠偏（源码候选；待真实CI与再次真机）

- 主Dot与唯一源码协作者实际查看用户发来的512×1112 / 30fps / 58.867s实机录屏（未显示build号，不猜为#814）。5–6fps密帧复核：0–7s顶状态栏下有连续明显不同色横条，主页/洞察底部内容与Dock发生覆盖；约8–25s真实日历和周行展开，在约22–23s可见侧移、返回回弹及亮蓝反光；26–31s **Mori入口、退出期间**健康卡变为黑色平直方块/十字边缘、静止恢复圆角；35–39s真实键盘出现且输入/候选、发送键颜色发生变化，输入/按钮几乎不可读，授权按键被玻璃覆盖，收键盘时文字跑到玻璃外；32、34、40–58s聊天内容穿过顶部角色/控制/状态栏、末尾被输入覆盖，42、54s见短时独立灰色玻璃体（具体手势未知）。39–40s真正接受发送后实际健康卡潮汐拉伸、弯曲和吸入已经出现；保留这条物理运动，不能误当成入场错误后删除。用户追加「年还是哪的退出有硬切遮罩」「按钮不是跟随同心圆」，不猜单个页面名称，按画面实际日/周/月进入单日详情、返回和当前真实源码纠偏。0–5s此实机计时进入灵动岛再回App实际一致，此有限事实不扩张为全部签名、小组件或Duo验收。
- 实源根因：#814 `contentMargins` 只给初末滚动位置留出空间，但全屏 `ScrollView` + 顶/底overlay仍允许实际正文穿过控件；原Composer把实际UIKit文字/发送/收键盘和可被系统提升到不同绘制顺序的玻璃放同一GlassEffectContainer，录屏显示键盘功能存在而可见前景被光材质压在下面；源内多个同照片aspectFill随不同安全区/键盘/原生sheet的GeometryReader尺寸重新裁剪，色条是该拼接风险（实机像素仍待核）；有限健康tile portal shader旧 `clamp` 将圆角边缘不透明像素重复至采样边界，和实机入口方块吻合；日期原生系统.zoom同时又放置全页自定义边缘返回手势，日选态预先变色、透明cell作匹配源及华丽局部pulse会干扰捕捉。不能从屏录独断每个底层渲染器或手势。
- 修正：主Tab、Mori消息/健康与单日详情设置真实非遮挡布局viewport，依据实际已测header、输入/grip或Dock高度与当前键盘，一般滚动不画进控件；真接受后物理健康吸入才允许临时overflow，既有eager grid、唯一中心、Metal逆映射、眼睛和44刻线保持。输入、placeholder、发送/停止/键盘dismiss、真实mode披露与焦点IME保留唯一UIKit实例，前景独立于只含装饰的native GlassEffectContainer；真实Anchor几何确定底/竖条同ID材质位置，只有真实held/park/return使用native matched，普通阅读收起不生成悬空blob。返回停靠立即恢复正确底部空间；窄/短时真实orb尺寸适应，常规126原样。
- 同一窗口全图采样坐标适配主/折叠/键盘与sheet，实际外侧top safe/bottom gap/home仍按原范围。照片边缘使用实际已选原图的两个原生模糊半径7pt、18pt与平滑alpha渐隐，不是灰色遮罩/贴图替代，局部源overscan+实际window crop防止额外全屏blur纹理；纯色仍原生Material及系统Reduce Transparency。穿透文字不能以粗遮罩替代实际viewport。健康有限tile用透明44pt overscan、真实采样42pt界与透明越界处理，保持真实色散/潮汐、原曲面连续，背景完整光场不删。日期保留新建任务原生matched zoom路径，现代OS交给系统唯一返回手势（17旧fallback），真实日期圆/周行作为源，等实际dismiss才应用选定态，tap反光改局部克制弹簧；原生ConcentricRectangle真实容器圆角支持用于返回/日期前后/Mori边缘，独立44pt热区。Apple [同心](https://developer.apple.com/documentation/swiftui/concentricrectangle)、[系统Zoom](https://developer.apple.com/documentation/swiftui/view/navigationtransition%28_%3A%29)、[GlassEffectTransition](https://developer.apple.com/documentation/swiftui/glasseffecttransition)已核公开API。
- 离线不具备通用生成功能，保留真实双模型和长句完整性/域外弃答；感谢、简单问候和实际任务编辑入口得到合适回应，同一连续域外提示先给具体可选问题与自主联网说明，随后简短询问真实需要，非反复大段模板。任务入口仅建议真实编辑器，明确用户确认保存才会建任务；否定请求不提示。最近一条**明确本地助手回复**只用于本机缩短重复声明，不送线上，保严格recipient consent、历史和已存内容，不自动执行/联网、不使用录屏中的任何私人消息或健康数据做fixture。
- 仅work/mori-life-system，main固定；所有已接受动画（主题环、通知胶囊拉丝、真实新建任务共享曲线、Mori穹光与同球、真吸入、入停靠流光、主四Tab无扫光）、iOS27.2实际构建平台及min17、Duo真实保留区域适配不回退。新Mac纯Foundation合成几何、实际双模型CPU local测试与静态合同 + 一次设备SDK Release待真实结果。未模拟器、未生成新录像、未真实外网、未Worker或数据迁移。签名设备需再验真实照片顶/底持续平滑、三种日期来源按键/交互右滑可打断、各肤色主题与键盘输入/发送/授权可见不重叠、真实健康入退/吸入无黑块、思考/离线回应；不可凭构建宣称视觉通过。

## 12 月 26 日 15:36 · #814 真实统一SDK27.2、Duo本机源适配和物理边渐进模糊实证

- Source `18d410a70567c54d4cbcd63752f52027af07bf98`，[#814 run51915587568](https://github.com/sleepy177/FocusClock/actions/runs/51915587568) 两实际job terminal success。真实标准 `xcode-27` runner **arm64**、正式 **Xcode27.2 build27B52、iPhoneOS27.2**，实际设备Release **BUILD SUCCEEDED 142s**（无具体编译warning，仅匹配destination通告）、真实打包两端Info SDK27.2/最低iOS17与新增iPhone左右横向声明逐值通过。58份完整本地source-only旧合同及新SDK/Duo/edge、真实Git逐blob一致；真Mac原恢复/隐私19s（#812原31 raw删除/30普通allowlist导出、#811计划25等）、原206几何/151控件/26轮/55真实五语CoreText及**新增114实际Foundation局部折缝/相机/重展/侧栏几何、14实际外边frost（键盘/停靠/side/返向覆盖）**4s，在线67另3s、终止/前台声52另2s、真实ImageIO55另3s、健康59+50+23另2s、两真实Apple Silicon Mac CPU BGE/私有历史101另10s、Swift parse2s/XcodeGen实际过。中512 cosine1.0、英384 0.99999964。无模拟器/录像、真实个人数据、网络服务或真实Duo hardware测试。
- [实际 artifact17900165063](https://github.com/sleepy177/FocusClock/actions/runs/51915587568/artifacts/17900165063) 外ZIP136065219 bytes SHA `54f1eb7bae457b08e4ab9300bea523683c45de791b454e3fbad1abaafb7b9660`，双ZIP CRC、唯一IPA136347516 bytes（136.35MB）SHA `3c2ea215b5a9c6cef25a488db230773a8f9cf1fa2ccd03d376d11fcf7abb046c` 与实际CI log吻合。两真实ARM64无sign/profile、1.0/build814、实际 `DTSDKName=iphoneos27.2`/min17、iPhonePortrait+LandscapeLeft/Right及iPad原四方向、两端仅arm64必需/iPhone&iPad/无强制HealthKit/ATS exception/后台常驻。实际两PrivacyInfo逐值、15表135值、Metal93036并含实际`moriParticleVertex`/`moriParticleFragment`/`moriCardSuction`。双模型真实FP32 weights94110080/132366720与#813逐字节SHA**完全相同**（中`cd49feaf5edccdf2707fcfa5ec18e528701bff16baf0caacdd0d35a2b70cade4`、英`3f1453c62aeb8d5dcc06b1aa6c659cb2ea122c0f5027a8254323504301fc8e25`），512/384 metadata、28 prototypes、96 IDs/mask、原manifest/calibration/原型及双MIT与#813完全相同。实际两AppIntent四项绑定、前轮普通导出与五语权限/离线不足/删除提示保留；主App实际Mach-O新 `FocusDuoSceneContent`1、`toolbarVerticalEdge`5、`reservedRegions`2、`FocusVerticalDock`118、`displayScale`11、`scrollEdgeEffectHidden`10，旧 `MoriNativeComposer`300、`MoriParticleView`263、`MoriAppearance`267、`FocusFloatingChromeFrost`243、`FocusHourlyColumnsLayout`9、`privacySensitive`1775等，Widget不含App独占Duo编辑布局、Host-only合成fixture不入包。实际字串命中不等于调用数量或设备手感。
- 本轮实际升级成功并加入iOS27.1+条件原生ReservedRegion（active occlusion/division）及真实系统toolbarEdge；平展无保留区用全可用范围，半折稳定单一交互pane避实际不可用区，背景贯穿/不用第二套状态，原普通底Dock保留、实际side edge才启用原生glass竖栏；具体为安全自适应（未声称双pane优化已完整，更未认证系统Bar controller实际手感）。实际永久动画源与NativeSwipeRow/任务共享转场/主题环/Mori同球材质/44刻线/健康吸入/单编辑器和正反停靠保留；渐进范围收窄至真实物理边界（不再整标题/Orb/Input/Dock覆盖），两真实Material渐层只需实际内容经过控制外边时出现；键盘无整height，实际外8pt及home；侧栏外用实际侧safe。签名真机普通iPhone/iOS17+、iPad与Duo外/内/书式桌式半折/分屏/旋转含动态实际计时、编辑、键盘、所有原动画及edge手感验收未完成；不可冒称真机Duo“完全适配”或发布Duo徽章。
- 本轮同步两个设计参考（用户UX业务目标标题可推导原则、未完整读视频；Smooth Option Switcher真实README/SKILL/授权边界，不照搬），主任务以实际成功计时和自主恢复、可选健康/Mori为首，不默认追踪/线上。真实IPA已存Library，主Dot确认实际向用户交付一次；不重复发#813/#814。artifact实际到期2027-01-09T07:33:18Z。未改main/Worker、正式签名账号/生产/隐私公开政策/旧健康备份及大陆独立门槛仍待。

## 12 月 26 日 15:25 · 统一真实SDK、Duo原生边界适配及物理边缘渐进模糊（本轮源码，待实际CI）

- 用户15:15问Duo适配，随后明确允许统一升级SDK但“动效动画啥的不能少”；15:18再次指定渐进模糊真正只在状态栏以上与输入框/Dock以下。真实已交付#813 IPA主App Info.plist实际 `DTSDKName=iphoneos26.5`、`DTXcode=2660`、min17、UIDeviceFamily[1,2]、iPhone仅Portrait/iPad四方向、无UIRequiresFullScreen。实核 [Apple Duo准备](https://developer.apple.com/iphone-duo/prepare/) 及[设计规范](https://developer.apple.com/design/human-interface-guidelines/designing-for-iphone-duo)：26 SDK包可运行，但外屏内容避开状态栏、内屏居中有留白；27 SDK动态扩展大部分内屏；27.1+才完整显示与系统纵向bars，横/竖及分屏/半折实际硬件保留区需适配，现#813绝不称已优化。
- 真源36份非测试Swift静态：已有GeometryReader宽高、FocusVisualGrid宽度规则、窄/AX任务/历史/日历/时段、实际Mori键盘安全区/尺寸观察及停靠恢复、真实UIKit单编辑器与健康格；没有UIScreen.main.bounds、依据设备型号/屏幕orientation的布局判定，实有 `MoriParticleView`旧全局UIScreen scale fallback。真实主Dock原固定底部58pt、原chrome仅上下预留，Mori以整块矩形定位中心/停靠，未使用系统ReservedRegion。源视图和实际UIKit/App生命周期需保状态，非只换SDK字符串。
- 已核[GitHub Xcode 27 GA公告](https://blog.github.com/changelog/2026-10-15-xcode-27-runner-image-generally-available/)、[标准arm64 runner清单](https://github.com/actions/runner-images/blob/main/images/macos/xcode-27-arm64-Readme.md)（20261216.0451.1，公版 Xcode27.2 27B52 实列 `/Applications/Xcode_27.2.app` / iphoneos27.2，27.3仅RC不选）与[Apple Xcode要求](https://developer.apple.com/xcode/system-requirements/)确支持iOS15–27编译/17+设备。新CI只选正规standard `xcode-27` 原生Apple Silicon、明确公版路径与actual toolchain/arm64/27.2 assertion，原Intel runner用27不可行；Mac Host实际CPU改原生arm64，其余真实存储/隐私/双模型/Metal/XcodeGen已定hash/Release回归均保留，无Rosetta/模拟器。部署仍17.0、原Swift语言模式保持；实际包装验证DTSDKName与min17（待运行真实确认）。
- 源更新 iPhone支持左右横向（iPad原四方向保留）；iOS27.1+使用系统公开 `toolbarVerticalEdge` 确认实际侧边，`GeometryProxy.reservedRegions(kind: .division/.occlusion)` 获取活跃折缝/遮挡本地frames（Apple已包含interactive margin，[ReservedRegion](https://developer.apple.com/documentation/swiftui/reservedregion)）。新纯Foundation `FocusReservedViewport` 从当前合法候选区域减真实障碍、选足够且与系统侧边协调的安全pane；平展/普通屏/无保留区域始终完整空间，半折维持一棵相同的真实交互/任务/聊天、padding而非替换root，背景延伸另一侧；非两套页面或双球、不假称丰富双pane完成。系统侧边要求时专用原生SwiftUI glass四真按钮/符号、44pt、同四Tab真实选择与直接切换，空间不足原生菜单/垂直滚；普通底部原生UITabBar、页状态/滚动、独立日期/新建任务与通知/计时环/Mori原动效保留。此为**实际系统edge引导的自有原生rail**，不是已真机认证系统Bar controller完全重现；实际所有姿态/相机/键盘/铰链仍待验证。Mori改当前window环境 `displayScale` 与现实trait回退，原shader/渲染器、帧回调、动画/吸入/停靠交互保留。
- 渐进模糊真实旧#813为 `FocusFloatingChromeFrost` 两层原生Material渐变alpha、实际scroll coverage、无碰触或正文mask，旧位置却是顶部**整header+safeArea+44–120 feather**，Mori更包含整Orb header，底部整Dock/输入框+feather，因此与本次用户指定外侧范围不一致。现物理边缘纯政策：顶只当前实际status safe area，底为实际Dock下物理home区或真实底部composer下面8pt空隙+home区，键盘聚焦只8pt，不误把键盘335pt当home区；无下方控制/已贴边时不生成底带，系统要求侧Dock时只实际对应side safe area。不在正文、标题、球、输入和按钮上盖渐变。保同双真实Material渐隐，显式系统Reduce Transparency才无透明替代；真实scroll经过完整前景高度到达物理外侧才渐变、返回消失。主/洞察sheet/Mori使用同政策，真正滚动内容可扩展container系统safe area，前景仍独立键盘安全且保content margins，Mori真实健康吸入时原temporarily hidden frost不变。没有改角色光、glass拉丝、波/思考44线/选色、主Tab硬切/通知事务。
- 新Mac纯几何实际测试覆盖局部相机/折缝两向/多宽/半折回平展/遮挡与side rail最低真实物理宽；真实边缘上/下/side、无safe、键盘、停靠及正反scroll外侧才出现；旧source合同与实际双模型/文件都继续。同一真实device Release、IPA内实际SDK需实证后才交付。当前#813已实际交付，不重发；此轮未模拟器/实际Duo/真实用户数据/Worker或main。不宣称新SDK已实际编译成功，也不凭宿主几何证明真机动画无退化；正式签名/真实Duo及普通机iOS17+验收待核。

## 12 月 26 日 15:14 · UX「业务的命门」参考与知序首要目标（仅设计/验收同步）

- 用户分享 [will聊AIUX《UX高手做设计先找到业务的命门》](https://b23.tv/hn7ET8y)，对应[B站原页](https://www.bilibili.com/video/BV1WuTi6tE78/)（2026-07-02）。主Dot实际仅检索到标题/作者/发布信息，LinkDigest免费额度已用尽，公开页没有可核课程总结，**未完整观看、未取得逐字稿**。以下是由标题出发，结合用户既定知序目标形成的项目自身设计判断，并非视频作者的具体课程观点或原文。
- 知序首要业务价值是让用户毫不费力地开始真实有效专注，可靠地暂停/恢复/结束并看到真实记录，逐渐了解适合自己的节律；不是让停留时间、功能/动效数量、在线调用次数或健康授权率最大化。计时、恢复、真实任务归属、数据可控是基础；洞察与可选Mori/健康若能减轻用户决策负担、尊重自己的选择才有持续价值。保留用户明确认可的原生主题环、玻璃、自然展开和定稿Mori，动效用来表达真实操作/状态，不为追逐新参考做无根据重设计。
- 将该业务标准落实为[Interface-QA](Interface-QA.md)和[签名真机发布验收](Release-Candidate-Plan.md)的主任务路径：实际首次打开且不授权健康/线上，能直接辨认并启动成功的真实计时、清楚时长和任务归属；后台/重启后可靠恢复，结束事实正确；无障碍及离线可用、用户能跳过/撤回非必需功能且不受惩罚；本人需要时从真实洞察/Mori选择适合的下一轮。仅在本人选择的合成真机测试或明确获准反馈中观察实际操作步骤、耗时和失败原因，不添加默认事件追踪、分析SDK、隐私数据上传、权限诱导或假成功。不声称这些真机验收已经通过。
- 本轮只写必要共享文档，最近设备源仍 `78b7d3deed2746e7f1d6c77731ec915054ded309` #813（真实完整IPA此前已交付），不改变产品代码、权限、线上或数据，不触发构建/模拟器，不改main。原用户视觉、签名与正式提审门槛不变。

### 15:14 · Smooth Option Switcher（原README/说明已查，合并同次文档更新）

- 用户提供 [zhoulinhua0-star/smooth-option-switcher](https://github.com/zhoulinhua0-star/smooth-option-switcher)。主Dot实际核对仓库中文 [README](https://github.com/zhoulinhua0-star/smooth-option-switcher/blob/main/README.md)、[SKILL.md](https://github.com/zhoulinhua0-star/smooth-option-switcher/blob/main/SKILL.md) 与 [references/README.md](https://github.com/zhoulinhua0-star/smooth-option-switcher/blob/main/references/README.md)：真正互斥父组选项保持在场，等宽的指示器移动；快速反转中断应连续，子组选中值、文字、实际状态及层级同步；键盘、Reduced Motion、窄屏/长文字/快速反转要验证。示例Free/Premium→Monthly/Annual是嵌套组选项，不套到无层级关系的独立按钮。MIT覆盖作者原创，参考中视频还原/第三方CSS片段权利归原作者；只学习设计原理、不安装外部Skill、不复制素材/代码片段、不引入Web/CSS或第三方库。
- 源码对照（实际Git `ContentView.swift` blob `53b5cfaee0c6285697ab84cd67076e0a1f925bc9`，产品仍#813）：专注正/倒计时 `modeSwitcher` 普通原生SwiftUI segmented；frosted fallback等宽两项常驻、所选Capsule同一`matchedGeometryEffect(id: "frostedModeThumb")`、最小44pt热区；窄/AX提供原生menu。真实 `switchMode` 先协调Widget owner及任务存储、拒运行/暂停时改模式或失败写入，随后已有0.28s snappy、Reduce Motion无显式动画，普通时长偏好保持。洞察日/周/月已用绑定同一个 `statsRange` 的原生segmented/menu；切换只更新真实范围/关闭失效日期详情，原实际 `statsAnchorDate` 不因该observer被重置；日/周/月的日期原生同源展开和用户喜欢的新建任务曲线保留。四主Dock真实 `Transaction(animation: nil)` + `disablesAnimations` 依用户要求硬切，无页面扫光。
- 现未从这次静态审查找到足以证明普通互斥组选项必须重做的具体错误；动画快速中断、等宽视觉/真实文字、长标签/键盘/VoiceOver及系统Reduce Motion仍按签名真机路径查，而非假称原生系统动效完全与该参考一致。只有真实可证任务问题才后续修改；本次不改App代码、不构建或模拟器。

## 12 月 26 日 14:18 · #813 等差/等比参考后洞察排版真实回归与验包

- Source `78b7d3deed2746e7f1d6c77731ec915054ded309`，[#813 run51906714598](https://github.com/sleepy177/FocusClock/actions/runs/51906714598) 两真实job terminal success。58份完整本地旧静态及新实际Layout/历史/周AX合同与真实Git tree逐blob一致，真实Mac原恢复/隐私48s（含#812原31 raw删除/30 allowlist导出及#811旧计划25例），原206几何/151控件/26普通轮及**新增55实际Mac CoreText五语与Foundation布局**4s，在线67另6s、终止/前台声52另11s、真实ImageIO55另8s、健康59+50+23另5s、双真实Mac CPU BGE/私有历史101另20s（中512 cosine1.0/英384 0.99999964），Swift parse5s/XcodeGen实际通过。真实Xcode26.6/iPhoneOS26.5 ARM64 Release **BUILD SUCCEEDED 340s**，无具体编译warning（仅xcodebuild多个候选destination提示）。
- 确切真实Mac度量10pt：示例五语“12小时59分”53.52pt / “12h 59m”41.44 / “12시간 59분”52.57 / “12時間59分”53.52 / “12 ч 59 мин”58.18。24pt同例122.39 / 92.03 / 121.44 / 122.39 / 125.81pt。旧320pt常规设备源逻辑给单列15.75pt，实际度量支持必要修复；新统一实宽+2pt的12柱、固定5pt间隔和2pt内边、短值且足宽318pt仍可不滚、只实际超宽用已有横向滚动，真实SwiftUI Layout自身负责当期iPhone字体自然宽度。真实Mac字体并非iPhone实际UI测量；55例含边界/横向等距、AX、实际旧250pt历史门槛，保用户全部固定视觉。周仅AX字体使用系统ScaledMetric及窄布局换行，普通10/11不改；历史两入口沿原NativeSwipeRow、原ID和四内容隐私。详细[参考和实际物理验收](Interface-QA.md)。
- [实际 artifact17896680270](https://github.com/sleepy177/FocusClock/actions/runs/51906714598/artifacts/17896680270) 外ZIP136009242 bytes SHA `3a3c762cd63b5f588d9cf009cc99df3d4ecb6fe0c08bd2330c743c41f97d57b7`，双CRC全过，唯一IPA136286987 bytes（136.29MB）SHA `f993019525493967a974d5393a367f345e09a44d743a5455832aeca9e33e118c` 与实际CI完全一致。两真实ARM64未签App & Widget 1.0/build813、两PrivacyInfo/15表135值逐值/Metal93004/双FP32 BGE模型 weights94110080与132366720、512/384 metadata/28 prototypes、双MIT；前轮#812真实App-only系统fileExporter/五语以及现两真实AppIntent四项绑定/用户数据与隐私、五语、ARM64 tagged Swift小字面全部回验。新App-only实际Mach-O `FocusHourlyColumnsLayout` 9、`ViewThatFits` 78、`weeklyAccessibleDateSize` / `weeklyAccessibleDurationSize` 各1、`statsRecordRows` 29、`hourlyChartColumns` 5字串命中，Host-only五语字宽合成fixture/日志无入包；纯Geometry helper真实Release编译优化不保留独立名称，源逐blob及实际Host校验证据独立存在，不将符号匹配当调用/绘制次数。两端iPhone/iPad/仅arm64强制、无强制HealthKit/ATS例外或后台常驻。真实完整IPA已存Library且主Dot确认实际发送用户一次；artifact实际到期2027-01-09T06:14:34Z。勿重复发#812或#813。
- 用户13:55链接的实际公开前30秒/后段未核及适用排版准则已写入同共享文档。真实签名设备五语/长短值与宽/窄/AX、垂直横向滚动、历史长文字和等高玻璃往返、实际点击/物理R角/手感待测，未模拟器/真用户数据/Worker/network。正式App Store签名、实际公开政策、生产、旧健康备份及大陆独立门槛未改变；本轮到干净边界，不为小参数或文档额外构建。 

## 12 月 26 日 14:02 · 新设计参考与洞察真实可读性审查（源码实现，待实际CI）

- 用户13:55分享 [will聊AIUX《UI设计中的等差与等比思维》](https://b23.tv/hmHZEVm)。主Dot实际查看公开B站预览前约30秒：14/18/20的增量不稳定，25%等比扩展作为拉开字号层级的例子，对照间距及留白；后约35秒有登录限制，未核完整内容。结合原瑞士网格与R角、层级、自主阅读原则：间距在同类栅格用稳定等差（4pt步进是可选基准，而非所有现存值必须整除）；字号可参考约1.25的视觉层级比例，但优先使用系统Dynamic Type、光学字号/字重/语言与可用宽度；内外嵌套的R角依实际inset及同一轮廓关系，44pt实际触区不缩水。不是套机械数学/改用户认可美术。原FocusVisualGrid 20/22/28及520/560/640宽度按容器自适应，Settings、Task、洞察、Mori既有边距/圆角层级，底部Composer公开ConcentricRectangle与同势轮廓，通知行实测高度/等高Glass、原生共享展开、计时主题环、Mori真实44刻线与穹光/吸入/竖条柔光保留。本轮不凭来源标题假装读完整、不截图、不强行量化每个已有半径。
- 具体真实源码发现：洞察月内完成时段分布为12个2小时区间，旧普通宽度只有内宽<240或AX才横向滚动；320pt窄机减两侧20pt与Card 16pt后248pt，旧5pt列间距/2pt内边距后每列仅15.75pt（(248−59)/12），多语长时长在普通图实际被迫缩小/截断。现原生SwiftUI `FocusHourlyColumnsLayout` 以 `LayoutSubview.sizeThatFits(.unspecified)` 测量**当前真实文本的自然宽度**，同等列宽/共同底基线、原5pt间隙、2pt边缘及原数据/柱形、主题色、真实完整时长/12条VoiceOver身份不变；仅 `ViewThatFits(in: .horizontal)` 判断自然宽度装不下采用已有横向ScrollView，够宽时保持原完整图，不按某设备名盲目强制滚动。不把文字缩成同形但不可读；AX保原宽裕下限与系统字体。依据 [Apple LayoutSubview.sizeThatFits](https://developer.apple.com/documentation/swiftui/layoutsubview/sizethatfits%28_%3A%29)、[Layout ideal size](https://developer.apple.com/documentation/swiftui/proposedviewsize/unspecified)、[ViewThatFits](https://developer.apple.com/documentation/SwiftUI/ViewThatFits)。
- 具体另一处：洞察日/日详情中的历史行原始HStack在窄宽/大字号仍强制title/日期/归属/时长单行且时长优先；同版用户认可任务已在实际row width<250或AX采用垂直层级。现历史两入口同一原NativeSwipeRow、同一真实row ID/删除事务、四内容隐私标记/AX真实完整标签，只有该条件采用可换行的纵向日期/标题/时长分层，普通宽保持原位置、色条及边距；测量实际行高继续驱动同高玻璃Delete，不另造贴图或缩触区。周7条横向柱及日月共享转场不变；AX日期/时长固定10/11旧字体改系统ScaledMetric且紧凑列可换行，普通10/11不动。
- 回归保原完整source-only与Foundation恢复、隐私删除/导出/BGE/模型；新增真实Mac CoreText五语10/24pt合成字体宽及12列同轴边界、短标签足宽不强滚/窄标签不截/AX与非有限输入、历史与任务250pt门槛。未运行模拟器、渲染UI或真实用户数据，Mac真实字体仅宿主度量，真实iPhone SwiftUI布局需按签名物理设备验证（窄/常规/宽/iPad分屏、五语/最大Dynamic Type、月图指针/横纵滚、两历史等高的通知往返及确认、完好原普通下原生交互、深浅主题/R角）。仅此有实际源缺陷合并一次正常device Release，待真Mac/设备SDK与实际IPA；#812已发不重发，main/Worker/账号/生产及正式提审门槛不动。

## 12 月 26 日 12:10 · #812 本机数据控制、真实raw删除及恢复证据验包

- Source `227892b56cc31ec547a59eca6fb6065f3acb127d`，[#812 run51893668132](https://github.com/sleepy177/FocusClock/actions/runs/51893668132) 两实际job success，58份完整本地静态+真实Git逐blob一致。实际旧Mac host46s（新增 **31例真实Foundation原始owner/有效闲置不同、重开状态、真实终止/legacy/损坏/不同ID不动及实际canonical删除**，**30例真实allowlist JSON、缺旧值不伪造、实际原文件/偏好只读、损坏/链接/目录拒绝、仅全同字节安全重复暂存**），保留先前真实25旧Widget Start；几何206/控件151/轮26另8s，在线67另10s，终止/前台声52另5s，真实ImageIO55另9s，健康59+50+23另5s。在真实Mac CPU双模型及对话 **101例**（原87增加14）39s，中512/source cosine1.0、英384 0.99999964，原意图/短语/域外/超上下文五语、取消与本机同步，以及新真实安全UUID普通文件完整预检、非UUID/链接/目录故障、显式清除实际删除失败、晚到暂存残留结果与空canonical重新读不复活均通过。Swift parse7s/XcodeGen及实际Xcode26.6/iPhoneOS26.5 ARM64 Release **BUILD SUCCEEDED 334s**（无具体编译warning，仅xcodebuild多候选设备destination提示）。无模拟器、真HealthKit/Widget/网络或用户真实数据。
- [实际 artifact17890958815](https://github.com/sleepy177/FocusClock/actions/runs/51893668132/artifacts/17890958815) 外ZIP135996237 bytes SHA `e31641d32fb34542fb1205538cc9b193838d09e14bb76f167cb49c078ea9ec88`，双CRC，唯一IPA136274198 bytes（136.27MB）SHA `45e1268775b39a19a58ede3350c5315fc18b329bce66129f318b86a0f81841a0`；两ARM64未签App & Widget实际1.0/build812，双PrivacyInfo、15表135值逐校、Metal93004、真实双BGE FP32权重94110080/132366720及512/384 metadata/28 prototypes、双MIT；两实际AppIntent metadata四动作维持#811（绑定Start hidden唯一参数、原当前Shortcut无参数discoverable）。新增真实App-only `FocusPortableDataExport`、`FocusDataExportDocument`、`FocusDataExportControl`、公开 `fileExporter`、按钮accessibility ID及五语导出/历史删除未确认/Mori晚残留实际二进制逐值，Widget不存在，Host合成私有canary不打包；旧五语隐私/健康/在线失败、真实SwiftUI符号及ARM64小String字面回验，iPhone/iPad只要求arm64、无强制HealthKit/ATS例外/后台常驻。Library已保存此次真实完整同一IPA，**主Dot确认已实际交付用户**，不重复发#812/旧包；实际artifact到期2027-01-09T04:09:16Z。
- 真机系统文件保存/取消、AppGroup实际raw与重启/锁定存储、通知/材质及系统备份保护、签名distribution archive、公开政策/生产服务/旧混合字段及既有备份、大陆发布独立门槛仍待，11组[真实发布候选测试](Release-Candidate-Plan.md)已同步。未对真实用户数据、健康或旧备份作任何迁移/删除（合成仅在宿主sandbox），未改变普通备份默认、未模拟器/线上/Worker/main。用户11:37说不用6.3，继续正常可用模型，记入AGENTS。只在有新确证重大问题时继续，不为重复构建发包。

## 12 月 26 日 11:59 · 发布候选用户数据自主权与实际删除边界（原源码实现，实际结果见上）

- 用户11:37明确「不用6.3，继续开发」，当前正常可用模型继续，取消旧6.3优先/重置重试要求；不尝试绕限或冒充不可用模型，同分支单线写。此前#811真实候选已交付。本轮实际审查了本机历史/任务/对话/图片存储、原子写、共享raw与有效owner、显式清除、旧备份风险及现有设置隐私入口：不访问任何真实用户数据，不调用线上服务/Worker、不改main或签名/发布。
- **真正删除竞态**：原洞察删除先ack对应journal，但shared readForMutation可能因该journal显示effective idle，而真实raw仍是相同ID active/paused或旧未restage end。若历史已写、第二次idle写失败，用户删除时先清journal再清canonical，重启会让相同旧计时/记录复活。现显式记录删除先正常handleWidgetCommand协调，检查本机同ID pending/blocked状态；新的 `acknowledgeForHistoryRemoval` 必须实际读raw字节、证明真实raw相同ID已完整restaged（非active/paused且真实结束）、或不同ID/合法缺失，且旧队列可解码；再ack相同ID，再验实际raw与legacy，最后才真正保存删除列表，失败保原行和仍必要的journal。不同活动owner原字节不改、不能借删除结束别的计时；用户失败反馈为五语原因+重试同步后**再次确认**而不是自动删除。现有来回原生通知融球/二次确认及删除失败动画回位保留。新增真实Mac Foundation合成实际存储/重开状态、raw写失败、不同owner、旧结束、损坏/不可读与真实canonical留存/删除回归，待实际CI。
- **数据可携性**：此前只有逐条删除与Mori本机清除，没有出文件的普通专注/任务权利入口。现只在设置已展开的「隐私与数据」新增一个可访问44pt原生按钮，五语明确范围。实际 `FocusRecordStore.verifiedValuesForExport` 读取本机已保存canonical（真实合法缺失才可读旧偏好）、导出专用allowlist直接解码，拒不完整/重复/不可读或symlink/目录路径；导出不迁移、不改原文件/偏好或清理暂存。保ID、个人自写名称/类别、实际时长/日期、任务归属与普通属性，旧缺字段不造Date/默认值；排除所有stateRaw、健康读取/推断、思考负荷、Mori消息、照片、设置、恢复原件或服务凭证。清楚说非完整备份/恢复，自己填写的文字可能含私人信息；JSON schema1和Unix毫秒日期。按 [Apple SwiftUI fileExporter](https://developer.apple.com/documentation/swiftui/view/fileexporter(ispresented:document:contenttypes:defaultfilename:oncompletion:oncancellation:)-34bd6) 官方实际iOS/iPadOS17+ availability，App只提供内存FileDocument，系统文件选择器由用户明确选位置；选择云位置可能由提供方同步，不自动联网或落内部导出文件，取消释放内存，无成功假提示；失败/成功五语真实结果。实际用户数据未知/未读取，未授权发送或迁移，新增Mac合成真JSON及失败/旧值/不写文件测试待CI。
- **保恢复证据及主控清除**：记录/任务原.atomic写在进程异常时会留 .pending；原Mori普通load/save对所有前缀不比对内容即删除，可能失去独有恢复证据且可能递归误删。现两本机存储普通完整canonical实际读回相同字节、UUID自有普通文件、非symlink/目录、完全逐字节相等时才清完全冗余暂存，Darwin非递归unlink。不同/未核/损坏原件、旧健康字段与正常备份保留，不能自动删、不能伪称回溯清除。导出只读不执行该cleanup。只有用户明确确认Mori本机清除时才预检所有预留名并尝试移除属于本store的真实UUID暂存；非UUID、symlink、目录、不能确认/删除或前置失败保原canonical, 明确失败。实际空canonical成功后若有晚到不同暂存/旧偏好未确认，返回独立cleanupUnconfirmed，UI清可见已确认历史/草稿、使旧AI请求失效，不回写旧内容，明确五语“未核全部旧副本”及可再次确认。原权威空文件防迁移复活/第三方及旧备份限制不变，普通清理不触及Mori其他域。实际照片导入tmp已具UUID/普通文件清理，Gallery真实删除保索引、无新问题不改。
- Apple [App Review 5.1.3(ii)](https://developer.apple.com/app-store/review/guidelines/) 健康个人信息iCloud限制及 [backup exclusion](https://developer.apple.com/documentation/foundation/optimizing-your-app-s-data-for-icloud-backup) 先前实核，当前新Health读取/推断只在本机内存，旧混合历史/偏好/旧系统备份门槛仍需用户单独批准迁移，不能通过此导出/单条删除/备份标签伪称已经解决。不读取或更改真实健康、旧数据/备份或普通备份默认；披露任务/专注备份、未核恢复原件、背景图副本、对话仅新文件排除指示、实际选云文件责任的区别。保原所有固定视觉；本地完整静态合同/YAML实际已过，一次正常iPhoneOS Release及真实Mac合成/IPA待验证。

## 12 月 26 日 08:05 · #811 Widget闲置计划及Mori离线边界真实验包

- Source `bbbf71d6fdc0244292975aeec765aab37bcc8c15`，[#811 run51867189958](https://github.com/sleepy177/FocusClock/actions/runs/51867189958) 真实两job success、58份实际本地source-only与Git逐blob一致，固定全静态通过。原Mac host31s（含新增实际独立合成UserDefaults计划、读回、token、A25/B60、后来到期/暂停owner拒绝、同一真实计划及fresh恢复的25例）；几何206/控件151/轮26另3s、在线67另6s、终止/前台声52另4s、File/ImageIO55另5s、健康59+50+23另4s；真实Mac CPU双模型与本地历史 **87例**（原54增加33）23s，独立原校准中512 cosine1.0/英384 0.99999964，真实词表相同96 IDs/mask而有未读尾句、94精确拟合/95截断、跨WordPiece和过长UNK、真实长问不做截断预测的实际回复、五App语言日韩俄不支持与长问诚实说明、原短中文英文意图/实际域外弃答/取消/原本机历史保护全部通过。Swift parse3s/XcodeGen实际过。Xcode26.6/iPhoneOS26.5 ARM64 Release **BUILD SUCCEEDED 247s**，无具体编译warning（仅xcodebuild多候选设备destination通告）。无模拟器、真网络、个人数据/健康、真实WidgetKit或用户UI。
- [实际 artifact17880333871](https://github.com/sleepy177/FocusClock/actions/runs/51867189958/artifacts/17880333871) 外ZIP 135954449 bytes SHA `fe2b183ee961819938162ff2ad9c5b6346adab53ab008aaccfe57c5ae86d9228`，双CRC通过，唯一IPA136232042 bytes（136.23MB）SHA `9204602dc21846a781df92a85823a5cfe7b7af942fde74a77bb1ca6a1fa76caa`。真实两ARM64未签App & Widget 1.0/build811，双PrivacyInfo、15表135值、Metal93004 bytes、实际双BGE FP32权重ZH94110080/EN132366720及metadata512/384/28 prototypes、双MIT。App及Widget实际 `Metadata.appintents/extract.actionsdata` JSON只有4动作：新增StartDisplayedFocusWidgetIntent不可discover且仅`displayedPlanToken`空默认；原discoverable StartFocusWidgetIntent保持无参数，End/Toggle均保持隐藏；实际双Mach-O含新intent与逻辑门。十条五语（长问/不支持）实际只存在App二进制，Host合成字符串不入包，前轮全部在线/照片/健康/隐私及实际公开SwiftUI符号、ARM64 tagged Swift小字符串健康理由完整回验通过。两端iPhone/iPad仅arm64要求、无强制HealthKit/ATS例外或后台常驻；Library完整同一IPA已保存，**主Dot确认已实际交付用户**；不重复发旧版或#811。实际artifact到期2027-01-09T00:02:44Z。
- 测试是实际源码/真实Mac存储与CPU模型、真正设备SDK及实包证明，不是假真机已签、实际Widget显示时延、物理交互/NE帧率或正式审核。旧安装无参数缓存需真实新timeline方有新绑定，明确无共享容器fallback及主动Shortcut保原current语义不伪签名。正式候选清单 [Release-Candidate-Plan.md](Release-Candidate-Plan.md) 已包含真实签名旧A25/新B60和长问尾句、五语实际验收；全部既定视觉、原用户数据保留。无账号/付款/公开政策发布/地区或旧健康历史迁移/Worker/main，正式提审门槛未改变；本轮停止无新实证的CI。

## 12 月 26 日 07:54 · 发布候选有证据二审：Widget闲置计划绑定及Mori离线上下文边界（原源码实现，实证结果见上）

- 在#810真实候选及发布清单后进行第二次源码审查，复查iPad/动态字号几何、原生单编辑器/键盘/发送/IME/停靠有效区、两Widget真实owner/阶段、Mori在线模式/接收方同意与有界响应、离线BGE。未发现足以无依据重做用户已确认的普通UI/动画的具体新证据；实际两处故障值得合并修正。
- **真实根因一：** 两已签主屏Widget的闲置开始按钮原来都使用无参数 `StartFocusWidgetIntent()`。若缓存还显示任务A/25分钟，用户已在App改B/60，真实intent只见当前闲置就直接开始B，旧Start甚至可能先结束一个后来已到期的不同owner。现新隐藏timeline-only `StartDisplayedFocusWidgetIntent`，两真实Widget按实际展示snapshot编码schema1有限token（前轮sessionID、任务ID、mode、秒数、focus/rest、一次恢复/next plan的ID/模式/秒数），无标题/颜色/个人统计/健康或聊天。真实app-process `LiveActivityIntent` 首次从实际存储校验shared group、解码与同一闲置计划，必须先于到期/开始路径；失配、旧格式、空非法token或新活动owner只请求真实两端timeline刷新，不执行或结束任何其他owner，下一次新鲜实际计划的tap可用。颜色/语言/统计/同任务名称等无关更新不使同一个实际计划永久失效。旧discoverable主动Shortcut与明确无Group静态fallback的“当前”Start保原语义，无未经授权系统能力；旧安装尚未刷新旧无参数按钮不能回溯变为绑定，签名后要实际等到新timeline。依据 [Apple WidgetKit interactivity](https://developer.apple.com/documentation/WidgetKit/Adding-interactivity-to-widgets-and-Live-Activities)：交互的LiveActivityIntent在App进程执行，按钮完成会触发timeline更新，实际设备显示时间不在此静态证明。保原UI及owner提交、ActivityKit、末轮journal、前台/本机通知。
- **真实根因二：** 旧 `MoriWordPiece.encode` 把输入超出96总token（CLS/SEP占2）的内容静默截断，模型无法完整读后半句仍可能给确定专注建议；超过100字符的单词也被BERT折为UNK且原流程不知；韩/日/俄等不支持的本机输入以前只由布尔preferChinese选择中/英。现保固定原双语BGE/词表、模型/校准、短有效中英输入既有阈值/建议及域外弃答，明确编码标记是否真实超94内容token、词片跨边界或过长UNK词，不在其截断前缀上运行预测或以部分内容给建议。真实App选择的zh-Hans/en/ko/ja/ru显示完整的长问/不支持语言说明，可拆短/选择支持的中英，或用户自行选择线上及同意；不自动发送、不改联网默认或权限/历史，已处理短中英仍按原输入语言输出。#810实际词表 `专` id683，`focus` id3579 已读取验包准确；不称模型支持其他语言。真实Mac新增旧前缀完全相同但有未读尾句、精确94 vs95、跨词片、过长word、两实际词表、五语实际回复和取消合成回归，与既有模型校准及历史保留，本次无真实个人数据/真实服务。
- 本地完整源静态与workflow YAML已实际通过（含新增上述两个明确源合同），仍使用单次iPhoneOS Release，待真正Mac合成、设备编译与实包。任何黑洞/定稿Mori穹光与44刻线眼睛、竖条/柔光/主题环/玻璃/任务与日周月/主Dock直切不动。不模拟器/主动demo、不发旧包、不改Worker/main、不正式分发或迁移旧健康字段；当前正常模型可用代理单线写，尊重用户原模型优先与实际账户可用性，不假称6.3。

## 12 月 26 日 05:04 · #810 普通时长轮/健康五语真实验包与发布准备审计

- Source `31d453aac62f06cc75b55b218745cd23354d17f0`，[#810 run51846051963](https://github.com/sleepy177/FocusClock/actions/runs/51846051963) 两真实job（prepare_models/build）均 terminal success；58份 staged 实际源码/资源与Git逐blob、全source-only合同通过。真实旧Mac host47s，几何206/控件151以及新增普通轮盘发布26例7s，在线67例7s，终止/前台声52例5s，实际 ImageIO55例7s，健康59+50和新增结构理由23例6s（原阈值、顺序、截断、异常输入），真实双BGE/历史54例28s（中512 cosine1.0/英384 0.99999964），Swift parse 6s/XcodeGen1s。实际Xcode26.6/iPhoneOS26.5 ARM64 Release **BUILD SUCCEEDED 280s**，无编译warning。新增普通轮合并是实际门票/最新ID/两轮同时交互/确认及失败回归而非设备拖动或Widget送达实证；结构理由由当前同源健康有效值生成，切语言不新增读写。所有定稿普通视觉和先前隐私保留。
- [实际 artifact17872766453](https://github.com/sleepy177/FocusClock/actions/runs/51846051963/artifacts/17872766453) 外ZIP135920848 bytes SHA `9c111e72841d0b4eecd6bc353fd01622b84326e09328d9ae7ee11801ba77f502`；双CRC过、唯一IPA136199869 bytes（136.20 MB）SHA `1633be62747ad160b9bd471b8d9f14f0162631fafa9a237afd638d981bb38767` 与CI实值一致，两ARM64未签App&Widget 1.0/build810、双PrivacyInfo、15表135值、Metal93004、两真实FP32模型ZH94110080/EN132366720 bytes权重及512/384 metadata/28 prototypes、双MIT、各轮App独占五语隐私/图片/在线失败等实文案。真实App保留privacySensitive/RedactionReasons/EquatableView/LazyVStack公开符号；两个目标iPhone/iPad且仅arm64强制，无强制HealthKit/ATS例外/后台常驻。五语结构健康理由App-only实际核验；英文字面15字节 `HRV below usual` 经实际Mach-O symbol table定位healthReadinessReason闭包ARM64 MOVZ/MOVK，Swift small String 两字重构精确等于该英文，不以缺乏连续字节来错误否定或放宽核验。没有宿主合成字符串入包；Library实同IPA已保存，**主Dot确认实际交付**，不重复发。artifact实际到期2027-01-08T20:59:21Z。
- 发布候选可执行清单已整理于 [Release-Candidate-Plan.md](Release-Candidate-Plan.md)，加 [AppStore-Readiness.md](AppStore-Readiness.md) 与 [AppStore-Submission-Draft.md](AppStore-Submission-Draft.md) 的事实说明/未核字段。区分目前可安装测试的未签候选和正式付费开发者团队、AppGroup/HealthKit分发provision、真实signed archive验证、物理iPhone/iPad验收、正式公开政策/支持URL和商店表单、生产Mori真实滥用/成本/日志/处理与同意证据、含旧混合健康字段的备份与大陆独立准入。现代码不证明Team ID已占有或已付费、不含可证公开政策/线上安全/旧数据回溯处置。现双 manifest公开UserDefaults理由对应运行时真实用途：Widget共享源保留自有标准偏好runtime fallback但appex路径条件禁止，历史#809真Mach-O仍有对应符号不意味着实际访问；正式候选可用明确Extension编译隔离并用正式隐私验证，无证据不加理由或为单点反复构建。实际源HTTPS+系统Data Protection无发现自带加密实现，不代用户在ASC声明出口结论。公开Apple/地区官方依据、10组实际合成真实设备验收、正式授权顺序和风险处理见计划。主Dot已同意无有证缺陷不再无意义构建；不做模拟器、真实服务/HealthKit/用户数据、Worker部署、main、更改地区/关闭功能/迁移/账号/支付/上架。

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

## 12 月 26 日 00:43 · 窄尺寸/大字号与 Mori Metal 实际源码修复（设备编译待证）

- 实源确认：计时圈曾强制 ≥200pt，即使物理容器小于200，圆外透明对齐框仍捕捉手势；现在候选直径受实际宽高约束、命中形状位于真实圆内，正时/倒计时行为、主题圈、数字正常动态不改，VoiceOver提供真实闲置调节动作。计时双胶囊空间不足时优先保留文字或可访问图标，不改变常规尺寸造型。
- Mori旧键盘态最少182pt（44pt 编辑+两个44pt独立动作+两个10pt间距+30pt左右内缩）；168pt视口真实共网格仅128pt。按实际键盘/宽度切换 AnyLayout，同一 UIKit UITextView/草稿/IME 与送信/收键盘实体控制移到紧凑两行，常规仍一行；四张原生健康卡只于不足240pt或AX字号变单列、完整标题/详情及随字号数值，继续非lazy真实测量、相同吸入目标和顺序、既有隐私遮盖。
- 任务窄/AX字号只在原行内纵向重排标题/优先级/详情/时长；六色选择真实44pt可按空间换行；对物理不足162pt的三动作轨仅将编辑/完成收进可点击原生“更多”菜单，删除仍独立、等高、回拉和确认，普通三按钮融球路径不变。真实 NotificationTravel将保留卡片空间限制为能容纳每个44pt动作，窄区不压成25pt；洞察建议动作按实际可用宽/字号堆叠，月历仍7列但必要时横向滚动保住44pt日期格（AX字号60pt），周仍7横条，日期按钮/新建任务同源共享展开返回。选色、高优先级与手工状态用既有深浅对比函数。
- Metal旧每个保留页面/预览/入退场重建同一39,666点不可变缓冲及管线。统一实际设备和按格式共享的只读管线/粒子批，隐藏实例不首建 GPU资源；每个真实 renderer仍独立uniforms、command queue、drawable与帧完成代次。每实例2帧非阻塞 permit 在取 drawable 前获取，提交完成/所有未提交早退都释放；不能据此承诺GPU或系统绝不阻塞。普通既有60/30 cadence、44径向刻线、双眼完整团与同一飞掠/健康吸入、真实采样颜色/光泽不改。Reduce Motion 现在在 Metal 时钟冻结，直接真实聊天姿态终点、眼睛不冻结为半闭、无瞬态动作弹簧；按照 Apple [MTKView event-driven](https://developer.apple.com/documentation/metalkit/mtkview/enablesetneedsdisplay) 实现真正按状态/尺寸更新绘制，依据 [Metal CPU/GPU work synchronization](https://developer.apple.com/documentation/metal/synchronizing-cpu-and-gpu-work) 约束待完成帧，无主动模拟器。普通模式帧率未实测、设备掉帧/温度/内存仍待物理签名测试。
- 已在当地实际源运行全静态通过（168 rail layouts / 67,536反向采样；既有144停靠/2,002光场/2,340拖动/1,616真实几何参考/1,212飞掠/5,324刻线/4,913色素参考及51 Swift/Metal Uniform均保持）。新增实际Mac Foundation宽度、点击轨、日历与render cadence合成断言等待CI，随后正常iPhoneOS Release一次；未签真机UI/帧率、配色、辅助功能实际表现仍待验，禁止以纯数值测试冒充渲染；不主动demo、不发旧包、不动Worker/main。

## 12 月 26 日 00:24 · #798 可选系统本机倒计时提醒真实设备目标验包

- source `78d847f22ff42eaab9fb066ed3d7c17a1df323af`，[#798 run 51812999540](https://github.com/sleepy177/FocusClock/actions/runs/51812999540) 实际两job success，37份实际Git源码配置blob与本地预检完全一致。真实Mac Host新增明确日志 `Host completion reminders: explicit opt-in/denied and unreadable-store rules, focus/break vs stopwatch, real same-ID pause/resume/deadline/terminal, exact owned pending replacement and dedupe, unrelated preservation, generic content and late foreground sound guard; no system notification API invoked.` 原全部计时、历史、健康、隐私、照片及Widget有效性、44径向Mori/固定视觉契约全通过；Swift parse/XcodeGen success；Xcode26.6，正式 iPhoneOS26.5 SDK ARM64 Release **BUILD SUCCEEDED**。
- [实际 IPA artifact 17858289464](https://github.com/sleepy177/FocusClock/actions/runs/51812999540/artifacts/17858289464)，外ZIP 135699500 bytes SHA `f493c690f1f3cc749eca77fb23943faea18fbfc700ee0d65e9e8ea8cb1beb097` 实下载；唯一IPA、两层CRC一致。IPA 135969084 bytes SHA `55def154053b723be8cc1e1a06bcab15c04de6dc5bfd1fd1f0722ee41d7ffb71` 与CI日志一致；真实ARM64 App和Widget均无签名及profile，双标准隐私文件、Metal/双BGE及双第三方许可证核验。实际 App 二进制有 `focusclock.notifications.completion.enabled.v1` / `focusclock.countdown.end.v1.`，Widget 二进制两标识都不含（正确独立扩展编译 `-DFOCUS_WIDGET_EXTENSION`；LiveActivityIntent执行App目标）。已存Library，主Dot已在双项目进度中统一交付用户一次，不重复。
- 真实倒计时专注/休息在用户主动在设置开启用途、确认系统许可之后才可本机到点提醒（默认关），正计时不安排；同ID真实暂停/恢复/终止/重置/禁用同步取消或重排，未知共享数据拒造请求且保留未经证实的旧请求；同一请求避免重复。泛化文本不含任务名、健康或聊天。通知失败/权限拒绝不动原本计时、声音与全部认可视觉；系统实际通知送达、免打扰、锁屏系统声音、AppIntent签名执行必须用户物理真机验收。此次Mac Host合成策略，不实际请求权限/调用用户通知；没有任何模拟器/截图/录制/自动demo/Worker。
- 正式上线仍需要实际公开政策/支持URL、合规证明/合作方实际生产日志和留存/安全、真实Apple分发签名、系统权限/小组件与动态岛/后台真实通知及用户视觉验收、ASC真实资料和中国大陆等地区独立条件。不能由 unsigned 包或纯策略测试宣称 App Store已可正式上传。main仍 `41c4adc73f7888e806444b3792d71ef84c9ee17b`。 

## 12 月 26 日 00:15 · 独立可选系统本机倒计时结束提醒（真实源码，待设备CI）

- 上轮 #797 真实设备包已交付。依据真实生产源中只有前台 `UISounds.playCompletion`，无系统本机调度，主Dot授权补核心到点提醒。原有用户模式、结束提示音开关、试听、主题圈及全部固定视觉、计时写入事务与四Dock正常行为保持。
- 设置现“后台到点提醒”独立默认关。只有用户主动确认用途，再调用 iOS `UNUserNotificationCenter.requestAuthorization`（alert/sound），真实系统允许后才写启用；不授权/系统拒绝/关闭不妨碍原本的前台计时、记录、Mori及完成音。设置可见系统许可/安静送达/失败核验、实际重试；必要时用户主动打开系统通知设置，不自动申请重复许可。通知仅设备本机，普通泛化专注/休息结束文字，无任务名称、聊天、健康、外部网络、APNs、不需唤醒 App、不加常驻后台任务。音效开关仍控制前台实际声音；后台按声音开关及系统声音授权使用系统默认通知音，非应用内自定义试听音。系统权限、专注模式、时钟变化和交付可能延迟，不承诺锁屏必达或百分百精确。
- 确切读取真实已保存的运行中倒计时（focus/break、真实 sessionID 与有效绝对 endDate），正计时、暂停、终止、过期、已有终止逻辑ID、合法初次空存储明确不安排。未知或不可读真实存储：不造提醒，不把不可读当已结束而误删仍未知的既存请求；用户禁用/权限确实拒绝时撤销本功能待发请求。仅操作本应用自己的严格UUID前缀通知，逻辑ID同一请求替换重排，实际同一deadline已投递不重发；暂停、手动/自然终止、复位/真实下一轮、更改端到端状态都按当前真实所有权重新核定。异步撤销/添加串行并核实际待发通知，延迟回调不盲目覆盖新会话；已真实持久终止的同ID记录有小范围本机防旧状态标记。已投递通知不能可靠撤回，不清用户其他通知历史。通知操作失败与已实际确认的计时事务独立，不伪装为计时失败。
- App 与现有 Start/Toggle/End 的 `LiveActivityIntent` 同一个 App 进程协调器，Widget extension 目标只是编译期无操作桥；真实 AppIntent 在完成后等待通知请求调度尝试，App前台同样由真实 commit/read 驱动。无共享容器免费签名仍不可保证 Widget 显示/权限，保留明确降级。App 原生 notification delegate 只抑制本功能前台重复系统提示，保留原前台到点完成音/触感；实际接受过的同ID/同deadline后台音后很晚回前台，不再无意义重复旧提示音，不能由系统“已接受”推断已真实投递。
- 官方实际核查：[调度本机通知](https://developer.apple.com/documentation/UserNotifications/scheduling-a-notification-locally-from-your-app)、[权限申请](https://developer.apple.com/documentation/usernotifications/asking-permission-to-use-notifications)、[同ID替换请求](https://developer.apple.com/documentation/usernotifications/unnotificationrequest/identifier)、[异步撤销](https://developer.apple.com/documentation/usernotifications/unusernotificationcenter/removependingnotificationrequests%28withidentifiers%3A%29)、[前台delegate](https://developer.apple.com/documentation/usernotifications/unusernotificationcenterdelegate/usernotificationcenter%28_%3Awillpresent%3Awithcompletionhandler%3A%29)、[WidgetKit App进程](https://developer.apple.com/documentation/WidgetKit/Adding-interactivity-to-widgets-and-Live-Activities)。新增真实Foundation纯合成时钟/通知政策回归（无任何实际UserNotifications或用户真实数据触达）、源码契约；本地全套静态已成功，待真实Mac Host与iPhoneOS Release。实际系统授权/送达/声音/动态岛/AppGroup必须签名真机验收。
- [提审资料候选](AppStore-Submission-Draft.md) 同步本机可选提醒真实说明；未授权、系统拒绝、关闭时不得发。没有任何真实用户通知、模拟器/录像、Worker、main、发布或付款操作。 

## 12 月 26 日 00:06 · #797 权限/隐私/照片和小组件真实设备包验收

- source `37b19314d1149c704139195b65c873225081ec9e`，[#797 run 51810693085](https://github.com/sleepy177/FocusClock/actions/runs/51810693085) 两 job 实际success。仅 #796 确证编译器超时的同序31修饰符/回调和设置现有布局拆分纠正，无业务或视觉变更。34份实际Git源码/config与本地完整预检完全一致。Mac Host新测试日志实证：`Host Widget rendering: verified real empty/active snapshots, absent App Group and corrupted store distinctly, no fabricated ready state or change to canonical bytes.`；`Host background photos: actual owned deletion, known absence, refused directory/symlink/traversal, original bytes preserved and retry succeeded.`；`Host Mori online permission: exact current mode, recipient and consent accepted; local selection, withdrawal, changed recipient, unknown provenance and insecure endpoint rejected without network.` 旧完整会话/健康/历史/动效/隐私静态及Host保持，parse/XcodeGen通过；Xcode26.6真 iPhoneOS26.5 SDK ARM64 Release **BUILD SUCCEEDED**。
- [实际 IPA artifact 17858568456](https://github.com/sleepy177/FocusClock/actions/runs/51810693085/artifacts/17858568456) 已下载外 ZIP 135628506 bytes SHA `35e4b0f983945e916642237b7243dafebf3ac379ad8ce044f1fc70cad89ff82a`，唯一 IPA，双 CRC 通过。IPA 135898905 bytes，SHA `13d785c8b13a542b4475fb84cc31543df8dddfcca5ddd0befa76cab2e7fb9cc2` 与CI完全一致；App和Widget两个实际ARM64无签名/无profile；两个标准PrivacyInfo、Metal、中英BGE及包内DistortionWavesKit和BGE双LICENSE均实测。已保存Library，主Dot已统一通过实际GitHub链接交付用户一次，不重复。
- 所有用户固定设计保持，无自主模拟器、UI测试、截图、录制、demo 或Worker部署；正常设备真实签名、小组件AppGroup、锁屏系统隐私遮盖、权限拒绝/撤回、设备端照片选择/真实失败恢复/AI网络路径与视觉帧率仍待真机。公开政策URL、运营主体、实际合作方保护/日志/留存/权利流程、正式签名 archive、App Store Connect 和大陆等地区合规仍是独立gate；见 [提审候选](AppStore-Submission-Draft.md)。main仍 `41c4adc73f7888e806444b3792d71ef84c9ee17b`。
- 主Dot已授权接下来实做独立可选本机后台倒计时结束通知，仅系统公开 UserNotifications 用户明确开关/权限、与同实际计时ID事务同步、重复/暂停/手动结束取消、背景提醒不含私人任务/健康/聊天、不影响已有完成音与固定视觉。Apple [本机通知调度](https://developer.apple.com/documentation/UserNotifications/scheduling-a-notification-locally-from-your-app)、[授权](https://developer.apple.com/documentation/usernotifications/asking-permission-to-use-notifications)、[WidgetKit/LiveActivityIntent进程](https://developer.apple.com/documentation/WidgetKit/Adding-interactivity-to-widgets-and-Live-Activities) 已实核；从未给用户设备擅自实际调度。尚未实现到本构建，不宣传背景必达或唤醒应用。

## 12 月 25 日 23:58 · #796 实际CI新宿主通过、Swift根视图类型推导失败与最小纠正

- source `585de3a5dc0cfda12f4fe97a2cedb0ee7405e1f6`，[#796 run 51809586013](https://github.com/sleepy177/FocusClock/actions/runs/51809586013) 实际模型准备/完整静态/新旧全部 Mac Foundation/源码 parse/XcodeGen成功；34份源及配置 blob 一致。真实宿主输出：`Host Widget rendering: verified real empty/active snapshots, absent App Group and corrupted store distinctly, no fabricated ready state or change to canonical bytes.`；`Host background photos: actual owned deletion, known absence, refused directory/symlink/traversal, original bytes preserved and retry succeeded.`；`Host Mori online permission: exact current mode, recipient and consent accepted; local selection, withdrawal, changed recipient, unknown provenance and insecure endpoint rejected without network.`
- 真实设备 Swift 前端报 `ContentView.swift:5365:16: the compiler is unable to type-check this expression in reasonable time`（原根层超长修饰符链，在 onAppear 的表达式处超时），因此 #796 无IPA、不交付。仅将原有完整根修饰符链按顺序分为 opaque 视图属性，原 onAppear/ticker 回调移出闭包；抽出同一个新增原生设置隐私说明和照片网格，不增加容器/type erasure、不改真实动作/状态/手势/动画/隐私数据。重新通过本地完整预检，下一正常设备编译处理这一实际原因。
- 另只读确认当前尚无 UserNotifications 系统后台结束提醒；前台 `UISounds.playCompletion` 不等同后台音/通知，绝对时钟及 Activity 本身不会唤醒进程。已修订商品页候选措辞，不声称该能力已实现。经主Dot明确授权，等本轮真实可验包后再进行独立可选本机通知的公开API与同ID实际时钟安全实现，明确用户开关/授权，禁止重复或模拟器、不擅自安排真实用户通知。当前编译纠正不并入该功能。

## 12 月 25 日 23:47 · 提审实证修复与真实材料候选（未签名，设备编译待验）

- 从 #795 真实完整设备 Release/Host 验包继续，独立核实际 App / Widget / HealthKit / Mori / 存储/Worker 源码。更正此前“默认离线”不准确的描述：首次无偏好 `moriOfflineMode=false`，只是选择联网界面，首次发送前必须确认当前规范 HTTPS 接收方，无同意绝不发；本机可独立使用且不自动回退网络。保持所有已有用户选择。根级真实提交前、异步发送前、返回写入前均再次检查当前模式、当前接收方与已明确同意；切换不兼容服务、模式/撤回令旧在线请求身份失效并取消，禁止晚到结果落进之后的对话，不承诺服务端已接收内容被撤销。保留前轮隔离上下文、真实取消和草稿、当地删除/保护、无在线健康数据。
- 在现有设置隐私/同意/清除区增加原生可展开“隐私与数据”，任何时候可查设备端记录/系统显示、HealthKit完整读取目的与停止/系统撤权、本机模型特点、当前实际标准 HTTPS 接收方及处理不确定性、清除及旧备份限制；撤回实际热区44。它是当前真实事实说明，不假冒公开政策 URL 或最终政策。Apple [5.1.1](https://developer.apple.com/app-store/review/guidelines/) 仍需实际公开政策及 App 内链接、合作方的真实等效保护/留存/删除证据，正式公开 URL 和主体均待用户后续决定/核实。
- 两个真实Widget provider 不再以 mutation read 失败后 `.idle` 画出假 Ready：新的读渲染政策区别合法首次空存储、真实已读快照、缺共享容器（既有明确App进程控制降级，计时在App/系统允许时灵动岛查看）、已损坏/不可读快照（无假数值或按钮，引导进入App重试）。无容器时仅系统语言提示，不声称免费签名同步已修；未改计时事务。真实锁屏、灵动岛、主屏组件的个人任务名/时间/进度标记原生 `.privacySensitive()`，尊重系统选择（正常可见场景不改变原玻璃/时钟/交互）。依据 Apple [WidgetKit策略](https://developer.apple.com/documentation/widgetkit/developing-a-widgetkit-strategy) 和 [Live Activities HIG](https://developer.apple.com/design/human-interface-guidelines/live-activities) 的真实隐私机制。物理锁屏的实际隐私遮盖行为仍待真机。
- 背景照片删除只在实际成功或确知不存在才改索引/UI；文件保护/暂不可读、非普通文件、symlink、未知名等保留索引而提示重试，避免悄悄留下丢失控制的用户图片。索引损坏不自动丢弃，真实读取后只异步填充仍存在项，用户删除不会被晚到加载重生；选图先核当前选择/取消/容量再同步写保存与索引，快速变更不写孤立JPEG，已有照片不自动清除来腾位置。仅刚新建未能确认索引的文件可尝试清理；失败保留可见重试，不承诺断电绝无孤立文件。系统PhotosPicker、正常照片材质保持，删除/失败有实际热区与人文反馈。新增真实纯Foundation合成文件删除/拒绝目录、链接、越界、保留字节及重试回归（不访问真实照片）。
- 新增 [AppStore-Submission-Draft.md](AppStore-Submission-Draft.md) 的中文/英文元数据、review notes、Apple标签/实际数据映射与隐私政策正文候选、合成数据物理真机验收表、正式签名/公共链接/生产/DSA/大陆选择/年龄分级/素材等独立 gate；结合 [AppStore-Readiness.md](AppStore-Readiness.md) 与 [Worker-Privacy-Audit.md](Worker-Privacy-Audit.md)，生产保留、合作方保护与模型备案未知全部单独列；不提交/不发布/不付款/不替用户选择地区。#795 已验真实双模型和两个第三方许可证资源。无入口、锁屏/小组件正常视觉、Mori/玻璃/日周月等固定视觉重做。
- 34份实际源/配置和所有既有视觉、51Float/44刻线及新约束本地源码预检待Git blob比对。新增宿主真实测试仅合成数据、无模拟器；正式 iPhoneOS Release 待CI。 

## 12 月 25 日 23:33 · #795 任务/洞察/健康跨页可靠性实际设备验收

- source `4118339a8b7099a7de387558edd7bf7f8ae92ab8`，[#795 run 51806091555](https://github.com/sleepy177/FocusClock/actions/runs/51806091555) 两个 job 实际 success；33 份 Git 源及配置 blob 与本地预检全一致。真实 Mac Host 新日志明确通过：`Host task board: independent legacy/canonical records, damaged backup, completion/deletion, failed edit preserved exact prior bytes and retry.` 以及 `Host historical insights and health windows: deleted/renamed and unassigned task history, exact short-second month bins, overlapping midnight sleep stages clipped to comparable windows, partial-day and invalid-metric rejection.` 原先精确计时开始/暂停/继续/完成、历史、隐私、Mori、玻璃等全套源/Host 检查均通过；源码 parse 与 XcodeGen success；Xcode 26.6、真 iPhoneOS 26.5 SDK、ARM64 Release **BUILD SUCCEEDED**。
- [实际 IPA 唯一 artifact 17857083015](https://github.com/sleepy177/FocusClock/actions/runs/51806091555/artifacts/17857083015)：已实下载外 ZIP 135587504 bytes SHA `749a75458d2d0be69582053a7036c335b8ffd91b8e7a57355f0afbe9f3ee6f16`，仅含 IPA，双 CRC 均通过。IPA 135859795 bytes，SHA `cd62ec4c3b9c6462a5853e00182faa0b0f17a94324064ed36f45a49e8bd559d7` 与 CI 日志一致；实际 App 和 FocusWidget 均 ARM64、无签名/无 embedded.mobileprovision，双方标准 `PrivacyInfo.xcprivacy`，`default.metallib` 和中英 BGE 编译模型权重都在。已存 Library，主Dot已一次统一交付用户（不重复发）。
- 本轮没有视觉重构：仅在任务实际写失败时恢复玻璃卡、设置日期时显示、已选任务状态、明确完成时间图与必要权限/无障碍反馈。已认可主题圈/Mori 44刻线眼睛/Sweep/潮汐健康/流光和竖条、主Dock直切、任务/日周月原生展开保持；本轮无模拟器、UI测试、截图、录像/自主demo或Worker部署。真实设备签名、AppGroup、小组件、灵动岛、权限拒绝/读取、异常前台行为、动态图形与产品视觉仍待用户设备确认；本构建非正式可上传签名包。main 仍 `41c4adc73f7888e806444b3792d71ef84c9ee17b`。
- 建议下一验收从真实场景闭环（失败后继续/已选解除/历史归属/权限拒绝或部分读取）而非频繁追加新视觉或无意义构建；先对已知隐私/提审材料、签名/真机与大陆合规门槛落实条件，除非确实发现新源缺陷不重复设备编译。已共享所有用户固定设计。 

## 12 月 25 日 23:20 · 任务、历史、洞察和健康的真实跨页可靠性修复（设备编译待验证）

- 在 #794 的已验全部视觉与计时写入基础上。任务通过独立受保护原子文件 `FocusPrivateTasks/tasks-v1.json` 真正保存后才修改可见集合；首次迁移仍保留精确损坏原文，旧偏好不作不可读文件的后备。新建/编辑失败留在原编辑页，保留输入；任务删除/历史二次确认失败恢复同一个原生融球卡片、命中区域与回弹（不把失败当成功）。任务模式和已选时长需验证提交，时长轮滑动只在停稳、明确结束/开始等边界写一次，避免每一滚动格写盘。明确有截止日期才在原次要信息位置显示本地化日期。
- 已选任务使用现有计时状态位置展示真实名称，闲置才可解除并回普通计划；未选择不新增信息。已经开始的轮次沿原有会话 ID/标题/颜色，不因改名、完成、删除任务或解除下一轮选项而改变。任务不可读不是已删除，保留原共享计划及实际进行中的计时（仍由 #794 真实 owner/phase 约束）。
- 洞察按实际历史中的任务 ID/记录时的最后名称及色、完整秒数聚合；任务在板上删除/更名不抹去旧历史，未关联独立。月时段依据真实完成时间而非推测暂停分布，仍为同一 12 个两小时时段，柱比例和总计使用实际秒数；很短记录可见、无障碍提供确切时段和时长。
- 健康权限请求成功不等于系统授予读取权限；成功和失败皆有实际异步请求身份及 generation，关闭时失效，失败不呈现假启用，支持重试、停止和权限不支持的解释，保留必要 44pt 热区。历史旧健康评分缓存不再作为当前输入/展示/计时记录的依据，不再落盘虚旧快照；真实当前完整信号、明确手动选择仍可用于本机。睡眠基线用之前七个可比较 18:00–翌日12:00 夜窗口（重叠/跨午夜样本按窗口裁切后合并），当前夜不读未来、活动基线不混入今天的部分日；权限声明同步实际时窗。无授权/部分数据/失败都保留全部非健康核心功能。
- 新增实际非模拟器 Mac Foundation 故障与汇总回归，覆盖任务原子迁移/保留/失败重试、任务被删/改名历史、短秒数完成时段、真实睡眠窗口、非法信号及未完整日。提交前本地实际 Python preflight 已通过全部原有视觉、51 Float/44刻线与新增契约。仍待实际 CI/IPA、真机任务失败表现、健康权限状况及 App Group 签名验证。
- 保留 #787 44刻线思考环与双眼、整球 Sweep、健康卡吸入、流光竖条、R角、任务/历史原生通知融球、日周月和任务原生共享展开、主题圈与四 Dock 直接切换。未调用任何模拟器、UI 测试、截图、录像或 Worker；无 main 改动。无任何提审/大陆合规状态改变。

## 12 月 25 日 23:03 · #794 计时开始/暂停/继续真实设备与Host验包

- source `92c074f0fa3acdcd520d9bd5657f1c82c29af74d`，[#794 run 51802030152](https://github.com/sleepy177/FocusClock/actions/runs/51802030152) 实际两个job均success；32份Git源码配置blob与本地实际预检一致。真实Mac Host新日志：clean/missing及failed storage、4组focus/break countdown/stopwatch start-pause-resume、旧start/phase拒绝、同raw terminal journal使旧观察失效、损坏/非法snapshot原样保留、legacy owner归一；全先前8计时/8缓存Activity/4串行/12计划/35vs70事件/8无历史终止/8结局/独立legacy ID/原子focus记录/6336潮汐/32停靠/2340持握/2002软光/9直切、1212整球/44唯一代表/5324刻线/隐私隔离正常。Swift parse/XcodeGen过，Xcode26.6 iPhoneOS Release **BUILD SUCCEEDED**。
- [唯一 artifact 17854523276](https://github.com/sleepy177/FocusClock/actions/runs/51802030152/artifacts/17854523276) 实际外ZIP **135519852** bytes SHA `083c2569efaa054afbe1890bd5f793603998b26374ec776dc2c3908ff117c27b` 与Actions一致，CRC及唯一FocusClock.ipa；内IPA **135789813** bytes SHA `5decee80a9bca30737d4f0eef11851491a26f22fe74cafd7c6eb7ccc8cf92be1` 与CI匹配，CRC、ARM64 App/Widget无签名命令/profile、主App标准PrivacyInfo CA92.1/1C8F.1/OtherUserContent与Widget 1C8F.1、真实Metal92956 bytes、BGEEN132515210/BGEZH94165024均实核；App实际二进制有 FocusWidgetMutationRead、FocusPrivateRecords等。已保存Library且主Dot已一次交付用户，不重复发。未运行任何模拟器、UI测试或demo。源变更仅计时所有权/真实存储/Activity、Host/文档，用户确认的Mori44刻线双眼、整球扫掠、健康吸入、光场/悬浮、R角、通知/任务导航和四页视觉未改。
- 当前真机需验证：实际用户签名和AppGroup、桌面与App/灵动岛开始暂停继续结束/强杀重启、真实健康权限、Mori输入实际思考与吸入、光学/性能/无障碍，正式签名和AppStore中国大陆AI合规与生产授权/保留仍是独立门槛。已拒绝用渲染fallback覆盖损坏shared snapshot；若用户真实永久损坏存储，未来可为其设计经明确确认、原坏字节先保留且不触及历史的安全修复入口，当前仅清楚警告及重试，未擅自重置或清除任何用户数据。compare+回读/原子文件不等于已实际证明所有断电/跨进程CAS。

## 12 月 25 日 22:49 · 开始/暂停/继续真实存储所有权合并（源码，正常设备CI待核）

- #793正常设备/真实验包已由主Dot交付。此次有明确源码问题：先前App开始/暂停/继续先更新本地时钟、Mori行为和UI，再忽略snapshot save；Widget也在写入失败时发布sync/Activity；无同步hint时持有旧按钮/空闲UI可能覆盖不同shared owner。新 `FocusWidgetMutationRead` 区分清洁初始missing、实际有效snapshot和损坏/无法读取，保存以同一观察到的原始bytes+实际恢复后的owner/phase/终止时间比较后写入并核回读；App与LiveActivityIntent同MainActor串行，此非跨进程通用事务CAS、更非断电保证。实际App start/pause/resume只有已验证保存后才应用原来spring、haptic、Mori及Activity，旧phase/ID按钮不再第二次翻转状态；正常外观不变。即便hint丢失，前台周期读到真实不同owner/phase/绝对时间也可恢复UI。普通主题/任务/历史同步不得覆盖当前另一活跃时钟，合法结束才可发布下一idle；空闲保留最近结束ID，未完成的idle发布不被普通同步抢写。存储无法读时保留原始字节/明确Retry提示，不让Activity把渲染fallback的idle伪作已经结束的证据。
- Widget从实际观察验证后才开始/暂停/继续、重新观察journal后的terminal owner再发布idle；无成功保存不发送虚假sync/Activity。ActivityKit同一串行协调保留：无实际可用存储不会清除现有Island/锁屏，真实新ID可退休旧owner。既有所有终止/零短轮/休息、不同ID legacy、原子私有记录、未来计划、HealthKit/隐私不改。免费签名AppGroup仍受真实entitlement限制，未宣称能绕开；真实异步跨进程、强杀/断电/用户设备未实测。
- 实际32份源/配置与Python预检脚本本地运行通过（包括所有用户确认Mori/44刻线双眼、吸入、完整弧光、通知、流光、R角、持握、主Dock直切、原Native任务/日周月合同）。首次预检仅旧字符串合同仍找旧参数名，已修为确切新观察调用，不减少断言；复跑全成功。新增实际Mac Foundation故障回归：清洁missing、不可用写、四focus/break倒计时/正计时start-pause-resume循环、旧start/phase拒绝、原bytes不变但终止journal使旧观察无效、损坏/非法时钟原字节保留、legacy缺ID归一、真实Activity已知idle/owner保护，待真实Mac host及iPhoneOS normal Release。主分支/Worker/视觉源无改，不模拟器，不主动demo。

## 12 月 25 日 · 中国大陆 storefront 新增合规阻断（仅事实与待选方案，不是产品变更）

- 主Dot 12/25 实际核 [Apple 中国大陆合规信息](https://developer.apple.com/help/app-store-connect/manage-compliance-information/view-china-mainland-compliance-information/)：大陆 storefront 所有App须分别申报AI生成/合成与安全评估。提供聊天功能须提供获批LLM或算法备案名称/号；第三方技术授权/使用协议须明确备案技术所有方、我方实际开发主体为获授权使用方；如适用安全评估另需实际截图/报告。普通App Review通过不等于大陆可提供。已在大陆提供的既有App 2027-01-31前验证并非未上架新App的豁免。 [Apple App及合规信息](https://developer.apple.com/help/app-store-connect/reference/app-information/app-and-compliance-information/) ICP等如适用另核。
- [网信办2026-11-20通报](https://www.cac.gov.cn/2026-11/20/c_1796918603542950.htm) 明确直接API调用已备案模型的应用/功能由地方网信办登记、公开所用模型名称和备案/上线编号。当前开发分支实际Worker源码 `worker/src/index.ts` 请求模型硬编码 `deepseek-flash`；[DeepSeek官方首个API调用](https://api-docs.deepseek.com/zh-cn/quick_start/your_first_api_call/) 12/25显示该别名发布模型升级 V4.1-Flash-1214（旧v4别名亦路由）。[DeepSeek模型算法公示](https://cdn.deepseek.com/policies/zh-CN/model-algorithm-disclosure.html) 存在DeepSeekChat备案，但不能据此断言覆盖实际V4.1-Flash-1214及我方应用；[开放平台条款](https://cdn.deepseek.com/policies/zh-CN/deepseek-open-platform-terms-of-service.html) 为公开条款参考，不构成Apple所要求明确开发主体的第三方授权文件。线上生产实际部署/配置/模型别名最终路由、对应备案、授权主体文件、地方登记、评估和ICP适用性均未确认；API key/能正常调用不等于合规授权。不访问私密配置/密钥、不部署Worker、不联络第三方、不提交或代用户声明“否”。
- 用户未决定中国大陆首发。可逆准备方案A：如用户选择大陆，独立真正不提供生成式AI/聊天的纯本机专注/任务/洞察候选，并实际核该候选功能与官方申报范围，不能仅“默认关闭在线”或把本机生成被误称无AI；不删当前功能、不立即实施。方案B：其他已获准地区先行，按实际可用AI/隐私合规与签名准备，大陆待上述证据及用户选择。用户决定storefront、真实研发主体及正式提交/付款前仅准备资料，不擅自限制地域或发布。该项非视觉/功能修复，不因此单独构建。

## 12 月 25 日 22:36 · #793 真实正常设备CI、完整终止边界验包

- source `28e4ab2972770efc6af0f624b481d90b72810f41`，[#793 run 51799493334](https://github.com/sleepy177/FocusClock/actions/runs/51799493334) 实际两个job均success，Xcode26.6 iPhoneOS Release **BUILD SUCCEEDED**；32份实际Git blob与本地预检完全一致，Swift parse及XcodeGen过。Mac真实新增日志：8个0/短/休息结束无历史或今日增量、8双写结果、不同ID legacy/queued独立、旧数组first-end/corrupt-key、新owner保护，全部先前35s/70s首事件、原子备份/旧偏好/删除/阻塞写、12计划、8计时/8Activity/4串行、6336潮汐/32停靠、2340持握/2002软光/9直切、1212整球/44唯一代表/5324刻线/隐私隔离通过。无UI/模拟器/演示。
- [唯一 artifact 17853149678](https://github.com/sleepy177/FocusClock/actions/runs/51799493334/artifacts/17853149678) 外ZIP **135494940** 字节 SHA `58161970e621f2356bfa5ff2fd17020c6c0e2730dfe1cb663e888b65e0595d64`，实际下载外CRC、仅FocusClock.ipa；内IPA **135765426** 字节 SHA `4ba3a062101a5f5983dcb71eba40ebe74fa1e51b511a046b4dbee8a3644e8f47`与CI一致、内CRC/双ARM64未签可执行/无provision、主App标准PrivacyInfo CA92.1/1C8F.1与OtherUserContent、Widget 1C8F.1、真实Metal92956B、BGEEN132515210B与BGEZH94165024B均实核；已保存Library，主Dot已一次性交付，不重复发。
- 保留用户最新视觉且本轮未触碰Metal、MoriParticleView/眼睛、整球扫掠、输入形态/动效、通知及四页。真实签名AppGroup、强杀/断电、健康/输入/视觉性能，App Store准备与生产隐私仍待实际核。
- 下一可靠性候选源码实证（尚未修改): 当前startSession/togglePauseResume在实际本App先改活动/暂停UI、Mori行为再忽略syncHomeWidget返回（ContentView7294–7355）；Widget start/toggle同样在snapshot save失败也post sync/Activity（FocusWidgetIntents 87/126）。缺失command hint时用户操作亦可能覆盖不同ID/阶段的新共享状态。应以实际存储确认先于状态切换、按真实sessionID/phase拒绝旧操作、保护不可读共享snapshot（非免费签名真机确证的故障），由主Dot协调下一合适合并。

## 12 月 25 日 22:26 · 完整终止事件边界合并（源码，正常设备CI待核）

- #792真实CI/IPA完整验包、已由主Dot按用户偏好给实际GitHub下载；本次不重发旧包，不动任何Mori/44刻线双眼、原生Sweep、真实健康吸入、浮栏/光场、R角、通知、任务导航曲线或其它用户确认视觉；main/Worker不动，零模拟器或demo。
- 依#792最新源码实证：App在批量处理多个旧pending前先单独识别/保存精确legacy ended snapshot；若同一hint不是这些ID的journal，不能因批量处理而吞掉。只消费观察到同一命令令牌，实际exact事件持久化且实际restaged idle写成功再确认；其他旧ID原样留存。旧数组同ID选择第一个结束而非最后，enqueue迁移前亦优先旧真实第一事件；现代独立key已存在却损坏时不从旧重复副本伪装成功，原字节保留。读侧不改存储。延迟idle发布时不同活动owner或实际更新后的新idle优先，不能被较旧结束重置，纯共享策略可实际host验证。
- 所有真实终止ID均进入非健康共享journal，包括0秒、<10s误触/短轮和休息（不创建记录本身不能视作已持久化结束）；缺journal且无实际可写历史时仍原事件冻结/重试，不发布假idle。短轮/休息不写历史行、不增加today值，也不在重复/跨进程replay中重复应用Mori学习结束事件；正常有效专注的真实历史和原Mori生命状态保持。正常有效记录仍实际原子写后才ack，新的不同ID不能重置已开始的更新会话。
- 已真实跑33份文件（32份源/配置及实际Python preflight脚本）原有和新增静态合同成功。新增真实Mac Foundation用实际计时8个0/短/休息终止组合、8个写入结果、不同ID legacy/queue独立ack、第一次旧47s不被80s覆盖、损坏key/原legacy保留及新旧owner策略，不读取真实用户记录/容器，待正常设备CI实际核验。无功能假测或视觉宣称。文件原子/Prefs回读不是绝对断电安全，后续实际签名/强杀重启/共享和真实设备性能仍待。

## 12 月 25 日 22:20 · #792 真实设备CI及验包完成

- source `396597335e71ba5172714e13541f49a4d7045bf4`，[#792 run 51797285801](https://github.com/sleepy177/FocusClock/actions/runs/51797285801) 真实两job success；32份源/配置实际Git blob与本地预检一致（另Python脚本自身），Mac原有全部Contract/Swift parse/XcodeGen和Xcode26.6 iPhoneOS Release **BUILD SUCCEEDED**。真实新增host日志：35s first-end抵抗70s duplicate、缺/损坏journal原数据保留、legacy手动/自然/正计时/idle、四写入结果；原子历史真实文件原本损坏备份、权威文件对旧偏好、删除、invalid UTF8、无法写保留全过；旧Host 8计时/8缓存/4串行/12计划/6336潮汐（412旧界外）/32停靠/2340持握/2002软光/9直切/1212整球/44唯一代表/5324刻线与隐私隔离均通过。
- [唯一 artifact 17853965824](https://github.com/sleepy177/FocusClock/actions/runs/51797285801/artifacts/17853965824) 实下载外 ZIP **135492570** 字节 SHA `5869a69b1f103128eb184ca9d8eb52a2c5d6bb8258c1a550dc856051e3316d04`，CRC、唯一FocusClock.ipa通过；内IPA **135763872** 字节 SHA `744c23fb2ecee44df3fc9c54b0d520bbe56ca441779040f26fd8b2c8978252c7`与CI一致，内CRC/ARM64双未签二进制/无profile/两标准PrivacyInfo（主CA92.1/1C8F.1/OtherUserContent与扩展1C8F.1）/真实Metal92956B与双模型完整。已保存Library，主Dot已向用户交付真实验证与GitHub下载（勿重复发）。未启动模拟器或demo，未改任何用户确认视觉/Worker/main，真机签名/共享容器/断电/光学仍待实际核验。
- #792已实现核心实际历史/有历史轮的真实第一结束事务，但另两项源码边界仍要补：有不同ID的旧pending时，legacy exact finish hint可能在批量drain前被无条件consume；<10s短轮与休息不应写历史，但当前本App仅requiresHistory的events写journal，若其idle写前进程停止会重现已结束的短轮/休息。主Dot明确下一合并：先处理exact legacy且不消费无关命令；所有真实结束先持久化非健康journal，短/休息无记录、不增今天总量、不重复影响学习，补宿主及源合同。非真机确认bug，按明确实际源码修。 

## 12 月 25 日 22:10 · 结束记录事务与旧版本恢复（实际源，设备CI待核）

- #791真实正常包已一次发用户。接续只改本地记录/共享计时可靠性，不改任何已确认的珠光、44短刻线双眼、Mori健康吸入/完整弧光、宽柔光/竖条、同心R角、四Dock直切、任务曲线及通知。main、Worker不动，严禁主动demo/模拟器。
- 具体实证：原本App finishSession未检查saveRecords结果仍清active身份/发idle；widget enqueue未验证成功就重置未来计划；legacy finish先还原空闲剩余总时长再尝试旧结束，导致旧手动记录无法正确恢复。新共享事件必须是实际结束snap、同ID/合法截止/时长；第一次已接受journal占有该ID，重复70秒不会覆盖实际35秒先结束，损坏key不覆盖。legacy hint只从原ended snapshot恢复，已restaged未来计划/不确定时间不捏造；无ID的确切旧事件先持久化单一ID才入队，消费hint仅在确认可恢复后。App与Widget均需实际接受history/journal后才发布idle，Activity发布在idle写成功以后，保留新逻辑owner；双失败在本App内存冻结原始事件并暂停重试，不将失败当完成。短于10秒继续按原规则不创建历史。已保留新计划和旧任务归属独立。
- 本机专注历史独立于任务，以App私有受保护的 `FocusRecordStore` 文件为权威；同目录临时文件回读验证+FileHandle.synchronize+POSIX原子rename后才移除旧UserDefaults重复源，逐行恢复的原始损坏UTF8必须先原字节备份。不可读取canonical时不以旧偏好/空记录替代，删除也仅在实际提交成功更新界面，先处理该ID未确认journal防复现。现有本机记录备份政策保持不变；仅本App本地实际健康/手动状态保留在历史，不进入Widget journal或AI。若两种写入都失败且进程终止，无法诚实保证内存事件仍在；若仅共享journal成功但进程在本地写之前退出，焦点时间和归属由journal可恢复，私有可选readiness可能缺失。不声称UserDefaults回读或原子重命名提供完整断电事务保证。
- 本地以实际33份源/配置文件运行正常Python预检已过：144贴边，2002宽光、2340持握，96布局/38592通知，32+16计时逻辑，1616吸入，1212整球，44唯一代表/5324线样、4913色域和51Float、全部旧+新增源契约，无模拟器。新增实际Mac Foundation host将执行35秒first-end vs 70秒duplicate、缺/损坏journal、legacy手动/自然/正计时、四种写入结局，和历史实际原子文件的迁移/精确损坏副本/旧偏好隔离/删除/不可写保留，真实Mac及设备CI尚待核。只做一次有意义的正常iPhoneOS Release，后续按实际日志。如实际签名/真机/断电未证，明确列出。

## 12 月 25 日 21:49 · #791 正常设备编译、完整验包与四组修复交接

- 原独立 6.3-Astra Ultra Work 于21:29正常恢复后确实完成四组源修复，实际 source `035dea1d94fa17c7e7fa4caf85715ca8c15ec842`（分支 `work/mori-life-system`，main `41c4adc7` 不动）。现原独立窗口的周额度真实耗尽，恢复时间12/31 00:04北京前不反复尝试；主Dot与当前可用6.2协作单线续接。无额外构建、无Worker部署、无模拟器。
- **原生Mori输入/取消与健康转移**：delegate只接受当前真实UITextView，不让卸载编辑器覆盖新草稿；收键盘以实际resign成功为准，提交使用最终已确认UIKit文本与同一明确草稿并保留IME。思考时停止按钮放同一真实44pt浮栏，不再是卷走/滑出区的唯一取消。健康吸入期间保持原当前滚动位置，不预先scrollTo顶部，不同时插入真实聊天卡造成布局跳动；真实失败或取消立刻结束准备/吸入并恢复滚动/重试，快速成功也不人为延长AI思考。保留初入健康卡、实际许可、历史/本机/同接收方隐私和用户最新弧光整球+44刻线思考造型。
- **真实吸入剪裁**：旧固定52pt扩张和370位移硬截止已移除，实际卡片frame持续更新、原始布局不变；同一个Metal潮汐shader按当前真实size、进度和方向计算轴向扩张及采样预算，色散仍原生真实内容，非贴图或缩放渐隐替代。Mac host 6336真实运动样本，412超过旧52pt范围，全部在新界内；真实长大字/实机玻璃shader和性能仍待确认。
- **GPU handoff**：第一次frame及入口/退场终点command buffer若实际GPU完成失败，按仍有效renderer generation和目标重新开放回调，防止一次失败后永久堵塞交接，无假成功回调/双球。保留已有Mori光学扫掠和新建任务原生曲线、四主Dock直接切换、R角、持握和宽柔光。
- **任务计划和历史可靠性**：新增 `FocusNextPlan` 使当前活动session的逻辑ID/标题/色/时长保持开场快照，不让任务重命名、改模式/时长、删除或完成改写历史；Widget结束后仅idle恢复未来计划，冷启恢复真实存在且未完成的选择。新增 `FocusCollectionStorage` 独立逐行恢复合法唯一task/history成员，保留原始损坏字符串（独立只读备份slot）后才能替换，Widget完成队列只ack已有成功保存记录的ID。真实Host新增12重启（编辑/解除任务、倒计时/正计时、queued/recorded恢复），两独立损坏和重复集合恢复合规。`saveRecords()` 当前返回实际应用UserDefaults回读成功，**不等价于断电持久性**。下一轮源码尚待检查：本App `finishSession` 在本地记录写入失败后仍清除当前session/发布idle（ContentView 7214–7295，7249–7250）；兼容层单独legacy finish指令缺journal时，新的idle恢复把remaining归total，可能使旧手动完成掉记录（6976/7082）。现代widget journal写入本身也无成功return（FocusWidgetSnapshot 330 / FocusWidgetIntents.finish），下一轮应针对实证处理，勿把#791当作已证实断电事务。
- [#791 run 51793893881](https://github.com/sleepy177/FocusClock/actions/runs/51793893881) 实际两个job success，Xcode26.6 iPhoneOS Release **BUILD SUCCEEDED**。真实Static preflight 51 Float及全部历史固定契约/Swift parse/XcodeGen均过；Mac host 8计时恢复/8缓存Activity/4串行、6+6颜色、32停靠恢复、12任务计划、6336真实卡片采样、受保护迁移与同接收方wire、2340持握、2002静态/慢光、9直切保持页身份、1212整球飞掠、44唯一代表与5324径向刻线参考均过；无模拟器/截图/录像。
- [唯一 artifact 17852007604](https://github.com/sleepy177/FocusClock/actions/runs/51793893881/artifacts/17852007604) 外ZIP **135448050** 字节、SHA256 `d5aa9e279f3e769bd3c10ed99e7ee7998601027a9e6355df5c29d54b563c8a4c`，实下载核验外CRC、仅FocusClock.ipa；内IPA **135719729** 字节、SHA256 `f38bdc502374c068958057157d0f81d8de990eb6155f1a56e1791ef01a7dcf50`，与CI一致。内CRC、两个ARM64未签可执行、无profile/代码签名；标准主App PrivacyInfo CA92.1/1C8F.1与OtherUserContent、Widget 1C8F.1；真实Metal92956B、BGEEN132515210B、BGEZH94165024B。已保存Library且主Dot已一次性交付用户（消息 Sentinel_e82485c7cf748191b06c1524fae27d58），请勿重复发。仍非真机签名验收/正式可上架archive；实际健康、Mori吸入/发送/思考和材质/动态字体、无适配AppGroup的免费签名、正式隐私/远端保留仍需验证。
- **此前唯一用户要求的 #787 演示已终止且主Dot已解释**：第一次临时driver三处Xcode26.6旧日志API导致编译失败；仅纠正日志字符串的一次安全补充 `run 51792539738` Mac job 160117145387 真实排队13:29:51–13:44:52 UTC，15分01秒后cancelled，runner_id=0/step=[]，未分配Mac、未编译或录制，无视频artifact（仅双模型缓存ZIP 3天自动到期）。无法取更具体runner原因，不能归咎产品或妄称有成片。临时workflow/driver已原子清除（`eb251e9a`），正常 #787 IPA此前已一次交付，严禁再次启动演示/模拟器。当前#791普通设备构建与此无关。

## 12 月 25 日 21:30后 · 用户请求的唯一实录，临时驱动纠正与源码写入交接

- 第一次用户请求的临时演示 [run 51791121821](https://github.com/sleepy177/FocusClock/actions/runs/51791121821) 的真实失败日志仅有 `UITests/OwnerDemoOnce.swift` 48/54/104 行 Xcode26.6 `NSStringFromCGRect` 改名编译错误（输出调试日志）；真实录制步骤未开始、无MP4、无artifact，不能声称产生演示。
- 单次授权范围内仅把三个临时日志调用替换成 `String(describing: frame)` 后纠正一次：[固定实录 run 51792539738](https://github.com/sleepy177/FocusClock/actions/runs/51792539738)，不可变源码检查点 `dc0092d5c5ebc4a8fb44ea5ce995d72f7a5d2fb3`。Git真实对比 #787 `dd90a38d` 只有3份文档和两份专用临时文件，App功能源码不变；普通IPA对应工作流没有构建标记并已结束，不重发已交付#787。双模型job实际成功，Mac job目前排队；已核两次actions/checkout@v4默认push事件固定commit，workflow无移动HEAD查询或取消并发配置，该commit仍是分支祖先；主Dot确认可提前清理，以免独立6.3额度等待。本次文档提交立即原子移除专用workflow与driver，后续这次实录只监看、验片，恢复全面禁止主动模拟器/UI测试/截图/录像。若失败不再次续录或改真实产品，只如实报告。
- 21:29原独立6.3 Work正常额度已恢复，由主Dot单线交接：原窗口当前只读审查，确认本次清理后的Git HEAD再由6.3继续后续产品源码。请勿再次运行此临时任务。录制最终是否完成/实际画面与帧数由主Dot及接续者写回；当前不宣称实录完成。正式设备构建、完整粒子引擎/当前真实思考环、真实光学/隐私逻辑均不受本次临时驱动影响。

## 12 月 25 日 21:17 · #787正常设备CI真实成功，用户20:53单次新演示

- [#787 run 51790099329](https://github.com/sleepy177/FocusClock/actions/runs/51790099329) source dd90a38da93e44c312cbeddb923597c3fe587a17，真实两job成功。#785/#786确切Mac宿主日志 CGSize.zero/CGSize与CGPoint的Equatable overlay没有引入；最终显式CoreGraphics及实际标量比较，不改几何/粒子/光效、不取消回归断言。Concentric Rectangle官方Shape不必假定InsettableShape：用同一真实shape上的装饰stroke和其形状内限，玻璃/输入与实际热区不裁；#787已确证SwiftUI/Metal和设备正常Release成功。
- 真实 CI 和 Mac Foundation：2340镜像且不截断持握姿态、2002软光样本和Reduce Motion静止、9次直切唯一owner/访问页状态、1212可逆飞掠、44个真正身体代表/5324刻线间隔参数，8计时、8共享缓存、4串行、32停靠恢复、受保护迁移/损坏保留/清除和同接收方wire、通知/吸入/实际颜色参考均成功。唯一 [IPA artifact 17850910644](https://github.com/sleepy177/FocusClock/actions/runs/51790099329/artifacts/17850910644)，outer ZIP135420690字节、SHA256 19da0e9e42d8ab1fcb13e790d3fb68411cc86dc723e1e3fbfe5ab2af6bcdea44，实际下载外ZIP CRC并确认唯一FocusClock.ipa；内IPA135690685字节 SHA256 f34c7f84cb26fe23c0a1ef4022bd7f5b89da24604a9a5803384e35ab21dd1d91，内CRC、ARM64 App及Widget无签名命令/profile、真实Metal和BGEEN/BGEZH、主App标准PrivacyInfo（CA92.1/1C8F.1/Other User Content）、Widget标准PrivacyInfo（1C8F.1）及#784新本机隐私键全核；主Dot已一次性交付用户（消息 Sentinel_621788ffe2208191a542896cef280e3c），不再重复发；不宣称实机视觉通过。
- 用户20:53:24明确要求改完直接给真实思考演示，现仅对已完成设备编译的固定 #787 产品源码例外运行一次。临时驱动以真实UIKit键盘Return/Send为主、实际可用AX frame才点击收键盘/箭头；录制握手成功再动作，实际离线合成普通问题、不假状态/不延长思考/不调用真实用户数据、观察真实Mori完整弧光/健康卡吸入/圆刻环眼睛/返回、新竖条宽柔光、四Dock硬切及用户赞许的新建任务曲线。录不到结果如实，原始VFR保留、不虚补帧。临时source仅专用workflow/driver与本记录，正式普通IPA不再次构建，Worker与main不改；[实际单次实录 run 51791121821](https://github.com/sleepy177/FocusClock/actions/runs/51791121821)，不可变head 6fcab92ca749f1d9166577ac07dadd7f89f690dd 与#787已验证产品源码只差此说明、单次workflow与驱动；Apple Silicon双模型准备成功、当前真实iPhone Simulator应用/driver编译。结束删除临时文件恢复全面日常禁止。

## 12 月 25 日 20:33–20:55 · 最新视觉纠正合并（源码，实际 CI 待核）

- #784已正常验包且用户已收，不重发。20:33/20:33:34用户明确底部设备R角四边自然等距与其它视觉对齐。实际旧源主标题未采用大屏主内容宽度，任务独立620而主内容随profile；Mori健康卡22(+2)/620、底栏18/756边距/宽度不一致。新共有 FocusVisualGrid 20/22/28与520/560/640按实际容器，主 header/任务/洞察/设置及相关日详情相同网格，Mori正文/顶部按钮/底栏同一网格；native UITabBar本身保留系统自适应。底部玻璃/实际焦点outline/发光同源 [Apple ConcentricRectangle](https://developer.apple.com/documentation/swiftui/concentricrectangle) .concentric(minimum:.fixed(24)) 真实容器角、竖条仍为胶囊，未猜私有物理屏幕R值。fallback保持原材质，不缩实际命中。不同机型光学对齐仍用户真机。
- 20:34用户查白色扫过，原#781源录像实帧169.815s任务→专注确证浅色几何波前裁过旧灰卡（不是独立白色shader）；165.565到165.600s洞察→任务原片有切换，录制不足以再区分其它光带。20:49用户明确“四主界面硬切就好”，20:49:53再次认可新建任务曲线。**覆盖旧Dock波浪规范**：删除主Dock wave/旧动画时钟/遮罩与旧completion，直接禁动画的选页事务，四页真实身份按首次访问挂载以后保留，隐页不可命中/无AX/共享命令/活动Mori；同一稳定主题underlay和系统TabBar触控保留。不存在主页面过渡光线/扫掠/淡入或动图；task-create、日周月来源与原生zoom、通知可逆玻璃、环形计时、顶部底部真实渐进模糊均保留。
- 20:35用户说悬浮栏变竖条一卡：原#781接续实际帧83.0–84.5s 125帧，中位10ms、P95 28.3ms、最大45ms、无>50ms；回位91–92s 110帧，中位8.3ms/P95 18.3ms/最大43.3ms；动作之前82–83s最大121.7ms、90–91s最大480ms。因此录制不均但**实帧也有真正视觉问题**：83.66s横栏出边被切，83.95/84.11s旧横轮廓叠小玻璃，91.39/91.51s回位玻璃与内容出现两位置ghost。源证实原同动画重置drag、两个独立native glass matched、scroll margin和measure竞争。新实际可见栏统一缩放并限于视口内、冻结离手姿态，原生 [GlassEffectContainer + glassEffectID](https://developer.apple.com/documentation/swiftui/applying-liquid-glass-to-custom-views) 共一真实ID而不是另叠matchedGeometry，旧系统fallback同一ID，延迟读区margin、稳定测量、真实内容随材质返回后才出现并暂停拖动时光重绘；快速边缘回位仍可打断，草稿/选区/键盘、竖条12×48+44×60命中和实际安全边距原样。实际签名设备性能不能以录像推断。
- 20:35:54用户说旧跑马灯不对。主Dot公开原视频junqhao https://xhslink.com/o/7BqvxAC7PpX 真实后半：0:08 KeyframeAnimator，1:21–1:25三个共享相位的 AngularGradient glow/border/mask，1:58浅底左上/左宽玫粉暖橙内弥散，2:01暗底上缘柔紫橙，非亮段巡回。新独立宽渐变色场共一个慢相位和呼吸，实际同形状内柔光+淡border+透明度场，不用任何trim, 短亮头或追逐，不截实际编辑/玻璃；闲置/竖条同精神，Reduced Motion静态；实际原视频完整后半局部读证覆盖早先未读，不复制代码资产。
- 20:52:49用户明确Mori入口不让粒子主导，用以前“穹光掠过”；本次实际读 [小红书 Sweep 35s](https://xhslink.com/o/8HfbuHvOkuN)，真实浅底页面向源弯、宽蓝紫彩光与模糊、后方真实页露出。官方 [Sweep](https://liquidglass.onemorethink.dev/docs/sweep)、[changelog](https://liquidglass.onemorethink.dev/changelog?c=sweep) 确认3.0.0弧带、3.0.4更换Jakub Distortion Waves（[官方 waves](https://libraries.dev/waves)，现仓已有MIT原生Vendor），后版40%浅底降低近白。尊重最新版：入退场不再全屏分散；已有SwiftUI/Metal真实目标底/健康瓦片继续实际光学变形，宽柔蓝紫光、局部有限折射/扩散、零emitted particles/零hairline，无遮挡Native text/controls。唯一Metal整球根据实际window-space源/目标沿统一可逆弧线走、轻微放大/倾斜/眼睛表情，原始珠光和独立色一致；保留真实冷启动Drawable等待并加不可用直接安全交接，Reduce Motion直接呈现。无web stack/贴图/重复球。
- 20:55:22与20:55:49用户发Thinking Orbs图并明确替代思考形象：只取短小圆角径向刻线环、留空中心和两眼眨眼、若有所思；不加图中的Thinking…文案。官方 [Thinking Orbs](https://libraries.dev/orbs) / [monorepo](https://github.com/Jakubantalik/Libraries.dev)，方向参考；本轮现有Metal独立实现，无引入第三方代码/额外资产。**旧60珠点约束撤销**，同一36,864实际身体点每个归44稳定径向槽、每槽唯一固定实体代表变成短圆角线，followers连续淡出、实际眼顶点保留并进入空中心，明暗可读、轻微广域呼吸而非机械追逐，Reduce Motion稳定，真实思考chatScatter才进入并可逆回完整球；独立颜色、健康卡吸入及真实网络/离线状态/明确许可未改。普通触碰只轻柔表情和有限软体释放，不把真实思考符号误触发。
- 20:53:24用户明确要求**改完后一次真实demo**看新思考、真实输入发送/吸入及弧光入退和新光效；本轮正常构建仍仅真实device与宿主，不启模拟器。只有当前实际完成源码/CI成功后，才能固定新源码临时录制，真实离线安全输入和可确认实际发送、不得假状态；保存源帧VFR，不补帧，真实缺项如实，清理临时workflow/driver并恢复禁止自动演示。无需为了录像重复IPA。
- 实际本地执行32份源/配置的完整CI Python合同成功（144贴边、2002宽光、2340实际持握参考、38592通知、32+16恢复、1616吸入、1212整球飞行、44唯一代表/5324刻线、4913色域：眼3.31:1，径向线亮3.47:1/暗5.67:1，空心眼9.08:1，51Float及YAML）；合同更新只替换用户明确拒绝的旧60珠点/全屏粒子/主Dock波浪/trim跑马灯，保留其它所有不退化合同；实际 Mac host新增纯页面所有权/格参数/拖动姿态/宽色场/整球弧与径向线数值，待实际CI。仅开发分支，Worker/秘密/main不改、不发布；真机权限/签名待核。

## 12 月 25 日 20:33–20:34 · 用户视觉对齐纠正，#784核心验证完成

- 用户20:33明确：“对齐一下r角，就是那个设备底部那个四边等距”，20:33:34补充“有些地方视觉对齐”。20:34用户又问切换界面时“扫一道白”是否修好，随后对初步归因纠正“哦不是”“你再查查”，暂无新附件；此处可能有别于#775已处理的整页白闪，下一轮独立审计现存四Dock wave/真实白边/辉光/混合层和已有实录，未证实不可先删掉已认可转场，不新录。固定验收：底部悬浮Dock、Mori底部输入栏及其它真实同类浮层的外轮廓与设备/所在容器圆角**同心等距、自然内缩**，不能把所有角任意改成固定相同半径。检查安全区/home indicator，横竖/窄宽及iPad适配，优先公开原生 concentric / container shape 与相同布局边距；不读私有屏幕cornerRadius或假称实测物理角。四页主要内容合理共享视觉网格、对齐文字baseline与图标实际光学中心/≥44pt命中、同行卡片与胶囊边缘、Dock与composer统一间距；保留已有视觉认可、材料、圆环、流光、竖条、原生共享转场及真实可逆动效。只修源证实的错位，不因新要求重建本次旧包；光学效果最终由用户真实设备验证。
- [#784 run 51784313623](https://github.com/sleepy177/FocusClock/actions/runs/51784313623) e777de0ea1db6b3311bbe47e6e72a66d4b247a86 两 job 实际成功。提交前逐核31源/配置blob；实际 CI 144停靠、5005周线、96通知布局/38592双向样本、1616潮汐/101 Dock覆盖、4913色域（眼3.31:1，亮/暗运动3.24:1/5.72:1）及51Float合规；真实 Mac Foundation 8计时恢复、8共享缓存/4串行、6 invalid/6 roundtrip外观、32停靠恢复状态；本机历史空/迁移/稳定ID、权威reload/clear、孤立 staging 清理、畸形/损坏/受阻保留、只同一规范接收方的实际wire均通过。Xcode26.6 Release iPhoneOS **BUILD SUCCEEDED**，未执行正常模拟器/UI/截图/录像，无 Worker 部署。
- [唯一 #784 IPA artifact 17847758323](https://github.com/sleepy177/FocusClock/actions/runs/51784313623/artifacts/17847758323)，外ZIP **135450853**字节 SHA256 5c3d44a1e5205fd37fd2f9a89e84aacb20bf1071d59d879c358193ed8a8c71f1，实际下载外ZIP CRC与仅FocusClock.ipa，内IPA **135720505** 字节 SHA256 b00ae74ef5da249906c6ec71cfe59576bd49073f4176b7590cbe0d098a6cd5bb，内CRC、ARM64 App及Widget无签名命令/profile、真实 default.metallib、BGEEN/BGEZH模型、主App标准PrivacyInfo（CA92.1、1C8F.1及Other User Content）、扩展标准PrivacyInfo（1C8F.1）、App二进制实际v2同意/本机conversation-v2/清除入口键均查验。已保存Library、主Dot已于原对话一次性交付#784（消息 Sentinel_81d360d138388191ba4a03a3280b432d）；不因20:33视觉反馈重复发#781/#784或重构建旧版。
- #781用户主动演示原版及手机版均已由主Dot交付：原始87,661,626字节；手机版5,286,829字节 SHA256 223c5ed895efeb771f2e527ec97d72c4e25e1b2b08bddc5e527fc5b10f686fe0，720×1558 H264，全部6161真帧，实际170.781s（最后采样尾部与原170.756667s略异），完整PTS核对：6149帧原时刻不变，12同刻帧只移动一个1/6000秒tick保证单调，无插帧、无固定FPS、无剪动作。实际抽帧色板/珠光、真实竖条、键盘草稿清晰，未成功演示收键盘/发送/吸入/思考/回复（后续源确认按钮44×44、不拦触，录制脚本未记录真实键盘框的估计坐标，不可证明点击命中）；不假称已通过真机。单次临时workflow/驱动已由 d5de1651f3a57bcda7543eec37c18f1e30bfa460 删除，正常全部禁令恢复。
- 待真实签名设备：极端分屏/字号自动回位、文件保护和备份属性、锁屏/冷启动迁移及清除/失败/撤回、同接收方可见知情同意、真实AI与健康/共享计时权限、实际视觉同心等距/光学对齐。勿因未签名IPA或源码/宿主通过声称提审完成。生产日志/IP/保留/删除流程及签名、账号、正式App Store隐私/支持仍待独立核实，不擅自部署/付费/发布。main 仍41c4adc73f7888e806444b3792d71ef84c9ee17b。

## 12 月 25 日 · 已停靠空间变化与本地聊天/明确同意核心可靠性

- 现有#781用户认可的主题圈、通知玻璃、日周月、四Dock、Mori珍珠球/个性化颜色、流光与竖胶囊不重做。实际旧源 hasRoom 只阻止初次停靠，已停靠后极端分屏/大字号造成不足空间无监听；正在拖动也可能恢复后重新进入。新 MoriDockRecovery 只在活跃且已测得有效视口、确实不足时回底部/取消未完成拖动，监听实际视口/hasRoom与live chrome，保留原单一UIKit编辑器、草稿、选区，自动回位无额外触感/不弹键盘、Reduce Motion仍遵循；不改变正常用户认可效果。32组纯Foundation实际策略待CI验证。
- 旧聊天 JSON 在 Mori 子视图 AppStorage/onChange 中，关闭后父级请求结果保存依赖子视图存在，设置无清除入口。新父级单一保存归属，活跃App安全读取，不能覆盖不可读记录；旧 mori.chat.conversation.v1 JSON成功迁移（保留本地内容、localOnly并分配/持久稳定消息ID），新 Application Support/MoriPrivateHistory 文件，iOS文件及目录显式 Data Protection completeUntilFirstUserAuthentication，目录与每次受保护的临时替换文件设置备份排除，校验实际内容并同目录POSIX原子rename成功后才移除旧重复偏好。损坏/权限或写失败不以空值覆盖；权威空文件阻止旧重复复活。实际属性需签名真机验证，不宣称擦除以前备份。
- 设置新增独立“清除本机对话”和必要隐私提示，明确再次确认，提交真实权威空文件后清消息、未发送草稿、取消/使在途ID失效及删除已知临时副本。失败不主动抹掉现内存或旧正规文件，保持可重试。专注记录、任务、健康、Mori颜色、在线授权独立，不自动清实际记录。已发服务器和旧备份不由此删除；实际远端保留/删除与支持渠道仍提审前独立核实。
- 旧授权文案过度简化：默认Worker明确用Cloudflare来源IP限频并转交DeepSeek；自定义服务未必转DeepSeek。新v2以单一父级AppStorage绑定，旧v1不再授权网络，只有用户主动在线发送/重试时显示规范实际HTTPS接收方、默认链路/IP连接处理/保留不确定性、自定义后端未知、可拒绝继续本机或撤回。授权绑定精确接收地址；线上上下文只选同一接收方明确发送的线上内容，旧无接收方标记、本机、其他服务历史留本地，不自动分享。显式重试仅重标记用户选择的最后一条；真实wire只有role/content，无id/provenance/健康或专注任务字段。真实发送前复查许可，撤回/清除拒绝迟到的结果；保持禁止重定向重放、真实设备端助手不上传。
- 实读 Worker代码/config与自动部署触发条件：work/** 的 worker/** 或部署workflow push会真的写Secret/deploy/在线烟测；本轮不改这些路径、不调用真实服务/密钥。官方Cloudflare配额为地域近似，不是严格全局/认证；生产观测/日志/IP保留、DeepSeek下游API约定未核实。消费端隐私政策不等同下游约定，stateless上下文不是零保留，见 [独立Worker/本机隐私实证](Worker-Privacy-Audit.md)。提审前须核查实际部署、第三方保留/支持、公开隐私/签名/真机权限。
- 最终source-only门槛实际检查31个源/配置通过，保留既有144停靠、5005周线、4913色域、51参数、通知/潮汐/Dock合同。新纯Foundation迁移/清除/失败保留、接收方过滤/必要wire、32停靠状态回归定义，待唯一正常iPhoneOS Release真实宿主与设备编译后才报告实际CI。除用户明确本次真实#781演示，严格禁正常模拟器/截图/UI测试/录像，不发布、不部署、不改main。


## 12 月 25 日 20:18 · 用户主动要求的 #781 单次真实演示已完成

- [本次实际录制 run 51781170844](https://github.com/sleepy177/FocusClock/actions/runs/51781170844)，实际 Apple Silicon macOS 26 / iOS Simulator 编译成功、录制与artifact上传完成。临时 wrapper ada2a4007efb9713f8099edcb0c583f75075b50f 与已交付 bac29931 源码区别只有临时演示驱动、workflow 和项目说明；产品源码未改。普通设备 IPA run 51781170824 跳过。
- [真实原始 MP4 artifact 17848065646](https://github.com/sleepy177/FocusClock/actions/runs/51781170844/artifacts/17848065646)，外ZIP 87382221字节 SHA256 8115f2854ef8adbbdf2302156f5702c14b942ad2f2bc96ceb312e4b89cde41d2，实际下载 CRC 通过。原 MP4 87661626字节 SHA256 62e07352ed698be206e214cf121837d260be406f13546ac4030d50fb2636de6b，1170×2532、170.756667s、6161帧、真正 VFR 平均36.08fps，帧间隔中位16.667ms/P95 66.667ms/最大5.567s；抽样48–53/79–86/86–93/104–110/134–140/159–166s的连续缩图哈希无相邻完全重复。不是稳定60fps，存在长间隔；不能把模拟器/录制性能直接归因真机。保留原MP4原始帧和质量，不补帧，不固定为30fps。
- 实际帧与日志：Settings 颜色预置触发、桃色/恢复默认/薄荷展示真实变化，薄荷色在洞察与Mori实际页面一致；初入健康卡、真实长按/往右边拖、竖贴边（实际可见流光）、点击回底部、真实UIKit键盘与非隐私普通草稿、Mori退出及任务页。日志中键盘隐藏为false、自己消息/离线回复AX未观察，视频中草稿一直保留而未完成发送；**未实际录到成功发送/吸入/思考/回复/键盘收起**，不宣称这些运行正常，也不等同真实设备已复现缺陷。实际用户反馈与源级命中路径需后续核实。没有联网假状态或个人数据。
- 本次仅为用户19:53主动要求之单次例外；完成后删除临时workflow和驱动，不再重录，后续正常一律无模拟器、截图、UI测试、录屏/demo，仅源码/宿主Foundation/真实iPhoneOS编译及用户真机。#781正常IPA既已交付，不再因本次演示重复发包。当前正在准备下一轮回位与本地历史/明确同意实质修复，不混入本次演示。

## 12 月 25 日 19:53 · 用户本次主动要求 #781 新演示（单次例外）

- 用户明确要求再看本版真实 demo，并反馈前次录像卡/帧率偏低。此次只为该明确要求，固定已交付 #781 产品源码 bac29931b0032eb6e947476d6c85c0d896c1c2de，当前 5ad1bcad 仅文档变化。本提交只临时真实 Apple Silicon 单次驱动/工作流与此共享记录，不混入下一轮保护聊天历史/回位修复、不修改产品源码，不部署 Worker、不为录制触发新 IPA。
- 实际展示目标：真实原生 Mori 色预设/同源 Metal 活预览/恢复默认、实际着色的Mori、横底栏闲时流光/真实拖到右侧竖条/流光/点回位，真实键盘、安全本地消息发送及可能的正常吸入/回复、简要四页上下文。未覆盖内容据实，不注入假状态/延长思考/使用真实个人数据。
- 录制保留真实 H264 可变帧间隔；使用标准 Apple Silicon 和可用较轻机型、无并发截图/额外 UI 测试。前次原始平均约34.3fps，交付裁剪时曾固定30fps，不能据此归咎真机。此次不补帧、不强制30→60，实际检查源/成片帧率、间隔与重复抽样。如果实际录制卡顿，区别模拟器运行/录制和真实App，不能声称真机60Hz。仅本次，不反复重录，结束删除临时文件并恢复全部正常禁令。

## 12 月 25 日 19:26 · #781 最新三项已真实编译、验包并交付

- [#781 run 51776353036](https://github.com/sleepy177/FocusClock/actions/runs/51776353036) source bac29931b0032eb6e947476d6c85c0d896c1c2de，两 job 实际成功。用户19:00认可#776现有整体演示（除了要求停靠条必须竖向），19:01要求Mori自选色与光泽、19:03发真实流光教程。已跨窗口同步实际9秒原位置交互视频与流光教程题/封面/开头代码的局部读证（后半未完整播放）。这3项已在#781合并实现，保留#780真实核心逻辑修复和既有成熟效果。
- 实际 CI 复跑：27个源/配置 blob 提交前逐个核对；144停靠/安全空间、5005真实闭合轮廓seam参考、4913色域（最低参考眼3.31:1；亮/暗运动3.24:1/5.72:1），51对齐Float及所有既有合同成功。新增宿主机真实Foundation颜色解析通过：默认、6非法输入、真实RGB、6 round trips、色域夹紧和无效分量 guard。原8组计时恢复、8缓存/回退动作、4串行异步效果继续通过。真实 Mac Xcode 26.6 iPhoneOS Swift/Metal Release BUILD SUCCEEDED。正常构建未启模拟器、测试UI、截图或录像。
- [唯一 IPA artifact 17845575911](https://github.com/sleepy177/FocusClock/actions/runs/51776353036/artifacts/17845575911) 外ZIP 135398573字节 SHA256 3c49228d48b8824d3907be115bf89bfa8ee35674e73d7435023aaa789189b0e4；实下载双CRC，内IPA 135669577字节 SHA256 3ec746e22e528f1edbf84fdf612f0daa033bf21648e9663899885ec09c82376d，App/Widget ARM64未签名、Metal实存、双离线CoreML、主/扩展标准PrivacyInfo.xcprivacy及原reason实存，实际App二进制包含新Mori本地颜色 preference key。已由主 Dot 在原对话**一次**交付已核#781IPA及GitHub备份（消息已确认）。#780只为可靠性备选，不再次发送；此时停止，不为了文档或演示另建。
- 用户真机待核验：设置“Mori 颜色”自选/恢复默认与实际全部阶段材质一致，暗/浅主题、低动态、真实细线光泽；12×48竖胶囊/44×60命中、拖后回位/草稿、键盘收起，真实收敛与健康卡吸入和回复。视觉演示以往用户已认可的是旧#776实际录到的部分，不推断#781新色效或未录功能已验收。唯一额外短续录51772448429无runner步骤、没有新视频，已清理，不再录。
- 下一次相关可靠性：新 hasRoom 阻止不足空间的新停靠且中心夹在视口内，但已停靠后若极端分屏/超大字号突然无足够头部空间，当前没有 hasRoom 变 false 的自动回位监听，可能碰到头部（源码风险，非真机已复现）；后续在有效页面内恢复同一底部控件、保留草稿/焦点/减少动态，不另造遮罩。提审仍要真实签名/设备共享权限和实际云第三方AI保留/明确同意、本地历史删除、App Store Connect，见 [提审准备](AppStore-Readiness.md)；不付费、不提交、不改main。

## 12 月 25 日 19:15 · 合并实现用户19:00–19:03的三个具体要求

- 对已认可 #776 交互与当前可靠性 #780 的最小设计合并，不重做其它 UI。实际改动 ContentView.swift/MoriAppearance.swift/MoriParticleView.swift/MoriParticles.metal、project.yml 和设备静态/宿主回归流程。源级预检通过后唯一正常 iPhoneOS Release，未启动模拟器、demo、UI XCTest；不动 main。
- 竖停靠布局采用真实读证12×48pt极细胶囊、3×34pt内芯，实际44×60pt独立热区；按钮物理左右外向对齐，不用RTL语义偏移，左侧保留28pt系统返回余量，垂直可用空间和顶部/底部实边界约束，预览与实际同一个计算中心和纵向轮廓。保持底部横输入/握持区、同一个 matchedGeometryEffect 玻璃身份、拖动回撤、点击回位、真实选区/草稿/键盘以及健康/AI隐私和无障碍动作。
- 流光是实际 Capsule 闭合轮廓 trim 的连续段，seam 两段连接；低饱和 violet/rose/amber 局部角梯度及薄柔光晕，只有光层向真实形状内裁，不覆盖玻璃/文字/输入/命中。底部空栏与竖条都共享逻辑；仅可见活跃扫掠时 TimelineView 约30Hz，其余间隔没有该光的逐帧工作，减少动态显示静态细光，保留已有真实焦点提示与键盘。
- 原生设置新增独立于主题的本机 Mori 颜色：默认仍为原珠色、6个柔和预置和实际可见原生 ColorPicker、恢复默认、同源小尺寸 Metal 活预览（只在设置拥有页面活动）。新纯 Foundation 参数解析对无效/旧空值回到原默认，存储合法sRGB而非网络；真实51个对齐浮点Uniform中的实际R/G/B和方向强度进入每个活跃源、目标、思考、过渡、返回及halo。同一已有36864主体/每眼1401稳定点，60代表思考组/眼睛几何不变。默认强度0保留原材质；自选色按真实反射光、柔和阴影、高光和对比明暗计算，而非绘制第二球、贴图或替换角色。暗色选择按最低可读材质亮度做适量提亮，预览反映最终材质。增加原生宿主实际颜色解析/round-trip检查（待真实CI执行）。
- 完整本地 source-only gate 实际通过：144组左右停靠参考、5005组真实周线seam长度、4913组sRGB色域；参考最低眼3.31:1，光/暗热量点分别3.24:1、5.72:1；旧通知96布局/38592双向拖拽、1616健康潮汐/101 Dock覆盖、60代表点、47+4=51参数等全部继续通过。本地数值、源码和YAML/脚本不是渲染或真机验收；27个源/配置实际blob在提交前逐个比对。真实触摸、玻璃/光晕和色泽、暗色/Reduce Motion、快速切页、发消息/吸入与用户真机行为仍待实际验收。既有签名、隐私及提审条件不变，不宣称上架。

## 12 月 25 日 19:06–19:10 · #780 核心可靠性实际验包及原帖读证

- [#780 run 51774045155](https://github.com/sleepy177/FocusClock/actions/runs/51774045155) source 1452a38d36aecadb33cc4cbe107b63325c6d574a，两 job 已实际成功；完整静态合同包含 26 个预检运行所用源码/配置 Git blob 实际比对。真正 Mac 宿主 Foundation 程序输出8组计时/正计时恢复、8个正式与 fallback 缓存命令核对、4次故意跨 await 的串行效果成功；真 iPhoneOS Swift/Metal Release BUILD SUCCEEDED。没有正常模拟器测试/录制。
- [唯一 IPA artifact 17843599449](https://github.com/sleepy177/FocusClock/actions/runs/51774045155/artifacts/17843599449) 外 ZIP 135355905字节 SHA256 4bafc67029a59981fc5c14fd13d39e3e79a2f9a2fb7d87101e6977c4e40cd8ca，已实下载双CRC，内 IPA 135625097字节 SHA256 b0879ec791865578f239608f94bcf86f372108780629f8c557640ea8771e144e。App/Widget ARM64 无签名 load command/目录/profile，Metal、两 CoreML、App 与扩展正确 PrivacyInfo.xcprivacy 实存。已保存真实备选，是否交付由主 Dot 统筹；此源码未含19:00后竖条/自选色/流光反馈。不能声称用户真机 App Group/HealthKit/灵动岛已经验收。
- 根 Dot 现实际读到两原帖：[momoKiller 输入框位置交互](https://xhslink.com/o/lTiAIPOAl) 完整9秒操作画面，边缘极细竖条且正文不被遮挡；[junqhao SwiftUI 流光边框](https://xhslink.com/o/7BqvxAC7PpX) 题/描述/封面及视频开头原生代码，后续超时故未完整阅读。原链接先前不可读状态已被实际部分读证覆盖，详细见 Interface-QA。后续合并最小原生竖条、色材质与真实轮廓光；不为视觉反馈再录Demo。

## 12 月 25 日 19:03 · 用户新增角色个性化与真实流光参考，下一轮合并

- 用户 19:01 明确希望 Mori 可自由选色并具备光泽，继续现有接受的默认珍珠球/深眼形态。独立本地选择色、恢复默认、真实同粒子材质高光/阴影和眼睛可读、原生设置选择及预览，不复制别人的角色，不换模型/贴图。19:03 提供 [真实流光边框链接](https://xhslink.com/o/7BqvxAC7PpX)；LinkDigest 无免费额度且页面 inaccessible，未读原教程。已核 Apple 官方 AngularGradient、TimelineView；真实胶囊沿轮廓流光、空闲底部和竖贴边共享逻辑，控制亮度/减少动态、不可遮住原生输入或热区。与19:00竖向条同轮最小实现，保留用户接受整体效果。
- #780当前设备编译仍按原源码执行，不把反馈混进去；这一笔仅同步共享要求，不启动新的IPA构建、模拟器或演示。详情见 Interface-QA/AGENTS。待#780实证后再合并新功能一次正常Release。

## 12 月 25 日 19:00 · 用户认可现有演示并纠正竖向边缘胶囊

- 用户实际查看 #776 148.433秒片段，反馈“完美，但是那个横条不是这样横你知道吗，是竖着”。最新贴边停靠方向是竖向细胶囊、长边与左右屏幕边缘平行；之前60×18横向外观明确被替代，底部输入栏不变。保留≥44pt实际点击区域、边缘安全区/系统返回手势、原可逆长按拖动和回位、草稿/键盘、停靠与预览纵向 Neural Expressive 光；以实际用户认可的现有视觉为基础最小修复。已写 AGENTS 和 Interface-QA，不当作新设计重做，也不夸大未演示的功能。
- #780 [run 51774045155](https://github.com/sleepy177/FocusClock/actions/runs/51774045155) 实际源码 1452a38d36aecadb33cc4cbe107b63325c6d574a，正常设备 Release 已启动；实际源级检查和宿主机步骤完成后已进 Build Unsigned App，竖条反馈不在此源码中，正常完成不重触发。
- 最后一段 Mori 短续录 [run 51772448429](https://github.com/sleepy177/FocusClock/actions/runs/51772448429) 18:59 实际 failure：model job success；macOS build job cancelled 无任何执行步骤，无日志（404），无录像 artifact。不能确定取消根因，不能说真实用户发消息失败。首次148.433秒演示已交付、临时工作流和驱动已从活动开发分支删除，绝不第三次录制或自动demo。

## 12 月 25 日 · ActivityKit 真实 session 身份和串行发布（核心可靠性）

- 实际源缺陷：旧 App Live Activity Manager 创建 Attributes 时另造 UUID；App 和 Widget 各自使用任意第一个系统 Activity、独立异步更新/结束。快速 A 结束、B 开始或暂停/恢复时，旧 end/update 可能误作用在 B 或覆盖新状态。现在 App 与 LiveActivityIntent 使用同一 MainActor 串行异步协调器，Apple 官方 [WidgetKit Interactivity](https://developer.apple.com/documentation/WidgetKit/Adding-interactivity-to-widgets-and-Live-Activities) 确认 LiveActivityIntent 在 App 进程。持久化逻辑 session UUID 为唯一真实身份；旧无 ID 先落盘，旧不匹配 Activity 与重复项只在当前 ID 仍有效时清理。每次 await 后再查已提交的当前快照，结束只作用准确旧 ID，空闲清理重新确认无活跃会话，保留真正自然完成四秒显示。App 先提交真实快照再发布开始/暂停/结束；Widget 先持久化完成事件及 idle，再发布 exact ID，保留 #776 恢复逻辑与用户功能。
- 两个正式 Widget 旧缓存的按钮以前直接 toggle/finish 当前快照，若显示 A 却已启动 B，可能终止 B；旧“暂停”在实际已暂停时再次执行会误恢复。新的 Widget 参数绑定可见 session 与暂停/运行相位，拒绝旧命令并请求实际时间线更新，不改变按钮视觉。无共享能力的明确 stateless fallback 按钮仍作用当前计时（即使 App / extension 签名能力不同），未声称免费签名有 App Group；正常已绑定的缓存动作仍需真实共享能力。真实结束 journal 之前重查同一快照身份及时间戳，不用新的异步状态覆盖以前。
- 真实源级检查已跑：26 个源码/配置对应 Git blob（实际提交前逐个比较），完整已有视觉与恢复合同均通过。新纯 Foundation host 程序使用实际生产 session identity/partition/serial queue，检验 8 组原有恢复、8 个缓存/回退动作和 4 次故意跨 await 的串行效果；必须待 CI 真正 Swift 编译运行再报告通过。正常设备编译不启动模拟器。
- 未改变计时圆环、通知材质/手势、Mori 形象/光学健康吸入/退出/输入栏、日周月、四 Dock 或原生任务新建。实际 Widget/ActivityKit 永远需要有 entitlement 的真机核对；源码、宿主的纯逻辑和 unsigned Release 不是平台行为证明。[提审准备](AppStore-Readiness.md) 列出实际前提：正式签名、App Store Connect、隐私/第三方 AI 与本地历史删除；当前 UserDefaults 跨键仍非事务型数据库，继续审查耐久性。无付费、发布、合并 main 或自动 demo。

## 12 月 25 日 18:56 · 单次演示临时文件清理、原录制继续排队

- 18:42 第一份真实 148.433 秒片段已交付，消息确认，未重发。最后一次短续录 [run 51772448429](https://github.com/sleepy177/FocusClock/actions/runs/51772448429) 固定产品版本 e9ef05b89135f4ac5ffe1bfe025e084cdb3f1b9f（和 ddb421b 真机 #776 产品源码相同；compare 仅临时两文件与 Docs）。模型准备已完成，Apple Silicon build 仍 queued，未产出录像，不声称第二段成功。
- 此专用 run 没有 concurrency/cancel-in-progress，checkout@v4 [官方默认行为](https://github.com/actions/checkout/tree/v4#usage) 固定 push event SHA，实际 run head_sha 已核；后续正常 Device Release 使用不同 runner 标签 macos-26-intel 与独立含 SHA 的 concurrency，不会因本次分支清理而把 #776 短续录切换到新源码。主 Dot 明确批准先清理临时 workflow 与驱动，保留原唯一排队 run 待核实。绝不触发第三次录制、重跑该 demo 或自动模拟器；待现有 run 真实结果再补档。清理不含产品源码与 build marker。

## 12 月 25 日 18:42 · #776 一次演示交付及最后短续录

- [真实录像 run 51770264026](https://github.com/sleepy177/FocusClock/actions/runs/51770264026) 两 job 实际成功，头部 2f77a85 仅专用驱动/工作流/共享档，产品仍 ddb421b。同一 [实际录像 artifact 17843416070](https://github.com/sleepy177/FocusClock/actions/runs/51770264026/artifacts/17843416070) ZIP 通过 CRC 与 SHA 42a4433f1071fa9a8ad4cb6402cf53725dfe3a0ceb1bb48e46554955ad0b8070，原 MP4 200.233 秒，实际抽查33帧。裁掉停顿后 148.433 秒、4.28 MB，已发给用户。真实画面：专注环开始/暂停续计/结束、历史左滑出现红删除和二次确认、日周月展开返回、Mori初入健康卡/入口粒子/真实拖边停靠回位/原生键盘实际输入/退场、任务新建面板。真实画面未证明发送、健康吸入、思考/回复；键盘收起/蓝发送图标实际可见，但 XCTest 按钮识别失败，不能当成真机点不动。任务未保存、设置未覆盖，未夸大。
- 主 Dot 明确要求只对本次演示唯一遗漏的真实 Mori 收键盘/发送/健康吸入做最后一段短续录，使用已录画面中实际按钮坐标，仅改临时工具。没有延长或伪造思考，不复拍其他页面，不额外制作第三段，不产生新的正常 IPA。结束后立即移除临时工作流和驱动，恢复所有自动模拟器禁令。

## 12 月 25 日 18:22 · 用户本次明确要求 #776 演示

- 用户主动问“现在效果是怎么样的给个demo看看”，仅此次录制许可，非恢复长期自动模拟器/测试。用真实已交付 #776 source ddb421b05dbab7e2d531d89940ef3c0feba9f6e3（运行前 HEAD d75daf6 仅文档差异），本次提交只包含临时 Apple Silicon iPhone 模拟器录制工作流/真实操作驱动与共享档，不改 App 主/扩展产品源码，不触发新的 IPA。干净设备、本地模型、真实输入/计时/任务/日期/健康卡，不访问真实私人资源或线上聊天。实际未覆盖/失败如实报告；录制完成后临时工作流和驱动再次删除，未来非明确请求不得做演示。
- 6.3-Astra 工作额度待正常重置；ActivityKit 逻辑身份与异步并发修复本轮先审查、未混进这次演示。当前真实 #776 已交付。

## 12 月 25 日 18:07 · #776 实际设备包与恢复检查结果

- 源码 ddb421b05dbab7e2d531d89940ef3c0feba9f6e3，[#776 run 51766665813](https://github.com/sleepy177/FocusClock/actions/runs/51766665813) 两 job 完成成功；实际 Mac 宿主纯 Foundation 编译运行 8 组计时/正计时/暂停/一次性计划的恢复路径（明确记录 Host Foundation recovery passed，检查不同逻辑 ID 与旧 end 重放），源级 32 个结束身份、16 个前台写入参照及全部先前视觉几何合同通过。源检查 24 项文件 Git blob 与实际提交逐个比对，YAML/内嵌脚本检验。一切不启动模拟器、不跑 App UI、不操作用户数据。
- 真实 iPhoneOS Swift/Metal Release BUILD SUCCEEDED；[唯一 IPA artifact 17841755869](https://github.com/sleepy177/FocusClock/actions/runs/51766665813/artifacts/17841755869)，实下载、双 ZIP CRC 过，外 ZIP SHA256 4978445db9c4d2aeae835b4abad987a40b982170d056ced134fca2c70d9393ec，内 IPA 135573273 字节 SHA256 0ea26fe47818574333eaf7b2b03195133e63f9236bdcb785e40a5c3f30bc404a。App/Widget ARM64、无签名目录/profile/LC_CODE_SIGNATURE，Metal、双 Core ML、两个标准隐私清单及原原因码实存。#776 已由主 Dot 在原对话交付一次已验证 IPA 与 GitHub 链接；不再重复发 #775/#776，不盲目推送中间包。
- 此轮 Mori 具体退场与背景 tick/已结束记录恢复见下一段，不声称真机手感已验收。后续优先查 App 与 Widget ActivityKit 经理间实际逻辑 session ID 与异步更新竞态、记录和任务持久化的跨断电耐久性（UserDefaults 跨键并非真正事务）、权限/第三方 AI 隐私及审核所需正式签名。Apple 审核/开发者账号、真实设备 App Group/HealthKit/Live Activity entitlement 与硬件仍有独立前提。不要为 #776 重跑或主动演示。

## 12 月 25 日 18:00 · Mori 退场生命周期与结束事件恢复

- 接续 #775 已交付、真实起点 dfcf25e7be650ead0bd9495ad8a7fcc7ab56ac5b，稳定 main 保持未改。逐项核对 AGENTS 的长期要求，不改本轮用户已认可的专注环/胶囊、任务新建、通知玻璃左滑、日周月原生来源、主题波前、Mori 同一粒子群/真实健康卡潮汐扭曲。此次不是新美术参数修改。
- 实际旧源码中 MoriLiveChromeReveal 的两个 SwiftUI 分支在 settled 切换时可重新挂载内部原生编辑器；isPresented=false 是渲染交接而非真正移除，却重置了健康/历史布局、阅读模式、停靠位置；边缘短横条没有同样退场 reveal，健康卡视觉准备状态提前清空，渐进 frost 因 isClosing 硬切。新源码保持同一修饰器层级与 UITextView 身份，记录最后真正交互时的排版标志，保留每个真实控件直到移除，边缘和底部共同由现有反向光学进度显示/隐藏。只冻结退场排版，不冻结网络状态或私有用户内容；实际取消即时执行，未发送的精确草稿回滚，接受请求不删历史，退场交互/VoiceOver 禁止命中。初次/重入仍只显示健康卡，上一历史显式进入。Mori 真实请求与物理卡片 shader 未改。
- 两个高优先级数据路径的具体风险已修：1）LiveActivityIntent 在 App 进程后台执行时可更新共享 pause/end；原 ticker 未检查 scene，可能在旧内存 deadline 到零时写回并覆盖新快照。现在只在数据加载且前台、已先处理共享命令后推进 UI 记录；后台仍是绝对截止时间及 WidgetKit/ActivityKit 的真实时间。2）小组件先写完成事件再写 idle 快照，进程若在两者中断，旧运行快照可复活已结束 session；App 手动结束若在写 history 和 idle 之间退出也类似。共享读取按确切 sessionID 查独立事件（兼容旧队列）、不消费/不改不同会话；历史匹配同一 ID 恢复已承诺结束并保留真实结束日期/通常时长/今日实际记录总量；先恢复/写最新快照，再分别确认事件。旧的 finish 命令若面对新的活跃快照只同步而不结束新会话。旧无 ID 运行快照先分配身份再入队。恢复 idle 时对实际过期孤儿 Island 做有状态重查的清理，不触发新计时。
- 增加未来 XCTest 回归定义（本次不运行）与 CI 独立 Mac 宿主机纯 Foundation 源码检查，覆盖正在计时/暂停/正反计时/一次性时长、写完事件未发布 idle、已记录结束及后续新 ID 不受旧命令影响；不会启动 App、XCTest、模拟器或使用真实数据。仍有真实设备和签名/App Group 限制，当前 UserDefaults 跨键不是事务型数据库，需后续审查耐久性与 ActivityKit 跨管理器身份/异步竞态，不能宣称全部永久无数据损失。

## 12 月 25 日 17:36 · #775 已成功并实证核包
- [#775 device Release](https://github.com/sleepy177/FocusClock/actions/runs/51763025210) source e4f5bcb97c3f0499a355e80377e9a76b6c0bde7a 两 job 均实际成功；iPhoneOS Swift 与 Metal 编译完成，唯一产物 [17840282111](https://github.com/sleepy177/FocusClock/actions/runs/51763025210/artifacts/17840282111)。外 ZIP SHA256 6e2edf8a7fe390d1a34c5ed8e032c7e282fbb334bc17fc8bb02376a5524d72e4，实下载验证双 ZIP CRC；IPA 135561706 字节 SHA256 d69bfb4e00f7cff56727a9b8b12a9c6e632d9bfd5ad327fc9d176cbb7014dc79，App/Widget 无签名 ARM64、两本地模型、Metal、主 App 与扩展标准隐私清单及原原因码实存。#775 已通过主 Dot 在原对话实际交付（已验证 IPA 与 GitHub 链接同时提供），不再重复发 #775、#773 或为此刻另外重建。
- 本次 source-only 静态门槛再次完整运行，提交的 23 个源码/配置 Git blob 逐个对应：120 边缘停靠位置，96 通知布局和 38592 双向拖拽采样，1616 潮汐轨迹/应变参照，101 Dock 不透明覆盖算式，30 入口回收几何，60稳定思考珠点，1401眼点每眼，47 Float uniform，YAML 与脚本语法均过。数字为实际静态域，不是 UI 或 Metal 渲染测试。未运行任何模拟器。
- 待真机核对：三日期来源与系统缩放/返回、Dock 快切/背景/触控、健康卡实际扭曲与色散、真实 thinking 与授权/回复/退出、眼点/光效及所有 hit/AX。源码复核另发现旧关闭流程将 isPresented=false（可视退场仍进行）时过早重置会话展示与悬浮栏，可能在退场跳回初始状态；后续应延至移除，保留真实退场布局，尚未确认真机现象，也未为这条单独重建。#775 不宣称全量真机验收。

## 12 月 25 日 17:28 · #774 实际编译纠正
- [#774](https://github.com/sleepy177/FocusClock/actions/runs/51762464915) source 8686675a63479cd92defa068d7f2a3f57d0dfdbe 已实际通过完整静态预检、Metal 和扩展目标步骤，但主 App Swift 编译报告 MoriWaveTransition.swift:239，visualEffect 多语句闭包缺少显式 return，因而实际未产出 IPA。只修此真实类型错误后重试 Release，不启用模拟器，也不削弱静态检查标准。

## 12 月 25 日 17:22 · 对此前反复明确的三个问题实施修复

- 用户 17:06–17:18 再次纠正长期要求，明确这些不是新加功能，而是以前已说过的遗漏/退化：Mori 健康卡开场和真实思考吸入、进出光学黑洞、四 Dock 白闪与遮罩、日/周/月真实日期从原处展开如新建任务。已写进 AGENTS.md 固定防退化清单以及 Interface-QA.md；不得以后因切换窗口遗漏。
- #773 source f99aaedf22dcdc049eff09bbfc5b4e2746f21c5c，[run 51759956603](https://github.com/sleepy177/FocusClock/actions/runs/51759956603) 两 job 实际通过。[唯一产物 17837424481](https://github.com/sleepy177/FocusClock/actions/runs/51759956603/artifacts/17837424481)，外 ZIP SHA256 277992bba865a79e7843b42c7566ae368f1770fef036720c3e17d8fd849597ec，已实下载双 CRC；内 IPA 135577316 字节 SHA256 397d2a8388a26b8ceac590df71a75c118437d804dccc8dd7d8cfed2dd0092530；App/Widget ARM64 未签，双 CoreML、Metal、两份标准隐私清单及原因码实际存在。已保存真实备选文件，不当作本轮吸入/白闪/日期修复已完成；交付由主窗口统筹。
- 实际改动：健康页初始不展开历史，只显示健康卡/必要权限、真实 Mori、浮动输入；导航按钮切换对话历史与健康。发送同步检查授权/请求是否被接受，真实 thinking 起即进入吸入准备（留 180ms 让原生键盘退场并测卡位置），而非先做动画再发请求。可见四卡沿不同的真实中心点与同一目标做收敛螺旋，不先堆叠，原生 SwiftUI Layer Metal shader 用反采样对各卡做径向伸长、切向收缩、弯曲和小幅波长分离，透明 overscan 不重新裁圆角；末尾才消隐。HealthKit 卡片只在本机画面，不加入网络消息。真实进/出波前同一可逆光学透镜作用在主题背景及可采样健康卡，原生玻璃/Metal 粒子仍独立渲染，旅行粒子带克制色散光。秒回消息不伪造额外思考，关闭时取消真实请求及视觉任务。
- Dock 原互补 alpha 掩膜可产生 25% 半透明缺口，改为保留底层完整，来页同一不透明自选主题底并由实际径向波前原生路径覆盖，不减去旧页的 alpha；原生列表和材质不通过位图 shader。未删除动画。日期日标签、周行、月单元都以源日期的实际控件注册唯一 active Dock 对应的 matchedTransitionSource，同一 Task 原生 sheet zoom destination；关闭按钮/左缘右滑返回与原生拖动收起，不再全页淡出或叠伪卡、不改用户认可的 New Task。
- Apple [Shader boundingRect](https://developer.apple.com/documentation/swiftui/shader/argument/boundingrect) 实际用 rect float4，Shader 只采样实际可栅格图层。本轮仍需 device Release 与真实签名后的用户验收，尤其动画色散、快速四页连续切换、真实日期返回与无键盘/授权/关闭竞态。绝不自主启动模拟器或演示。

## 12 月 25 日 17:04 · 追加纠正与合并修改

- 17:02 用户限定全项目 Apple 视觉参考只使用 iOS 26 与 27，对齐最新官方 Liquid Glass，保留 iOS 26 渐进模糊；底层按需要自行选用，旧系统兼容不降低当前系统效果。已同步 AGENTS.md 与 [界面验收记录](Interface-QA.md)，其中保留用户原话、Google 原文、演示与未确认的历史链接。
- 17:00 用户明确停靠为可点击短横条，空栏和停靠时要有 Neural Expressive 引导光及独立收键盘动作。本次与 16:55 通知左滑反馈合并，同轮提交。#772 已核包，未作为这一轮修复交付。正常设备编译，不运行模拟器或制作演示。

## 12 月 25 日 16:58 · 最新通知删除反馈，Mori #772 已核包

- 最新用户纠正见 [Interface-QA 最新段](Interface-QA.md)。用户提供的 11.033 秒原生通知录屏已实读。最高优先级为任务/历史左滑的真实玻璃连续收颈、等高圆角长矩形及可逆宽化。深拉不直接删除，保留明确二次确认、专注胶囊及新建任务展开。现有 #772 是用户反馈前已启动的 Mori 版，不含这项修复，不重复交付。
- 已核对起点 `879a6da4e6e8723a452151ed2f7429970ecc67fc` 和 #768 实际构建。开发分支 [源码 dea1825](https://github.com/sleepy177/FocusClock/commit/dea1825c22be2907f2c1ff20f928d9dae89e4263)（`dea1825c22be2907f2c1ff20f928d9dae89e4263`），只改 ContentView、MoriParticles 和正常设备打包流程。本轮仅触发 [iPhoneOS Release #772，run 51758364438](https://github.com/sleepy177/FocusClock/actions/runs/51758364438)。没有启动模拟器、UI 测试、录制或截图，没有更改 main。
- 旧演示日志在找到回位 TextView 后直接查找关闭按钮，无点击或等键盘记录。现保持同一原生编辑器和选区，收起时停用命中和无障碍，原生焦点不再由每帧更新异步撤销；回车与箭头检查中文候选。预发送至请求接手期间暂时锁住正在交接的输入，退出按消息 ID 回滚草稿。关闭开始和发出前双重把关，联网再次核对同一服务地址授权。首次握持引导等真正可用，左右拖动预览和落点用同一几何，VoiceOver 增加左侧动作。
- 局部聚合沿原来 39,666 点连续运动，60 个代表分散全壳，眼点先减深色，其他点按固定相位降低叠绘。无新增渲染器或贴图。按 HEAD 校准 21 个源文件，实际通过本地静态预检、YAML、内嵌脚本检查，三份提交文件已比对预检时的 blob。更多证据及真机核对项在 [Interface-QA](Interface-QA.md) 最新段。
- #772 两个任务成功，[唯一 artifact 17836539733](https://github.com/sleepy177/FocusClock/actions/runs/51758364438/artifacts/17836539733)。已实下载核验，外 ZIP 135296382 字节 SHA256 `5137f9fd6152fa23da9c7728935099a919d0391cae42feb0486494d35a1304ac`，仅含 FocusClock.ipa，135565108 字节 SHA256 `c055b610380c62cf96b0650d13ad73543f99ee524dd53d60afd5d2d5262ef31b`，双方 CRC、日志和产物摘要一致。App、Widget 为无签名 ARM64，Metal、双 Core ML 和主包/扩展标准隐私清单实存。真机输入、实际联网、粒子视觉效果与免费签名 App Group 等仍未验收。

## 12 月 25 日 16:39 · 本次指定演示收尾

- 第一次录像已呈现专注、任务和设置，但设置→洞察后停顿，12 分钟工作步超时。已记录这次 Intel 模拟器现象，不能由此推断用户真机崩溃。第二段只补缺失部分：[run 51754413146](https://github.com/sleepy177/FocusClock/actions/runs/51754413146)，标准 Apple Silicon，应用源码仍与 #768 相同，未改动用户的真实 UI。实际进入洞察，打开和返回日期详情，点击珠白 Mori、拖动悬浮输入栏停靠、点回底部、关闭后粒子回收。通过录制工作步并已解析实际 MP4。没有成功演示从回位的输入栏唤起键盘、发送、思考与回复；即使驱动测试通过，也不算这些动作通过。下一次应源审查 parked→restored 后 UITextView 实际 hit/accessibility 路径。冷启动洞察时顶部的球延后出现，初次 Metal 资源准备是待验证线索，并非已确诊。
- 用户已在原对话收到最终合辑（勿重复发）。最终合辑为两段真实 iPhone Simulator 录屏，2:08.30，H.264 720×1566，3,191,912 字节，SHA256 c9c072dbdc68e63b63507b188fc13f27d2255a031ea0838e27381deb64b55c7e，仅剪等待。此演示授权用完，清理一次性工作流和 UI 驱动；不得再自动运行模拟器/做演示。日常开发、按需自主构建 IPA 的授权不变；正常设备 Release 和 App 上架准备继续。#768 已交付，后续不重发。

## 12 月 25 日 16:21 · 实际产物和演示已交付部分

- #768 `cb2672424f6a1809921292f2c3897492c5d31c8b` [run 51749833785](https://github.com/sleepy177/FocusClock/actions/runs/51749833785) 两 job 成功；[唯一 IPA 产物 17835336045](https://github.com/sleepy177/FocusClock/actions/runs/51749833785/artifacts/17835336045)。实际验证外 ZIP SHA256 94a1795e68d1b1efb27ab4a649ecd3126a98831fa0175445a397f9a32cf03f84、双 ZIP CRC；内 IPA 135553344 字节，SHA256 252e68c4df85f6582d22e6c8a09a954255f41c6d2daa3760b7780958ff3d013a；App、Widget 均 ARM64 无 LC_CODE_SIGNATURE，Metal 和双 CoreML 在包内，主包和扩展中各自规定名称的 PrivacyInfo.xcprivacy 均已解析并验证用途码。#768 已交付，不重复发；不是商店签名/真机验收。
- 本次用户明确要求的单次演示第一段已交付，88.4 秒真 iPhone Simulator 录屏，覆盖计时→暂停→结束确认→新增 Reading 任务→任务行滑出三按钮再收回→设置。[实际录制 run](https://github.com/sleepy177/FocusClock/actions/runs/51750579219) 真实视频可用，但录制步骤12分钟超时：点洞察后 Dock 选中、内容仍停在设置。未证明真机故障，不能宣称已看见 Mori。已交付的片段删掉长等待，不使用重画或截图替代。为同一个已请求的完整演示，仅续录未覆盖的洞察与 Mori，用真实页面、干净离线环境，不改 App 行为、不发第二个 IPA。今后仍严禁自主制作演示。

## 12 月 25 日 15:50 · 仅此一次完整实录，IPA 原计划不变

- 用户区分两件事：**IPA 按原计划自主构建，适时交付；不要自行构建演示。** 以后需要 demo 由用户明确提出。今天用户主动要求整个 App 的演示，15:49:44 明确同意仅这一次真实 iPhone 模拟器录屏。此例外不恢复日常模拟器测试、截图或录屏，不要求今后主动制作演示。
- 本次以 #768 的实际 App 源码、原生 iOS Simulator、真实操作和本机离线 Mori 录制，不使用用户健康数据或线上会话。仅本次授权的专用推送及首次运行可触发；不运行全套 UI 测试，也不发布商店。后续检查实际视频、覆盖和失误再汇报；尚未看到成片。
- 后续回归线索，不当作已证实真机缺陷：浮栏引导若首次 550ms 时键盘/忙碌等阻挡，可能没有第二次可发现机会；应在首次真正可停靠时提示，区分轻点收起与长按拖动，保留草稿、VoiceOver、减弱动态。Mori 的 60 珠点需同时检视进入、稳态与回收，尤其在 coalescence ≤ 0.72 时非代表粒子的可见强度；如需调整，保持同一组粒子，不叠加替身。

## 12 月 25 日 15:46 · 小组件到零与扩展隐私清单

- 审查专注快照、Widget intent、队列恢复和 Live Activity 后，确认了一个具体时间边界：桌面倒计时与锁屏/灵动岛文本先取一次当前时间判断尚未结束，又取一次构造 Swift 闭区间；若恰在两次之间到期，可能生成反向区间。不是用户真机已观察到的崩溃。开发分支 `cb2672424f6a1809921292f2c3897492c5d31c8b` 让两处使用同一个时间样本，未到期用系统计时、到期及以后显示 00:00；不改变记录、计时模式或外观。增加缺失截止时间、到期之前、等于、之后的回归源码；未运行模拟器或 XCTest。
- 实际查验已交付 #767 包：主 App 隐私清单名正确；扩展内却为 `FocusWidgetPrivacyInfo.xcprivacy`。本次移动同一文件至独立资源目录，期望扩展内名称为 `PrivacyInfo.xcprivacy`。构建会在真正的 .app 和 .appex 中分别解析并检查标准文件名以及 UserDefaults 原因码（App CA92.1、1C8F.1；Widget 1C8F.1），不以源码文件存在代替打包验证。
- 已对本次 Git 树的 21 个源文件逐个校验 blob 标识并通过完整非模拟器静态门槛；XcodeGen 工程配置、Actions YAML 与内嵌 Python 语法通过。实际 [设备 Release 构建 #768](https://github.com/sleepy177/FocusClock/actions/runs/51749833785) 已启动，模型准备成功；完成前不宣称新 IPA 可用。#767 仍是最近一次交付；不重复发包，用户无需为此单独测试。未使用模拟器。免费签名无 App Group 的限制不变。
- 12/25 提审准备资料：Apple [当前上传工具链要求](https://developer.apple.com/support/upcoming-requirements/requirement-20260428a/)（Xcode 26+、iOS 26 SDK+），[即将到来的 SDK 要求](https://developer.apple.com/app-store/submitting/)（2027 年 4 月起 SDK 27、最低部署目标 15+，不是本次 1 月的门槛），[隐私清单](https://developer.apple.com/documentation/BundleResources/privacy-manifest-files)、[审核指南 5.1.2/5.1.3](https://developer.apple.com/app-store/review/guidelines/)（第三方 AI 共享个人数据须明示并先取得同意，健康数据用途受限）。正式提审时重新对照实际 App、权限/数据流、SDK 和最新官方版本。未签名测试 IPA 不能当作可直接上传的正式包，未提交审核。

## 12 月 25 日 15:05 · #767 实际交付、Astra 子代理协同

- 用户要求直接指挥高能力子代理，全部项目上下文共享，Dot负责同步。单独可见工作窗口已创建但 Work 额度当前为0，首轮实际受限，预计北京时间16:29重置，已安排重置后同窗启动当前catalog最强 GPT-6.3-Astra Ultra（用户最新授权），不新建第二个可见任务。当前主Dot内的 GPT-6.2-Astra Ultra 子代理已实际读本仓库AGENTS.md、PROJECT-CONTEXT.md、Interface-QA.md及CI并成功完成只读验证，现由主Dot转交用户最新指令。任何工作先核对HEAD与窗口活动，避免并行改同一文件。无需把无关个人资料或内部指令放入仓库。
- #767 source `c96341d9dc4e9a831e8dbb386074951760d5abe2` run51742594803 两job实际success；唯一 artifact17831782877 外ZIP SHA256 ee96ae81e10a87a94e297d0c4579a0313e313c07315f2299253e9917fbfb4d1d，6.2-Astra Ultra 实际下载并验证外/内CRC与双SHA；内IPA **135553050 bytes SHA256 521f7db20e93d719d5b3a8d6d23a2f6dc993c55e966c770eed537a9716e702e2**，主App和Widget均ARM64，无LC_CODE_SIGNATURE、签名目录/embedded provisioning profile；Metal、双CoreML模型均存在。实际保存 Library `libfile_61e19edded988191946556c7210bd1f5`，FocusClock-767-c96341d.ipa。已通过Dot私聊交付消息 Sentinel_871b46519c5881918fd7792045c18519 和 [GitHub IPA直链](https://github.com/sleepy177/FocusClock/actions/runs/51742594803/artifacts/17831782877)。无需再发旧包。
- #767 包含当前珠白Mori、60大珠点冷光思考、同粒子回收、输入栏长按边缘吸附/点击回位以及获认可专注胶囊同原生材质复用。静态/编译/包完整性不等于真机验收，不做模拟器。用户随后新指令由实际协作者处理，写回最新接续记录、保留已有成果；1月1日08目标不变。

## 12 月 25 日 14:50 · 用户实机思考态、原生浮动输入栏和新合并构建

- 本轮用户先给出 “Thinking Orbs”，真实截图显示旧思考态呈密集黑色噪点团，明确要求不再使用如此过细的粒子，并希望如 Siri 一样带点轻光。截图的具体旧包号不明，不声称新包复现。已核实 [Libraries.dev Thinking orbs](https://libraries.dev/orbs)、[Jakub Antalik MIT 原仓库](https://github.com/Jakubantalik/thinking-orbs)，借鉴实际语义动效、有节奏运动、主题、减弱动态，不复制网页、品牌素材或添加第二个角色。用户还要求考虑看到的真实感受、优先平静、明确、可预测而非炫技。详细同步 [Interface-QA.md](Interface-QA.md)。
- `7b806da1` 同一稳定39k实体点在局部运动真实汇聚为60个可分辨的大珠点（3轨，每轨20），每点实际归组，在完全汇聚后才避免重复叠绘；恢复时各点原路回到实体。取消旧1px微噪点，珠芯静态参照约2.46–5.25pt，轻微冷色 halo 在真实 Metal point fragment 形成，不添加贴图/遮罩或假进度；暗/浅主题粒子对比及减弱动态代表帧。`1bc6ef3` Native uniform 同步 reducedMotion（47个Float）、group60。#765 `91b878e4` run51742088744 实际失败在静态数值边界 0.035*150 浮点5.250000000000001 大于5.25（stdin 147），并非Metal编译/真实动效错误，最终门槛加1e-6仅浮点容差不放宽实际尺寸上限。
- 用户明确悬浮输入框应长按拖向屏幕边缘后吸附，点一下回原处，光提示操作，不仅是滚动收起。 `351218b` 原生编辑区域保持真实UITextView/IME/草稿，独立44pt长按把手避免抢系统文本选择，拖动随手指移动、左右边界安全钳制、明确触感停靠、可点击边缘控件、原生玻璃同一matched geometry回底部不强弹键盘；保留健康/忙碌状态自动回位、阅读滚动及背景渐进模糊，非命中单色短暂提示光，减弱动态尊重。真机手感/键盘/旋转仍需实际验收。
- #759 source1d783ca098d4f2b474a13b776413259b43578bf9 run51740260216 实际成功，artifact17831501103 outer SHA5e737812455b7c4b7c889c6c8b2c389e1521250d928f79e0d303a9e1860a8634，未实下载。#762 source5d2efc8c6fa22277c75026ba155b84706ee81935 run51740876194 实际两个job均成功，唯一IPA artifact17831154033 outer SHA78e3c2fd0a3dd8cfc6100c0c9dff611bc4518209d7eec4b379bb05799ce4783b，实下载双ZIP校验，135519929 bytes SHA256 77e86c3f71c9928b6d94f1f38c5997e5b96eb0d4bd4134df27c25ddaa78e814d，ARM64/widget/Metal/双模型存在，无签名。#762含珠白Mori与用户已认可的专注原生胶囊复用，但不含当前60珠点/停靠，故不重复发中间包。
- 最终 `c96341d9dc4e9a831e8dbb386074951760d5abe2` #767 run51742594803 in_progress，含目前所有最新反馈。真实下载最终源20文件执行完整source-only Python gate：120边缘屏幕几何、96胶囊停靠几何、30回收包络、60聚合和眼1401/眼色彩参照、47 uniform、YAML均PASS；非渲染或手感验收。不启动任何模拟器。下一轮查#767实际编译/Metal、唯一IPA，失败先修真实log；成功后校验并适时只发新版合并包，用户之前故障版本不重发。Work 5h0%、week24%，原窗口仍不支持发消息，main未改。

## 12 月 25 日 14:37 · 用户认可的专注胶囊融合复用于任务和记录

- 用户明确反馈：“任务新建任务那个点击展开动画就很不错，还有专注开始之后两个胶囊拉靠近时的融球拉丝效果就是我想在任务那里实现的”。这是比外部参考更精确的本 App 正确动效。已即时同步 Interface-QA.md 32e008e；保留原 `focusNavigationSource("task-create")` / `focusNavigationDestination("task-create")`（本轮 FocusTask.swift 完全未改）。
- `6b417220` 抽出既有专注控制胶囊14pt停靠与玻璃融合间距公用常量；任务/历史卡片停靠仍是固定宽度、等高、按空间保留44pt以上动作的间距。窄分屏才缩小间隔。`6b7cd40` 将任务/记录真实卡片、动作统一接入**现有专注页同一 adaptiveCapsuleSurface、adaptiveGlassID、SpringCapsuleStyle/GlassEffectContainer**，为卡片和每个真实动作保持稳定玻璃 identity，删除进入确认也不换 ID；实际宽度/位移和原生玻璃接近/分离随拖动，隐藏的动作始终非命中/非AX。保留原生 pan、整卡平移、删除二次确认，拖动不删，历史仅删除。未加任何假连桥/贴图或前景遮罩。实际手感还需用户真机。
- 最终 `5d2efc8c6fa22277c75026ba155b84706ee81935` #762 run51740876194 排队，包含新珠白Mori和此真实胶囊复用。实际下载最终源20个文件，完整本地非模拟器Python gate **96组停靠几何 + 30组Mori包络、眼点1401/眼、颜色参照、46 uniforms及YAML均PASS**；非GPU和手感验收。#759 run51740260216 目前实际设备目标Build阶段；无并行源修改冲突，不重跑旧版本也不再启用模拟器。下一轮先核对#759及#762真实CI及IPA，#753已交付不重发，优先最新合并版本；用户批准新建动画不能改动。

## 12 月 25 日 14:33 · 新 Mori 材质已进入实际编译

- 最新用户否定旧 Mori，已同步真实项目要求与当前实现：`7a3e519` Metal 同一粒子群软珠白光泽、深色眼睛、分散时收敛成中性灰蓝色；利用每点真实视空间光照坐标防前后粒子叠加产生花斑，不添加实体遮罩或任何头像贴图。`84dc4ad` 两只真实密集椭圆眼位，每眼1401个有效点；主体36,864不变，保留所有点击、分解重组、全屏圆形释放与回收、思考动作。`21d5b43` 保留以后授权用的粒子覆盖与眼形回归源码，**不运行模拟器**。
- `1d783ca098d4f2b474a13b776413259b43578bf9` #759 run51740260216 已排队，执行真实 device Release、Metal及source preflight。静态参照计算灰蓝色分散粒子对默认浅深背景4.17:1/3.90:1，深色眼睛对低亮度珠白面7.41:1；非画面证明。#755构建成功未实际下载IPA，#753已交付，先核对#759结果，不频繁打包给用户。
- 项目根目录 AGENTS.md 35da8e4 与 Interface-QA.md 73a6d8d 已记录共享规则和最新外观方向。用户最新指示优先于旧纯黑美术原则，仍然坚持粒子实体而不是渐隐贴图。下一轮优先真实编译结果、IPA完整性，按最新用户反馈评估外观并继续整体验收。实际未真机确认。

## 12 月 25 日 14:31 · Mori 视觉方向最新修订

- 用户最新反馈：“太丑了那个mori 实在不行你做成你自己这样吧dot”。这是对当前角色美工的明确否定，不把#755编译当视觉验收。在尝试改进旧纯黑方案后，按用户给出的可逆替代方向设计独立的淡珠白/柔光圆球、两个深色椭圆眼睛、安静克制，参考 Dot 的当前白色、有光泽圆形与深色卵圆双眼；不复制 Dot 头像文件或品牌，不增加嘴、耳、饰品或贴图。
- 该最新美术方向覆盖历史“必须纯黑/白眼”的颜色约束，仍保留用户最核心的同一稳定粒子群组成实体、真实分解及回收、全屏扩散、现有行为/思考/键盘/健康功能。用原生 Metal 单粒子颜色与视空间照明渲染材质，不使用覆盖在粒子上面的渐变圆盘。对浅色与深色背景有明确边缘层次；思考/全屏运动阶段颜色克制保持可见。新方案是真实源码迭代，应编译检查，不做模拟器、不声称用户实机已认可。

## 12 月 25 日 14:30 · 跨窗口共享规则与实际进展

- 用户明确要求每次的新参考、反馈、需求和项目进展保持同步，避免 Dot 和其他开发窗口信息差。已新增仓库根目录 [AGENTS.md](../AGENTS.md)，要求每个开发窗口开工时先核对 HEAD、读取本档案最新记录和 [Interface-QA.md](Interface-QA.md)，结束时写回实际源、构建、尚未完成和新增用户反馈。链接必须保留原始地址，标记是否实际可访问和具体项目适用位置；不把参考当成全部实现。当前原普通窗口无法直接收消息时，通过同一开发分支文档共享，不新建重复工程，不伪称即时消息已送达。
- #755 `2993b2c0146b09a3e8ba71ac24e71da2876f2279` run 51734364037 实际两个job均成功，设备目标 Release、Metal、静态geometry/源码检查和打包均通过。唯一 IPA artifact 17828763117，外 ZIP SHA256 `0f4844553b4896008d62c3a5f022f4d2d850a14a24cfb41e3cfc8222cf66a475`，本轮仅核对真实Actions和artifact metadata，尚未实下载核对内部IPA；#753最近已交付，#755不重复发送测试包。该改动是同一稳定粒子群局部扩散/收拢圆形物理包络，未实机确认手感。
- 用户14:27分享视差滚动 [枯白啃设计](https://v.douyin.com/F_UFHVGFBhA/)（抖音原视频暂不可读），Apple 官方原生滚动视差参考和具体项目适用原则已同步至 Interface-QA.md newest section（commit abb56ff）。下一轮核对#755 IPA实下载后审查洞察页适合的装饰背景、Dock残影和已有滚动层次，不把图表、文字、点击热区、Mori/日期源锚点改为不准确的视觉位置。继续1月1日目标；用户禁止模拟器。

## 12 月 25 日 13:47 · #753 通知式拖动交付、粒子回收形态修整

- 用户在原窗口最新明确“你不知道ios27消息通知删除长什么样吗，他什么样这些就长什么样，一模一样”。不是只使用默认 List swipeActions。源代码 `b980b7dc9efa4b36d1de7056c2a945ff7ca50da9` 是原窗口实际提交：原生 UIPanGestureRecognizer 桥、GlassEffectContainer、圆角可逆物理轨迹、整张通知保持宽度平移，逐个显露等高图标，深拉将其他动作空间转入删除宽控件；保留完成/编辑/高红删除，历史单删、拖动本身从不删除，点击明确确认才提交；低版本系统 swipeActions fallback。苹果通知专用私有实现不使用，实际手感未经真机验收，不声称1:1。原窗口未发完回复且不支持 send，Work 5h0%、week24%、credits0；main仍41c4adc73f7888e806444b3792d71ef84c9ee17b。
- #752 构建实际失败在静态遗留规则 three-line chat draft（旧 SwiftUI .lineLimit(1...3)），非编译错误；原窗口 b980 修改为核对 UIKit 1–3行自然高度/内部滚动的实际契约，不取消断言。#753 run 51727480355 两job及 device Release、Metal、静态源契约全成功；唯一 artifact 17825554724 outer SHA 39920c2671c0fe7fa55ab881c177f3ce4fbe4f8722bf6268577f9832f65c6488，Dot实下载双 ZIP 校验，内 IPA **135513468 bytes SHA256 16b36c4f8c9d0f3aed802c120ffbcc337440bad9483a4ee5b85377c2573cf912**。主App arm64、Widget、Metal、英文和中文 Core ML 均存在，无签名或嵌入profile。保存 Library libfile_3462e61a6e9c81919a31edf1fbbdb7e3，已在 Dot 私聊送达消息 Sentinel_97074cb75e448191a2b2d033d5d28ecd。不要重复发送；无模拟器、真机运行未验收。
- 依据旧实机录屏 10.25–11.25/13.25–14s 矩形纵长回收/扩散团（不是说已知 #753 真机复现），`a8b8618` 调整同一稳定粒子群的实际 Metal 位置：在部分扩散段用物理空间 square-to-disc 连续映射，保持圆形包络，再平滑过渡至原有完整 viewport field；bloom ≥0.92 完全保留原始场，bloom=0 完全保留原来的黑球/白眼位置，不额外遮罩、贴图、重生粒子或修改端点。仅在 travelling bloom 部分运行新计算，idle无新增变换；源设计预期消除收回时矩形帘感，未证明实际手感。
- `2993b2c0146b09a3e8ba71ac24e71da2876f2279` #755 run 51734364037 排队，仅 device Release 和源预检；实际从该源前一commit下载19个检查文件、执行完整新Python gate，30 aspect/bloom 数学参照组合、46 uniforms及YAML均通过。静态数值是参照几何，不是 Metal 画面或模拟器；不启动任何模拟器。下一步核对#755实际结果和唯一artifact；继续审查高频Dock残影/渐进模糊；不重复交付#753，1/1 08目标不变。

## 12 月 25 日 12:45 · 原生 Mori 输入框与真机编译交接

- 用户在原 FocusClock 窗口最新明确要求：**停止一切模拟器测试、UI 测试、模拟器截图与录屏**，只做源码/静态审查、iPhone OS Release 编译、IPA 完整性校验，交付时只给 IPA 及 GitHub IPA 链接。旧 QA 记录仅作历史证据，禁止重新启动。用户拒绝 #745 自绘通知效果，#749 改回 SwiftUI List + swipeActions + 系统确认框；不将系统公开 API 说成完全等同通知中心专用动画。
- 原窗口已完成，当前不在工作、不支持 send；5h Work 11%、week 25%，Dot 继续同一开发分支，不冒称 Astra。main 仍是 `41c4adc73f7888e806444b3792d71ef84c9ee17b`。#749 `ee9ea8f` run `51724692798` 实际 prepare_models+build success；本轮检查实际仅一份 artifact 17824522656 (outer SHA a8a113a43edfb452d32dd435a9e337cb636f30a690dc3ed780df9545b261ddd8)，原窗口已实核验及交付，不重复送包。
- 此前 #741 在线实际 composer 出现但 native AX frame 仅20高，activation {-1,-1}；并非已发生网络失败。针对实证根因，`4bf4ae2` 改为原生 UIKit UITextView，直接承载真正的原生 AX identity 与整块 44pt 或更高可编辑区域，1–3行自然高度、超出内部滚动、原生选择/键盘与 send return、IME marked text 期间不覆盖输入、draft Binding、关闭/健康/发送主动释放 first responder；保留原玻璃、单色输入描边、权限同意、现有粒子与手势。placeholder 为唯一非交互/非 AX 的文案，不是可编辑贴层。参照 [Apple UIViewRepresentable](https://developer.apple.com/documentation/SwiftUI/UIViewRepresentable/) 与 [UITextViewDelegate](https://developer.apple.com/documentation/uikit/uitextviewdelegate/textview(_:shouldchangetextin:replacementtext:))。尚未真机验证，不把编译说成输入和联网成功。
- `5950145` 仅保留以后用户授权时的原生 TextView 类型定位和真实44pt断言；不安排或运行模拟器。最终 `dd33a6af4dcc43bfcc87e2e3f7701dce8910a3ec` 新增原生编辑器静态契约，#752 run `51726649839` 正在进行，只运行 device Release 编译及静态校验，单一 IPA。下轮查真实编译日志、IPA 和签名/ZIP验证；如失败先修编译，不重新启用模拟器。继续检查快速 Dock 中间残影、Mori 全屏粒子回收纵长形状、用户真机反馈与可靠性；不擅改 main。

## 12 月 25 日 · 原生左滑与交付规则（覆盖下方历史计划）

- 用户明确停止模拟器测试。不要再启动模拟器、截图、录屏或派发旧版测试流程。#743、#744、#745 的旧测试均已取消。只在开发分支做源码检查、iPhone OS Release 编译、IPA 完整性校验。保留用户自行签名的方式。
- 用户不接受 #745 自绘的通知左滑效果。任务列表、洞察日记录、单日详情已改用 SwiftUI List、独立 Section 和 swipeActions。使用系统滑动和回弹，不再手动画拖动路径和按钮。系统通知中心的专用效果与应用可用的列表效果可能不同。
- 任务保留完成、编辑、红色删除图标。已完成任务保留编辑和删除。历史只显示删除。禁用整行滑到底执行，删除须在系统确认框中再次确认。请保留转场、竖向滚动和边缘返回。未做真机交互验收。
- #749 真机 Release 构建成功，run 51724692798，artifact 17824522656。唯一交付包内只有 FocusClock.ipa（135,438,560 字节）。临时 Core ML 转存包下载后按本次上传 ID 删除。SHA-256 37a498bc4bc867a813a83b4d8ebdbc745de67effc6b31877cac3ad8dac9138f6。
- 后续按用户要求只交付一个未签名 IPA 文件和 GitHub 下载直链，不附测试资料或校验包。不要重跑旧提交的工作流。

## 12 月 25 日 知序通知左滑参考及 #743 IPA

- 本轮用户录屏约 28.1–32.2 秒是 iOS 通知中心演示。前段知序里的缩窄长条、按钮同时缩放是待修问题。新约束以用户实拍为准。整张卡片保持排版宽度左移，右端时长和玻璃一起移动。右侧先出现清除，再逐个露出其他等高动作。继续深拉时仅清除横向拓宽，反向沿原路径恢复。保留任务的完成、编辑、高亮红删除，已完成任务保留编辑、删除，历史单条只删除。没有 Options。为防误删，松手只开合，第一次点删除进入宽确认，再点才删除。拖动、关闭或切后台取消确认。原先要求所有图标同时从小放大、正文首字锚定的旧检查与录像冲突，已换成实际运动与可访问范围检查。
- #742 `a768076` 的 Release 几何预检在窄屏深拉时发现被遮住的编辑键左边界越界。#743 `cf30bbe7bf1a896021bf05749f58bd2ae4c18826` 为最后一个完整尺寸的按钮预留位置，未放宽断言。run `51718453096` Xcode 26.6 预检 30324 组和 Release 成功。实下载 artifact `17822033091` + provenance `17822652283`，外包仅 FocusClock.ipa。实测 135415249 bytes，IPA SHA256 `165436af5591bc9d9454f03575191f32cea72cd900585c8a0621baff2a7923b3`。双 ZIP、来源、ARM64 主程序和小组件、Metal、双模型和未签名状态已核验。勿向用户交付源码、诊断包和视频。
- #744 `3396733244dea430cb089e7685e6b456e85c8d60` run `51718655130` 是相同 app 源码的 stable-qa，仅 UITests 多了 19 行，检验从宽确认区域右划收回后必须重新确认，无额外 IPA。#743 ARM 与 #744 Intel 均已启动，静态任务样本增加 tasks-deep，双主题共 16 张。应区分示例静帧、实际滑动测试及真机手感。
- 另核对 #741 job `159857968816` 的完整日志，137 单测及单独 task swipe 通过，静帧上传 CreateArtifact 超时，local 第 308 行和 online 第 48 行均是 mori.composer 命中问题，不能推断是请求失败。此轮通知工作没有变更 Mori、权限、主分支。

## 10:47 深浅真实UI 12/12、任务持久化通过与 Mori 原生命中 — 2026-12-25 北京时间

- #738 source `e6f4eddeef1b6a6fbd99842e0e8217f04c1af7cb` run `51704196580` Release真实成功。IPA artifact `17816533459` outer SHA `bbe29d5cfb967ed28b2b517203e890a8eaacacef1d8efa972acb24ede66794ef` 实下载双ZIP完整 **135428600 bytes SHA256 97030a961bed0a7b663cecb0c66f67d4645619a78265fc90f288d7e046f422b0**。Unit `17815929490` SHA `393b3c18230cea036990d85503326e918cb23750ba7020d6ea79e7770157dbc1` 实下载解析Zstandard原日志**137 tests 0 failures**，融合切线继续pass。Light `17816943170` SHA `80b4f59a0e43b5b6ab0273ec825b8bca7cafe9bf544451b207c60b4b62880acd` 实际6/6、dark `17817133333` SHA `7881c3e21a5f76edc34345154e9d8b5e1ea0d36d9a962bf1d347eb5c6df9f38d` **6/6**，均含真实键盘、draft及close返回。Direct `17816672536` SHA `44604893e310d214851a1f698f1ee590b80f7fcebd067774c1ec1b77d245b8a7` 实际14/14，三份ZIP SHA校验，全部68张原生PNG实看。浅深完全展开图改善：独立中性色卡面与连颈材质同样有轻微分层、动作及红色等高圆角保持；独立真实拖动/二次确认通过，不能替代用户真机手感。
- #738 Swipe `17818012391` SHA `0ad67139adb61d950e9317f52e8603d6aa09519756bd1085789a053021c40448` **testTaskSwipeRevealsActionsAndRequiresConfirmation pass 114.045s**，Rhythm `17818267504` SHA `5c75065a9b45b5bd69d0c53b71fff20261cc32819dd6292456b7c5e6da7faefb` **testOptionalRhythmSuggestion pass 38.839s**。#735 Rhythm `17815924585` SHA `71283d077ce331b8eca75677b810f93cc897c06ca9e7f4c18c4f0387009ad987` 实际pass 37.793s、Online `17815289546` SHA `aefb7b3e1a80a65a7e63a515421ccf7fd16536d87e1244e7ffca5f86b9aedf3c` 实际failed :437 composer hittability，原XCResult实际PNG显示健康卡/Mori/在线披露、尚未输入或请求。
- #738 Local `17818122186` SHA `75694ebb6cdbe4c95cfe4e55950bf8fd608ecc2cc20376fc98a74f81c8545fe0` 实下载，原记录**实际成功输入 Motion QA/Reading、两个真实AX值、保存后实际row匹配两个值、洞察日详情打开和返回锚点/边缘滑动、早期Mori关闭并再次打开、composer hittable 均已跨过旧断言**。实际新错误 :309 `mori.health.show` not hittable，未到本地实际对话。原帧含真实title/category键盘与日期。#738 Online `17817964406` SHA `59b2b65a5792dd2cb4df7e1bf59920f67a776ec9a6ce41b1f0d6cd465889445e` 真实<unknown>:0 **Activation point invalid and no suggested hit points based on element frame**，AX树实际health button glyph-only 15.7×15.7（画面44），composer重复嵌套同ID，有时实际AX frame {{inf, inf},{0,0}}；没发请求，不说DeepSeek失败。所有上述artifact实下载校验、原XCTest与失败图实读；#738正式job159832681765失败原因仅这两独立UI，非编译/单测。
- `6dbd775` 针对实际原生命中：MoriLiveChromeReveal使真正GPU handoff后健康入口/输入栏回原生未偏移的布局（动画期按原progress整件揭示，完全透明度和零位移端点接续，travel禁命中/AX；不删粒子、不改关闭反向波浪），health沿已实证close控制的44×44 shape，AX identity在对齐padding之前，composer原生多行TextField保留且实际minHeight44/contentShape，Liquid Glass单独真实背景而非交互glass包裹可编辑文本，装饰明确不命中/AX；头尾frost及侧边手势装饰不进AX树。尚待真实验证。 `ad957168` 本地与在线均精确真实Button/TextField，健康按钮命中及44pt尺寸严格断言；在线显式正常online模式并等真实初始页，保留真实键盘、许可、网络回复原各断言；提前在未发送前留失败帧（旧invalid AX抛异常导致无图），不收集对话内容。双预检新要求native handoff+新44pt断言，最终20文件实跑两gate均pass、YAML有效。
- 最新 source `079f04dc0e497cfd6617a38be7d1819d59f9da03` #741 run `51711914282` queued。下轮优先查真实build/137 units、双主题12UI及单独local/online（若实际送达需真实assistant reply，不伪造）。继续修实际视觉/交互，而非重复测试包；1/1总目标不变、不录像。Work 5h100%、week39%、eligible仅Dot；main仍41c4adc...。
 
## 09:47 真实任务确认通过、圆润拉丝与首屏回归 — 2026-12-25 北京时间

- #735 source `ff24822864f3dec0e34614bf99b888e3ac4098ff` run `51696432071` Release实成功。IPA artifact `17813845722` outer SHA `3fdb1da10fd6467faabcf5fefea6b1279f52f91e5c00d9a16d08b5ec8b88299c` 实下载核验两ZIP，**135426903 bytes SHA256 6d439465c2e992df957dddca2b048a1b3da1daa95e649ccf94bdb99b308ee350**。Unit artifact `17814162955` SHA `699fa70fb200be8f6fad3a003ec18fbcb48edc6e853cd6eed6cd2565bc28477e` 实验ZIP并解析Zstandard XCTest原记录 **137 tests, 0 failures**，真实多尺寸融合切线新测试pass (0.010s)。 
- 独立真实 Swipe artifact `17816815279` SHA `5ab9e50522e9d6b842a27b86d10b04aca2b8154312494381b68d5e48bfc1576b` 实下载校验，**testTaskSwipeRevealsActionsAndRequiresConfirmation实际pass 104.538s**，实际重启240s允许窗口不再导致旧90s超时。独立 Rhythm job step 已success、artifact上传中；Online尚待执行，不能冒称对话通过。 
- 实际静帧 artifact `17815180315` SHA `9fa728cc782e827c96beaa6568e4212ea7bdd9f6f91c32c18a9e16c4d7317f5a` 实下载，results.json中双主题7 route **14/14 captured**。light artifact `17814009101` SHA `94a0cd5df20449877cefaf44d4f28fd528625c93c5d8637e4c960df4c2276d6c` 5/6 pass、首Mori dock.4失败（实际runner初次启动81.69s才开始AX查询、第一次查询耗时11.24s，12s预算只能一次，不能断定真实Dock坏）。dark `17815741736` SHA `5313c06b061acc4636d7e336c86cf8dfe1e60c47555530d3daf7cf3e6572672a` **6/6 pass**含真正keyboard draft后关闭、返回原球和退出键盘。三份artifact实际ZIP验证、打开全部62张原生图；独立dark-tasks-mid.png原图颈口曲线现在圆滑且收颈真实连续，圆角比#729折线自然，满展开实际图中性卡几乎与背景相融仍需略增加分离。静态fixture不是实际手感，真实Swipe单独通过；不假称真机。
- Local artifact `17815243288` SHA `7bbd8485ee242240c95d4121864f3e4d7d45cdf4b91e5bbe27529c598778f7fa` 实下载校验。实际XCTest仍failure :222 typed value predicate，但从原XCResult Data提取真实帧：**输入框显示清楚 Motion QA，软件键盘可见，蓝色焦点正确**，说明不是实际键盘输入失败；日志查询耗时3–5s，5s value predicate只执行一次，不能直接忽略或跳过旧assert。源 `f0999eb` 对已证实Native Button/TextField采用精确类型AX搜索，首Mori先等真实timer再等真实Dock，AX value等待25s保留原严格值断言，另加真实保存后row标识及title/category两个实际值都匹配的断言，继续检查后续导航，不使用模拟数据/跳过测试。 
- `576ef6c` 针对真实全展开图：仅在原生独立中性玻璃lobes下加入与融合 contour 一致的0.055/0.035轻微填色和0.75pt quiet edge，非命中/非AX，不遮文字、不改动形状、同一真实glass，移除旧动作专有重复描边，保留fallback与红色删除。尚待同源真实验收。双预检增强要求值+真实保存，使用最终源20文件实际两gate均通过46 uniform/YAML通过。最新 source `e6f4eddeef1b6a6fbd99842e0e8217f04c1af7cb` #738 run `51704196580` queued。下一轮先查#735完整独立在线、Rhythm原记录与#738实际 build/units/UI/全展开原图。保持1/1目标，不重复发#729、不录像、不合并main（实际仍41c4adc...），Work5h100%、week39%、仅Dot支持send。
 
## 08:46 真正独立回归故障定位与自然拉丝修整 — 2026-12-25 北京时间

- #729完整job `159755448038` 已结束，原始日志实查：local test failure `MoriVisualUITests.swift:221` 实际点新建任务、编辑器出现、键盘输入 Motion QA 后 title.value未包含文字；不是旧的 task.new not-hittable。Online test `:431` 真实先打开洞察/Mori，但 composer存在却不hittable，未真正发送网络请求，不能推断DeepSeek故障。独立 Swipe test 在模拟器重启 `bootstatus` 90s wrapper exit124，确切原始日志 Waiting on Data Migration/System App，不是删除确认业务断言。Dark visual首个dock.4命中失败仍待单独定位。
- 实下载三份 QA artifacts 并核验ZIP SHA，Zstandard XCResult原日志：Rhythm `17810035114` SHA `e7bd01da8ea37f96723b9b3b4caa296727c0934ffd7db731362e1b2121320549` **testOptionalRhythmSuggestion实际1/1 pass**；Local `17808148657` SHA `8569196f974d031700a37a81ab3b06534f809f98007e34547a4ee4fbcb83b615` 同一真实第221行 fail；Online `17809624638` SHA `14493938375757482a569ded8b84c072f948f3388ceb066c006798fd7be53679` 同一431行 fail。#729已交付，不重复。
- 源码 `8c743c1` 任务两编辑框装饰圆角描边明确不接受击中/AX，避免覆盖实际原生TextField；`c3f7644` Mori真实波浪结束同时以 same predicate 控制可访问与可击中，不再暴露尚未可交互的字段。独立 `dddc8be` local 先等待真实hittable控件、真实keyboard、实际typed value稳定5秒并在断言前保留静帧，原始文字/类别断言仍保留；online 确认实际composer存在且hittable才开始键盘和同意流程，实际且有界18s，失败截图。未宣称修复已验收。
- 实图#729 mid-lobe颈口硬折角后，`3c11437` 真实物理连颈由原来矩形范围固定肩改成基于**同一个原生连续圆角 Path**的横截面，有界二分12次求肩点及邻近真实曲线斜率；Bezier首尾导数切线匹配两侧肩部、中间水平连续并按实际拉动强度收颈，保留原圆角路径/union、实际宽高/拖动/可逆/二段删除/无人工mask，不引入贴图；`fa6605e` 新单测多高度/比例/1或3按钮的肩切线、闭合实路径与连接点，原几何与实时测试保持。注意实际运行性能及中间实际视觉是否更自然，尚待CI，不以算法证明真机手感。
- 最新source `ff24822864f3dec0e34614bf99b888e3ac4098ff` #735 run `51696432071` in_progress。独立重启的 Swipe/Rhythm/Online bootstatus由90秒延长至实际允许240秒，步骤超时相应扩展（保留重启与严格测试，不把runner超时当业务通过），加两份真实预检gate要求新切线测试。实际从最终提交重新下载全部20个源文件运行两份完整Python gate，46 uniforms均通过。下一轮先查实际 Release/137 unit + light/dark fixture真正PNG（中段全图观察颈口，必要时测性能）、实际local/swipe/online状态。避免在真实CI完成前盲复触发相同构建。早间已交付#729；1/1目标不变。
- Work5h100%、week39%、eligible仅Dot，main `41c4adc73f7888e806444b3792d71ef84c9ee17b` 实际未变。

## 07:45 当日阶段真实交付 — 2026-12-25 北京时间

- **已交付#729** source `53043042887aecafd3950b8616c240f5a8fa8b0f`, run `51680751643`。Release/Metal/预检真实通过。IPA artifact `17806698183` ZIP SHA256 `ed89d6c5da22f8b475388c1026adbf1d17f006f5f179d554221cc531cd6cb066`，双ZIP完整性实下载核验，IPA **135424030 bytes SHA256 ae4c750746996dc2c3968c9b73a706ab839c5e03181985321f958f12e8c931ad**，保存私有ChatGPT Library libfile_53bbf5f4f4d88191900a5bccab2bdb45，名称 FocusClock-729-5304304.ipa，保存大小和身份核验通过。实际发给用户消息 Sentinel_fc6bdc6cbb688191839c3e9e4e76c9f3（北京时间07:45），链接 https://chatgpt.com/library?file_id=libfile_53bbf5f4f4d88191900a5bccab2bdb45&account_id=personal 及 GitHub https://github.com/sleepy177/FocusClock/actions/runs/51680751643/artifacts/17806698183。不要重复交付，用户可不必频繁实测，1月1日仍是质量目标。
- 实际 Unit-QA artifact `17806988714` SHA `b71251913ff0ab251ce459eb6a019f89704c2e38b1dc99d967fb71dc8215e652` 下载验ZIP、Zstandard实际 XCTest原日志 **136 tests, 0 failures**，新键盘frost test通过。
- 真实 native audit light artifact `17807583848` SHA `684466879b5d5f87e0da6005060663552d152b159ab58066291b61edb68012ca`，实际6 tests 0 failure（Mori含真实keyboard/draft→close及返回orb、退出键盘；focus；tasks创建/滑出/回拉；settings/insights；notification静态fixture；calendar静态fixture）。dark artifact `17807918749` SHA `cbcf7bb8c89be06afd6dc8025c1a7915639160e07e2fd24122e98b952b8260b6`，实际6 tests 1 failure（`testVisual01MoriForReview` 在入洞察前 `dock.4` Missing live control；未到Mori close，不能宣称深色close验收；另外5过）。两者实际ZIP核验/打开全部27+21 PNG，浅色健康卡的键盘前后从旧版大面积糊成一团变为清晰数据标签且值仍保护，键盘上floating composer有单蓝色边；实际 close 返回原洞察黑球，有一个短暂布局位置变化（需看真实手势）。实际task三动作圆角等高。Direct static artifact `17808062644` SHA `be31d06afd85b9fa30f8b27a8acf656fcbd41967a63b149885a7cd5df8116ba5` 下载验ZIP/打开真实13/14 PNG，唯一light month仍stage settling-view，双主题实际XCTest calendar已通过。实际中间连颈 `dark-tasks-mid.png` 是46% fixture（非真实拖动中的截图），可见一体轮廓，颈口仍有明显折角和水平直线；接下来自然切线连续的融合几何改进，保持现有几何/手势断言不弱化。完全展开中性色卡面边缘太淡，与同主题背景层次不清；后续以原生材质调节而非假遮罩或人工大描边。
- #729 stable job `159755448038` 真实独立 local/swipe/online 步骤失败、rhythm步骤成功（实际artifact `17810035114` 尚待解压核对；不先称完整功能都过）。完整 job log 仍不可读（job final upload），下一轮必取原日志/真实Local QA诊断定位故障，而非重新猜或删测试。优先修深色dock.4 hit偶发、独立早期关闭/二次删除确认/在线真实对话（从实际错误区分设备runner超时与业务失败），然后调整中段融合切线、卡片冷静层次，多主题/字号/手感需要真实QA。用户已收到阶段包及未完全验收说明；保持1/1计划、不录模拟器视频/不日常发重复包。
- Work额度 5h100%、week39%、credits0、仅Dot支持send；main `41c4adc73f7888e806444b3792d71ef84c9ee17b` 不变。无需推送常规夜间/白天小修消息。

## 06:47 真正任务拉出验证、135单测和 Mori 关闭修复 — 2026-12-25 北京时间

- #723 `f6848b6c250ba01f9e37ca65311f2b77f6b89eb3` run `51672694938` Release真实成功。Unit artifact `17803852759` SHA `4bea581fb1575e975458b525f1a54ead8790368a7645c5a3886987cfb99f1157` 实下载验ZIP、Zstandard XCTest原日志 **135 tests, 0 failures**（两项新色彩测试实际pass）。IPA artifact `17803238463` outer SHA `f9343d2582c575124880f5eeb2ee9ca547a7ed7a126db0c35c04462d6b52f85e` 实际下载双ZIP完整性通过；**135421297 bytes SHA256 7acec3ceb3fc64b35d6d7b86cc6f5796caa0ff8ca686f46fb913bfd5be9f1431**。早8点最优已实测基线，尚未交付。#720 unit artifact `17804510006` SHA `52ed4f85edbb7e8a1c3c3c9bf859ba9381b8a80737aea78fecbeb6de9b3c8a15` 实下载验SHA/日志 **133 tests 0 failures**，IPA已验。
- #723真实完整 job `159728809452` 浅深实际4+2独立审查各6 tests 3 failures: **实际专注、任务创建/保存/左滑拉出三按钮/右拉、设置洞察往返均pass（双主题）**。真实任务由 #720 空frost host修复不再阻挡 task.new，旧 #713真实错误已复核。此为真实用户操作，不是fixture。Light artifact `17803484851` SHA `208833b045a91db71b8c28f0e864a71ef3bb732b3cccf945b3cd72b358944f95`，dark `17803504144` SHA `7013074531b8d08cdafad3d0646f684aaad67075c113c5f84f6b9e05d9680aa4`，均实下载SHA核验、manifest及实际各22 PNG打开查看。真实任务rail原图浅 `06FFD8AA-9661-4E2C-9E76-742CA7190018.png`、深 `1DFFCC55-597B-4E06-898D-10E93BE519FB.png` 清楚显示左滑后三个等高大圆角动作按钮、红色删除、未见遮住前景文字，光学上中性色玻璃需稍增加层次（后续不要把性能/样式改成过度描边）。独立二次删除确认测试仍超时，不能称手感/中间熔球/删除确认完整验收；下次优先真实验证。
- #723同源实图显示键盘输入焦点改为单色主题蓝，暗色日期/按钮文字更稳，纯黑Mori静态样式保持，但 `15-mori-return-before-assertion`（浅7BD0000D...，深4938B896...）实际在按关闭12秒后键盘/原mori界面仍显示，说明不只是GPU波浪超时。实际 #723早期关闭单测也失败于UI等待返回；不存在可靠闭环，#713 watchdog未解决触发。打开的健康首行虽然位置达标，键盘后底部超大frost覆盖几乎所有健康卡；实际需要控制safe area物理范围。
- #720 Direct artifact `17805110046` SHA `d143843e7c625a9913c5711cbb4ed89d97f9711e70f6f4ad44730122dcaef200` 实下载校验，14 routes全返回当前stage `not-active`；#723实际两个fixture图均为focus初始页，说明 route未真正切换，不把图冒充fixture。诊断修复改为DEBUG simulator路由检查 MainActor真实 `UIApplication.shared.applicationState` 而非可能是启动期旧SwiftUI Environment scenePhase快照。Release完全不包含路由。
- 最新 #729 source `53043042887aecafd3950b8616c240f5a8fa8b0f` run `51680751643` in_progress：`b8790ac` + `1b55f57` 实际定态Mori close控件与输入框同一 header/FocusState hierarchy（44pt明确contentShape，AX id在外部padding之前），按键立即clear focus、同一原生按钮在开/关波浪期间由根层承接，保持单一视觉/AX身份，不删返程GPU动画/早期反向/看门狗；实际close tap是否解决需真实UI。底部frost只允许物理安全区，键盘focused时不添加键盘高度，`54631fa` 新 helper + `a47008f` 真实unit回归，`79f91f1` 实际UI更严格44pt与退出键盘断言，双预检gate强化。两份完整脚本从最终源重新下载20个真实文件运行，46 uniforms均pass。#729未编译/验证时仍选#723已实测包。下一轮检查最新run build/136 unit/return、实际fixture状态，尤其用户08:00交付：若#729全部unit及关键UI证据比#723更强则校验该IPA；否则发真实#723测试包，明确Mori关闭/部分手势未验收、不是App Store包，继续1/1任务。必须附真实Library ID和GitHub artifact备选，不重复旧#644。无模拟器录屏。
- Work 5h100%、weekly39%，only Dot supportsSendMessage，main 实际保持 `41c4adc73f7888e806444b3792d71ef84c9ee17b`，未声称更换Astra或合并main。

## 05:48 原生截图对比、真实单测及下一次候选 — 2026-12-25 北京时间

- #696 完整 job `159700499501` 已完成，原始日志实查：Direct setup 是 45s simctl install 超时（已后移并延长）；Light/Dark Mori 关闭后 orb 未返回，task.new 真实 not hittable。Swipe 的 runner 在 AX loaded notification 阶段超时，Rhythm 与 Online 均独立 wrapper exit124，尚无业务断言证明功能错误或成功；不能假称网络或业务已修复。
- #703 实查浅/深各14张原生PNG（light artifact `17803355082` SHA `a0c96d32ccd0397581a73871e90497b8b2ae4398ceb2c879b7b2f6ebe1dbbfd0`，dark `17801738801` SHA `c64643434234bd41cf13885d84183369c4f826629cc5cdc0667b8dcde25035b6`），两ZIP/manifest/实图接触表已核验；黑球、主题色环稳定，旧键盘黑边仍在（这是#713之前），不能声称任务拉丝实图。#703 light task.new 存在且 y125.3..195.3 仍 not-hittable，AX透明Other y0..218.3 重现；dark task.new 位置 inf，故真实task未正常完成。#720 真实空frost host卸载针对该问题，仍待严格回归。
- #713 `21e25857be0f9c80ba2616d2c70f8833c5e002a1` Release+实际单位测试成功；artifact `17802893146` ZIP SHA `d5fa05ec9437c882b69788a641b2896112a1902e404378cb1eb04b36acd7b9d2`，下载校验解压zstd原始 XCTest日志 **133 tests, zero failures**，双语真实模型与新contrast/close deadline pass。IPA artifact `17802380931` outer SHA `eeabc65abd6121d794667cd9cc4d0354496c6a869a92e8ade0c107c9fd8cba0e` 下载两ZIP验证通过，IPA **135414869 bytes SHA f81a4303bcbe04b4ea487a4b1fe1a92f1a08c08ee451c856e84fbdfe5541446d**。Direct static artifact `17804105010` SHA `756fc47ce121c43c081812d06ac5e9f9cd096133633f0b67066f320d2b5a4bbb` 实查14 routes no matching readiness，未产图；新#720 stage机制解决待验。#713独立UI尚在运行。
- #720 `7cd4157d9a70cb0df4e63ba6fd022d79a9725d91` run `51670113224` Release真实成功，IPA artifact `17802599087` outer SHA `58bbcf1d1f137079b40bf166ba44ba89d2138bdbbd8c26359399e3641d8ca02a` 实下载两ZIP均通过，**135416133 bytes SHA 75f8ca87d6ed34a0b32dd24aede1f8d7dbf1a9e8387026ae906bce7b0e153eeb**。同源 unit实际进行中，需核对后选08点候选，不先交付或声称UI完成。
- 本轮另据#703实测像素：深色蓝色计时按钮 RGB(8,131,255) 白字对比约3.68:1，黑字5.70:1；浅色蓝RGB(10,131,254)黑字5.69:1；真实灰卡暗色 RGB(56,56,56) 原蓝文字约3.18:1。不是系统theme必然自动反色。依据先前W3C原则，`44e2c2f` 有色文字参考实际卡面代表亮度0.82/0.055，最小幅度向对比中性色调整保留色相，原生饱和填充按钮依实际tint亮度选黑/白而非scheme（仅两处计时主/确认控制），无色glass仍primary；原nontext outline保留。新增2个真单测（深浅/多主题、样本像素、glass/fallback），`d80f690` 两份完整预检从该commit重新获取全部20个源文件均实通过。最终source `f6848b6c250ba01f9e37ca65311f2b77f6b89eb3` #723 run `51672694938` in_progress，新增实际helper断言，保留已有手势、粒子、功能。尚未CI验证。优先下一轮#713 return-before-assertion实际图与#720 static marker/fixture图/units，以及#723实际build/tests；勿把静态fixture或unit冒充手势验收。
- Work usage 5h100%、weekly39%、credits0，只有Dot支持send；未声称使用Astra。main `41c4adc73f7888e806444b3792d71ef84c9ee17b` 实际不变。08点阶段交付如仍有失败，发送最高实际可测试候选+真实未通过项，而非小修多包；1/1 08提审候选目标不变。

## 05:31 任务命中回归与原生静帧入口 — 2026-12-25 北京时间

- #696 实际 Local-QA `17802460555` (outer SHA `e8cb5a1ea156d2797a7246eef569c7a7df14dbeb6e2c074ee2712a8c9e9da54f`) 真实日志：`Failed to not hittable: Button, {{20.0, 125.3}, {362.0, 70.0}}, identifier: 'task.new'`。与深色实图QA相同，非假定按钮不存在。#696 Swipe-QA `17801234265` ZIP校验通过，但没有找到对应 test case 真实错误；完整 job正在最后上传，下一轮取原始日志查 swipe/rhythm/online 真实原因（所有步骤记录失败，不能泛称模型失败）。
- #703 Direct静帧 artifact `17802835246` ZIP SHA `17e35fabdf54f1dd8f19b83f60be6c90d4e9878c5530d288c97ebbc5769696fa` 实下载：setup通过、14个路线均实际 simctl launch 后无 matching route readiness，零PNG。#703 UI harness已编译并正在light audit。解决 diagnostic transport 而非伪图：`ff345ba` DEBUG static route 支持明确 launch argument及SIMCTL_CHILD env，独立任务不被自身 view layout 重建取消，启动前等 scene active、按stage写marker；`87efcc5` 添加真正 native `XCTest` 2个分开的静态验收：实际任务rail46%/100% unsaved fixture和月历选择，保留原手势严格测试，静态fixture单独标名不冒充拖动。新 pipeline launch后重查data container，失败附 stage marker，浅深均执行新 tests。
- 最新实际 source `7cd4157d9a70cb0df4e63ba6fd022d79a9725d91` #720 run `51670113224`，包含0 coverage不挂载空material host修复（直接针对实际 task.new not-hittable；尚待证实根因），#713实图修复与新route/fixture tests。两份原完整Python gate、YAML及静帧Python全实通过；#720 prepares models正在运行，不打断#696/#703/#713活动。#713 Release及native simulator app compile和boot实通过，Run unit tests underway，IPA artifact `17802380931` outer SHA `eeabc65abd6121d794667cd9cc4d0354496c6a869a92e8ade0c107c9fd8cba0e` 尚未本地校验。#703 IPA已校验及131单测pass，最优候选根据后续实际测试选择。08点检查点用真实成果，无论如何不把unsigned当App Store已提交。

## 05:21 实际视觉审查与下一轮修复 — 2026-12-25 北京时间

- **首次实际取到并打开28张用户界面的原生截图**：#696 同源 iPhone 17 Pro / stable iOS26 simulator XCTest，浅色 artifact `17801316362` ZIP SHA `ea775bb1aadbee50dbf8388b8f46aa6aa2e26763d422b7ca63665ded66e8006d`（14 PNG），深色 `17802060984` SHA `0bcc88f40783592786c274069888c9389c6dff4882fd7d9f39f0972fd1daba7d`（14 PNG）。均实下载验 SHA、读 manifest，打开实际两套全画面及高分辨率原图。浅色 `10-insights-and-idle-mori` 原图 1206×2622，黑球确切 31,689 个选定球内非眼像素全 RGB(0,0,0)，亮点数量0；两只白眼、圆边完整，深色仍为纯黑球且背景自然分离。完全不同于用户#644毛刺/有针孔实机图。保留真正粒子引擎及真实覆盖单测，**静态不能证明解构/回收手感**。实际 focus idle/running/paused/end confirm/after end、洞察详情、设置在浅深均有原生 PNG。不是iOS27/实机、没有录像；原图只作诊断，不嵌入app。
- 实图暴露浅色输入黑色粗描边而非主题色（旧4.5:1文字规则导致切为黑）；空对话键盘弹出时健康首行被自动底滚推到 Mori 下面、头部 frost 顶端与状态栏硬切；深色 privacy note/placeholder 太弱、composer 额外阴影过重。浅/XCTest原log：4 tests 2 failures（Mori close tap 后 `mori.insights.orb`未返回，任务 `dock.3` 未 hittable）；深：同样2 failures（close后orb缺失，任务 `task.new`存在却未 hittable，AX确见任务页/按钮y125..195，与始终存在的顶部Other overlay y0..218相交）。专注及洞察/设置视觉测试双主题实际通过。不得宣称全过、不得放宽断言。
- 根据真实截图修复并触发 #713 source `21e25857be0f9c80ba2616d2c70f8833c5e002a1` run `51668551581` in_progress：`9ddcc5a` `115ff89` 黑描边改主题色、依据[W3C非文字3:1导则](https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast.html)低对比时最小量混合中性色、高对比4.5、实际完整 stroke、不回到彩虹；`366ca2e` 默认蓝/浅深及高对比测试。`6b49e29` 顶部和底部材质延伸进真实 container safe area、foreground仍sharp，空聊天focus不再底滚遮首健康标签；`06100e4` 模式隐私信息/placeholder更清楚、去原生玻璃上的重复shadow。`e062238` `413b733` Mori返回保留真实波浪及GPU handoff，增加独立有界恢复 deadline、用户第二次关闭可主动退出、关闭时隐藏背景AX，`c8074a7` deadline测试；`5b490ad` 真实UI新增健康标签位置、失败前实图和12s正常返回断言、任务dock前实图。两份源预检本地全部通过46 uniforms。#713 改的是实际新图与真实失败，不是假称完成。
- #703 `015b3f6bc63278e86badcd9405deba677231d513` 实际Release/Metal成功，artifact `17800921858` outer SHA `07bddd619a29405cf89a8f9d2353d4c504b71611de26396bc327ebc02191e4a9` 下载校验两个ZIP通过，IPA135409865 bytes SHA `3693b63aaa8769c9fa2e6d0eb3370c5116bd9e6b34701fd61cf578957fdf253e`; 实际 Unit-QA artifact `17802495647` ZIP SHA `23ceb5be994f8134f0dcf752c93061916928f7f187e0ad06b5b12daafc86e811` 解压原日志 **131 tests 0 failures**、真实双语分类与native/source校准通过。#703 去文字mask，当前静帧direct仍运行，优先实际通知中途与完全展开。未交付。
- 额外针对深色实际 task.new exists-but-not-hittable：`9c03905` `3ed703f` `e7e7b26` `4f0e3c2bb8f0f47f7a391c1aa8d418bdb13d6032`，覆盖为0时卸载无用顶部/底部 material host，不再把透明 Other 置于按钮AX hit tree，对正常实际 scroll blur 渐进不变；是否为 root cause 待真实UI，保留旧手势与全部assert。两份完整源预检实过；此最新源暂未触发新包，待 #703/#713 实际结果后统合。下一轮首查 #703真实direct 14图及 #713编译/全量单测和真图，用户醒来8点真实交付检查点不变。若没有完全UI通过，只报告能证实的、不要说已上架。

## 05:04 真正通过 131 单测，通知新版启动 — 2026-12-25 北京时间

- #696 `c070dc8fd5b79aca2f5b11f64fbe3622cd45cd91` Release/Metal实际成功；artifact `17800336777`, outer SHA256 `d6cdc4b7fac1b981a0c777151f77ea2942adf54aa4510ad0b6fc5555b2a45ac4`。真下载并校验两个ZIP完整、IPA135405275 bytes SHA256 `1924813c1fdc3e4f141bf77db87df69a55d3c16d003b514a0ae9678aa200261b`。同源 stable native debug app compile + sim 数据迁移成功，Run unit tests真正成功；下载实际 unit XCResult artifact `17800726491`, ZIP SHA256 `2c34e890ffef418a59561ecc0e6709d722d4d2f3eb94e627f03c89f9d5551bf6` 并解压 zstd 原日志：**131 tests, 0 failures**。原中英文 distraction/outside 真实分类通过（11.402s），新原始 tokenizer/mask 与 source embedding 校准通过（1.392s），FP32修复有真实证据。IPA仍未视觉验收/未交付。
- native direct capture 的 #696 artifact `17800822655` 实下载并验证 SHA `241b768baf594a2c6f57f7f7564bd791b5339502a1ef3eb52d8439c09ae5b4f6`，ZIP 仅142 bytes、`results.json` 确切为 `[]`，定位失败于每个 route 之前的 setup，**原因尚不能猜**；正在运行的 job `159700499501` 日志 connector 仍不可读，网页 GitHub live job显示需登录看 logs，未要求用户登录、不绕过。XCTest UI harness 正在执行，留其继续。
- 最新实际 source `015b3f6bc63278e86badcd9405deba677231d513` #703 run `51666417564` queued，包含已实做通知 mask 去除/原生标签和长标题回归、新 mid/open debug static fixture，加上 native app 独立编译、单测先跑，再直接读取同一个干净runner由此源码XCTest安装的 App（失败则150s独立 install，不依赖单测通过）；每个 setup/route stage 与失败的真实 stdout/stderr 被明确写入 results，14张原生静帧严格 gate 不降级，真实 UI suite 保留。已验证 YAML、Python、步骤顺序。#703 是有实际新增源，不是盲重跑 #696；不打断#696活跃UI。优先取得真实静帧和 #703 全量回归、真实IPA；08:00检查点如果未完成，以 #696 131 pass 真实备用测试包及具体未验收项报告，勿冒充真机通过。

## 04:50 通知内容遮罩移除与真实中途静帧 — 2026-12-25 北京时间

- #696 FP32 两种模型转换与 manifest 校验实通过，CoreML artifact `17798714096` ZIP 227927697 bytes，SHA256 `7a7ce2f215d2538a5e586847098b5d21138e9fa6eb3c1526412fc28aed22a869`，实际 Release build/独立 simulator app build 均正在运行（还未证明模型推理）。保留当前活跃 QA，不打断。
- 根据用户明确不应拉动时有遮罩盖住，实际检查旧 `LiquidSwipeDeleteRow.rowSurface` 内容上有22pt 人造渐变 alpha mask。`b778d5e` 去除该 mask，保留固定 leading/card canvas、真实圆角材质边界/连颈 contour 与冻结行高，给文字实际安全宽度用原生单行 truncation，保留原本的语义标签；不是压成细条，不移除球融合。`fa99086` 任务标题和时长 layoutPriority、边距统一，历史记录日期/时长单行；`ac44994` UI 回归长任务名、开合前后实际 frame leading/height/width、完整 VoiceOver label，原二次确认及手势断言保留；`5959de3` 两份 preflight 强制 rowSurface 内无梯度 mask、固定 canvas 和实际 viewport、原 geometry test。
- `d745966` 添加纯 DEBUG simulator、实际原生任务 row renderer 的固定虚构长任务（未保存、不联网）`tasks-mid` 46% 与 `tasks-open` 100% 几何静帧；`5cbaeb694c3a94dbc8c85b438f8b5f28f23b6131` 让明暗主题各7页实截图，results.json明确 fixture=true，不冒充实际拖拽，真实 UI gesture test 单独保留。两份完整 Python preflight 用真实最新文件本地通过46 uniforms，YAML及静帧脚本语法也通过。此最新源码尚未触发包，待 #696 实际结果及必要更改后统一启动。下一轮查 #696 当前真实 PNG、单测与模型，然后触发有实际新增源的最终构建。08:00 阶段检查点不变。

## 04:46 真实 XCTest 与设备端模型精度修复 — 2026-12-25 北京时间

- #692 稳定 Intel CI job `159671106952` 完整原始日志已可读：`Build local UI validation target` 冷编译在 ContentView.swift SwiftCompile 时 660s wrapper 超时退出124；非业务/源码断言。独立 `Run unit tests` 真正跑完130 tests，2 个失败断言集中同一 `testBothBundledEncodersInferKnownIntent`：中文和英文精确 distraction 原型的真实 Core ML 预测都返回 outside；其余测试通过。明确通过 `testOnlyNewestDockLayerOwnsSharedCommandsAndRenderer`、两边磁性粒子覆盖/解构重组、通知连颈/释放速度/反向/精确终点、Mori 前景可逆、scroll frost 和日历强调。Unit artifact `17797367513`，outer SHA256 `84c158d68cb2b422a397544ceb40ffdea5ee7be2fa57b7e2ee4d654a5e2ec905`。无真实静图，不称视觉验收。
- 根据 Apple [Core ML typed execution](https://apple.github.io/coremltools/docs-guides/source/typed-execution.html)，敏感模型可保持 FP32，CPU/GPU均可，ANE 不再适用。目前失败原因可能是 FP16 数值偏差，尚未证明；拒绝降低阈值、硬编码关键词或把 expected 改成 outside。`49fa4bd` 两份原有 pin/hash 保持，转为 FP32，新增由真实 PyTorch source 产生的固定中英文 IDs/mask/embedding fixture；`72f952e` 仅 DEBUG CPU calibration entry，`c6ccbb0` 保留真实 classification 和 outside 断言、新增真实 native tokenizer 与 source IDs/mask 完全相等、native embedding cosine>0.98。包体仍受500MB gate，预计大于107MB但不凑大小，实际体积以产物为准。需要真实 iOS Core ML 回归，不能先宣称修好。
- 最新实际源码 `c070dc8fd5b79aca2f5b11f64fbe3622cd45cd91` #696 run `51664087248`：新 FP32 cache key/manifest 校验，独立 generic native app-only compile (native host arch) 1200s，并在真实 boot 后直接静帧；XCTest 单测、独立 UI harness build各自执行，不因视觉失败跳过单测，不删除断言。先编译 App 后启动迁移以免竞争，保留180s UI test timeout、无录像。更改的 Python conversion 和 workflow YAML 已在本机实际语法校验通过；最终以真实 CI 为准。#696正在运行。main 实核未动；Work 5h100%周39%，仅本Dot支持发送，未宣称切换Astra。8点检查点不变。

## 04:01 稳定版 UI 检查仍待定位 — 2026-12-25 北京时间

- #692 job 159671106952 `Build local UI validation target` 已实际 failure，独立 boot/静帧 skipped，当前 `Run unit tests` 确实 in_progress（证明新 guard 起效）。原始 job log endpoint 暂时 404 BlobNotFound，不能猜是编译或 runner timeout。继续该已运行的 unit job，不重启、不把失败静帧称为审美通过。待完整原始 logs 定位 UI target，下一轮可考虑将 generic iphonesimulator App build 与 UI test target build 分开，使真实静帧不被 UI harness 编译阻断，仍保留全部严格 XCTest；先确认真实原因再改。#692 同源 Release IPA 及完整性验证不变。

## 03:50 实际 Release 产物已通过完整性校验 — 2026-12-25 北京时间

- #692 `3895d8b4cbbaca07463f71fe70c10d6ce3e766a3` run `51655283401` 实际两个 runner 的完整源码预检均成功，Release build（含 Metal）及上传成功。真实 artifact `17795119948`，outer SHA256 `5d45f877bc61e9c47854ca72786b3ffb304b12e2b837bf660a77f68683ecef59`。已下载安装包归档并独立验证 outer ZIP、解压、IPA ZIP 无错误，IPA 107260670 bytes / SHA256 `2de35469cbbddac8d85ab8b835265307332a2933acc124a97defb2009a162c55`。未经视觉验收，暂不交付。
- 同源 stable QA job `159671106952` 已真实通过前置、生成工程，正在 `Build local UI validation target`，等待编译、新300s simulator迁移及实际静帧。#691的旧 gate 问题已在真实 runner 验证修复，而非仅本地预检。下一步获取并打开实际新图与单测，勿重启当前任务。8点按真实结果报告。

## 03:45 当前接续 — 2026-12-25 北京时间

- #691 `6c6adb0` build 和 stable-qa 均在预检明确失败：`Missing required interaction contract: Mori endpoints come from the actual window-space renderer`。原 gate 仍要求 `captureTransitionSource: true`，然而新唯一 owner 实际改为 `captureTransitionSource: ownsPage`，不是 Xcode/Metal 编译失败。已同时修正两份 gate，保留实际 renderer/global 坐标/安全区测试，并增强检验实际 `captureTransitionSource ? globe : .zero`；从新 commit 逐份重新下载全部20个源文件，在本地运行两段完整原 Python gate，均成功（46 aligned Float uniforms；原其他 gate 未削弱）。
- 最新 `3895d8b4cbbaca07463f71fe70c10d6ce3e766a3` #692 run `51655283401`，prepare_models 成功，实际 Release 和 stable QA runner 已启动。#683 rerun ARM 再次 canceled 无步骤（但同源 Release artifact 仍有效），#673 旧 light artifact 仍未出现。优先获取 #692 的真实 PNG、完整 XCTest 与同源 IPA，避免再次盲触发，失败先读原日志。Work 5h100%、周39%；仅 Dot 可发送，未假称已切换 Astra；main 未变。
- 08:00 阶段检查点仍有效。不将本地预检通过当实际编译或视觉验收。

## 02:53 稳定版 runner 根因及新构建 — 2026-12-25 北京时间

- #684 job 159641479370 原始 logs 终于可读：首次 `simctl bootstatus -b` 在 iOS 数据迁移（Gathering plugins、ContainerMigrator、LaunchServicesMigrator）仍在正常进展时撞 90s wrapper timeout，真实 exit124，**UI target 根本还未编译**，不是业务失败、GPU/SDK 不兼容或截图失败。单位测试因前一步失败 default guard 跳过。已修 `fc53a81` 保证 unit 独立。
- 最新实际源码及工作流 `6c6adb098e89a61aacbe4cb94876d083fd0d4b26` #691 run `51647680884` queued，包含本轮唯一 active Dock owner 及新增回归/源代码 gate；同时正常 Release package + stable QA 备援。首次 sim 启动与 debug build 分开，编译时并行启动，在单独步骤最长300s 等实际数据迁移完成，成功后才采集真实 native stills；即使 visual 失败也独立运行 unit。现有 #683 原 Xcode27 ARM 重跑仍 queued。不得把 stable iOS26 当 iOS27/实机验收，不发送未审美合格的小包。
- 下一轮首要查 #691 stable UI 编译、真实直接静帧与单测、#683 ARM retry；如果 direct native still有 PNG，校验ZIP、打开真实图片并按用户图逐项对比，不重复一轮纯代码假验证。不重复无目的触发构建。

## 02:51 补充 — 2026-12-25 北京时间

- #684 stable Intel QA-only runner 已成功领取，前置/项目生成实际成功，但 `Build local UI validation target` 失败，后续未获得 PNG；unit 因 reordered default success guard 被跳过（不是实际测试断言）。正在收尾，日志端点返回 BlobNotFound，不能猜原因。已修改 `fc53a81`，不论独立视觉目标失败，仍在已生成工程时运行真实 unit tests。保留全部 UI gate。后续拉实际 job 159641479370 原始日志定位 stable 构建/启动具体问题。#683 rerun 新 job 159641004365 queued；#673 light upload 仍未显示 artifact。
- `759d371` 增加唯一 dock owner 源码/测试 preflight。最新实际源码是此提交（不触发 IPA，避免正在等待的 #683 验证再次被取消）；后续结合实际审查/回归后触发完整构建。当前用户可测试的已构建版本仍 #683，但用户不需只通过构建的小包。

## 02:48 视觉验收 runner 备援与页面唯一所有权 — 2026-12-25 北京时间

- Work 5h 100%、周39%；账户明确可发送的任务仍只有本 Dot（旧聊天不可直接发），不声称已使用 Astra。main 实查仍 `41c4adc73f7888e806444b3792d71ef84c9ee17b`。
- #683 `9ec67112a14ed6aa0b4679d74d56301f117131e6` run 51637711995 Release build/Metal/全部前置成功，包括 1.42s 精确弹簧归零；IPA artifact 17790735230, outer ZIP SHA256 c6fa959441b3dc19b61008a0dee2c16c49df03264192b4a438a5de1ddc75318a。未交付；ARM Xcode27 unit job 等 runner 时 canceled（无步骤），不是编译/单测真失败。已只 rerun 该 job（159612552235），等待。#676/#681 Release 均成功、ARM unit canceled。#673 XCTest light step failure、正在上传；暂无其PNG。
- Xcode26 stable Intel 原始 runner image 文档确认 sim runtime 可用，#683 真实 build log Xcode26.6 / SDK26.5。新增**QA-only** marker `[stable-qa]` 在 `e6bf57a0e8aced4e846773341831584879acd58e`（#684 run 51646407798）：只 prepare models 和 stable macos-26-intel unit/UI/原生 stills，不重复 package IPA；正常 `[build-ipa]` 仍走 Xcode27 ARM unit。优先直接静帧再执行 XCTest，防卡死导致完全没有实图。02:48 #684 stable runner 已真正运行 Build local UI validation target，#683 原 job queued。稳定版 simulator 实图不能冒充 iOS27 或真机，必须打开真实文件。
- 本轮额外真实源码 `deca7c8`, `5d44e52`, `f263cce`, `668204a2d4985bf627c362ed3d20ab5cc0acb101`（**暂未触发 package 构建**，避免中断现有唯一有进展的 QA）：快速连续切 Dock 可能同时保留多个 outgoing live layer，旧洞察重复活跃 GPU/写入过时 source anchor/滚动覆盖，旧 Tasks 可能提前消费 Mori 新建任务指令。为每层定义唯一 newest owner，旧层保持可见波浪 composition、冻结 GPU，不提供 date/hero source anchors、scroll edge coverage、共享任务创建命令。当前任务页有 owner 后才消费绑定指令，新增重复 timeline retarget/current owner 测试。先让 #684/#683 产生实图与准确测试结果，再归并本轮增量触发新构建；不猜 visual pass。
- 08:00 阶段检查点不变。若届时实图仍受 runner 阻塞，报告已通过编译/单测/具体失败及未实机验收，不能假称做到。用户不需要夜间常规小包或消息。

## 01:49 真实回归与前景过渡改进 — 2026-12-25 北京时间

- Work/Codex 5h 已正常重置为100%，周额度39%；账户可发送的 threads 仍仅本 Dot，原已有普通工作聊天不支持发送，所以不假称切换为 Astra；继续本开发分支，最新 main 实查未变。
- #673 run 51632889835 Release/Metal 构建成功，artifact 17788645290（外层107259895 bytes，未交付）。真实 Unit-QA artifact 17789531134 下载并校验 SHA256，解 zstd xcresult data 查看真实 XCTest 日志：128 tests, 1 failure，**127 通过**；磁性全群释放回收、336px实体粒子覆盖、日历语义强调、实际拖拽速度继承、通知融合 path、渐进模糊 coverage 均通过。唯一失败是 `testRetouchStartsFromVisiblePositionAndReverses`，`1.42-1.12` 浮点略小于 0.3，返回 0.041169 而非 0。已在 `d83b069` 增加 1ns 的时间戳舍入兼容，原始断言不动，并在 build-host preflight 加入真实同样反向端点数值约束。
- #650 完整原始日志已查：本地详情返回实际 synthesize event 超时后 step 12分钟被杀；后续独立 swipe、rhythm、online 步骤各在启动/重启流程超时，未生成其诊断文件；job cleanup 明确有遗留 xcodebuild。不能虚构业务断言。#655 静态 artifact 17786439444 实际 ZIP 校验解压，仅5个 light.xcresult 启动诊断文件（13KB）；XCTest 卡在实际 app 启动/install，**无任何 PNG**。不可当审美验收。
- `47cfedc`, `60cb330` #676 run 51637275411 已触发：DEBUG 且仅 simulator 的原生页面路由，使用真实主视图、真实 Mori open 流程及实际完成 marker；CI 直接 simctl launch + 只采静帧，浅/深各 focus/tasks/settings/insights-month/mori，明确无截图计失败。与 XCTest 独立，不能证明手势。Release 根本不编译 debug 路由逻辑。不录视频、不合成截图。
- `f0896e9`, `1f4fff2`, `760a8d2`：针对用户指出 Mori 拖动/展开遮罩切割，**移除 MoriDetailSpaceView 整个前景 radial mask**，仅实际背景保留波浪揭示，完整健康/对话 scroll stage、悬浮输入、健康按钮、渐进实材质分段真实位移/渐显，从既有同群粒子波浪进度驱动，反向使用相同曲线。取消关闭时整个前景突兀的0.16秒强制淡出；保留独立 hero handoff、full-screen Metal、实际键盘/关闭可用，新增 whole-component reversible curve 测试，CI 强制前景无 radial mask。
- `2eddac9`, `f2216b6`: bounded subprocess wrapper 对每项 UI xcodebuild 和重启命令独立限时，失败终止自身进程组，保留真实失败和后续独立测试；Linux 实际成功/超时退出124已验证。#681 run 51637584296 queued。
- 最新实际源码 `9ec67112a14ed6aa0b4679d74d56301f117131e6` #683 run `51637711995` queued，包含全部修复及更强验收。保留现有完整 UI 流程，禁止仅凭新增单测认定真机视觉达标；按实际 CI status 继续。下一步优先 #673/#676/#683 实际截图/测试与通知前景收缩遮罩的真实视觉问题。用户已拒绝频繁试验包，不发常规 IPA，1/1 目标及当日08:00检查点不变。

## 01:18 真实进展 — 2026-12-25 北京时间

- #668 `c9cd6e52aa6208ea7003c5ec9242b5247ca2c67b` run 51630499299 Release build/Metal/preflight 已成功，artifact 17786886905（外层 ZIP 107256109 bytes），单测等待 ARM simulator runner，**未确认 GPU 视觉**。#664 build success，unit canceled；#655 visual baseline failure，stills 正在上传尚无可用 artifact；#650 task swipe 独立测试 failure 后 rhythm 在运行，swipe diagnostics 尚未列出，需真实证据。
- 用户要求全应用重新审查，不复犯以前全部问题、主动找 GitHub 原始仓库，500 MB 包体预算以内自由使用；完整 active release gate 和来源筛选写入 Docs/Interface-QA.md（docs-only f995e983）。新核对原始 Apple Landmarks/GlassEffectContainer，MIT MergeableView、VanishKit（拒绝 frozen snapshot）、Gemini3Particles（学习同粒子目标/速度，不复制）、Fierro（非商业许可不可集成）。
- `8781eaf`, `5b74647`: 独立实图 QA 分拆 Mori、专注、任务、设置/洞察四个 bounded XCTest；Mori 先独立测，不再被任务手势挂死阻挡。浅/深分步骤、独立上传结果，XCTest 180s per-test timeout 明确计为失败，保留所有真实截图和断言、原有完整交互测试，绝不录屏。CI IPA gate 增加 500,000,000 bytes 上限。
- 针对实机图洞察日历每个空白日期都用蓝边灰圈的杂乱层级：`cbe19ba`、`8ad2c70`、`4e645c1e9e0e2dd9b4581d67bb1c0edbd1544de2` #673 run 51632889835。未记录日只呈日期；记录日轻主题强调及保留次数点、今天小提示、选中日实色高对比，空白日仍可点查看，日期单元用完整矩形热区，前后导航 30pt视觉/44pt实际，新增语义强调测试，保留真实锚点转场。待编译与真图对比。HEAD `e58c5c3d4a28bb44e3439a4431684a77cb26c228` 只是注释归位（后续 docs-only）。
- 当前仍在开发分支，不发送未经视觉审查试验包。若旧 #655 截图到达可作材质对照，#673 新独立截图审查优先；不可将旧 UI 对照误当最新版本。

## 总体改版与包体预算 — 2026-12-25 01:15 北京时间

用户要求全应用改版和全量回归，不局限于 Mori；前面指出的每个问题不得重犯。每天复查用户分享的设计参考并主动找原作者、GitHub 原始源码及许可证，筛选有用、适合知序的设计，不能盲目堆效果或下载不明代码。新增明确包体预算：**500 MB 以内可自由使用**，不要求为了缩小安装包剪掉有用的动效、模型、资源；不凑大小、不堆无用内容；真实设备运行性能、耗电和清晰反馈仍必须保障。继续以 1.0 提审准备版为目标，按照最新验收标准执行。

## 最新用户明确纠正 — 2026-12-25 01:04 北京时间

用户三次澄清 Mori 不是平时散粒球，而是视觉上完整、纯黑、磁性凝聚实心球+双白眼；实际运动触发（点击等）才解构为全身粒子，动作结束同一批粒子重新吸合为实心球，禁止另画黑圆覆盖或渐变切换。实机截图 IMG_7908.jpg 已实际查看（Library `libfile_1246582df16081919c4bcbc8625b8cd6`），黑球中央白针孔、边缘毛糙，**不合格**。#668 source `c9cd6e52aa6208ea7003c5ec9242b5247ca2c67b`, run `51630499299` 已触发：均匀粒子壳/静止凝聚无独立随机扰动/内部实体重叠/边缘细化/真实局部动作解构重组；强化 336px 完全实体覆盖测试、实际触发包络回收测试。详见 Docs/Interface-QA.md（docs-only `6208cbc827779c0ada208c6073dbc3804d06715e`），需要新实图验证，不假称已验收。

用户同时强调拉 Mori、通知等中间过程常被遮罩盖住，不允许通过遮罩/贴图掩盖几何问题，必须时常复查既有参考。允许必要原创图形，不为体积堆素材。保持真材质渐进模糊的合法背景蒙版，禁止用内容透明蒙版伪装完整过渡；检查当前通知卡内容边缘 mask 和共享元素层级、手势中途与反向，不只看停止后的静帧。
- #660 build成功、unit canceled（后续 #664/#668 全量重验）；#664 build运行，#655 stills audit仍运行；#650 standalone task swipe运行。继续取得实际静态图片与诊断，主分支不动，不录视频/发常规试验包。1月1日交付任务继续。

## 最新接续检查点 — 2026-12-25 00:58（北京时间）

- #664 最新源码 `2ac5f4c9e18c91c48326213cd314498bbab5f30f`，run `51629490684` queued。用户分享弹簧、Q弹玻璃、即时物理反馈参考。Cantrip 作者原文与 WWDC 原始文档已读；Q弹玻璃原笔记未能读，链接保留。通知卡松手原固定 cubic curve 已替换为实际拖动速度驱动的临界阻尼弹簧，保留跟手、可中断、行程限制、不越界；新增导数、方向、边界的测试及 build-host 验证。验收未完成。具体 Docs/Interface-QA.md。
- #660 run 51627947677 build成功，unit job queued。#655 light/dark 仍执行，须优先取得并打开真实截图；不要频繁发 IPA。
- #650 artifact 17786585374 已下载并核验 ZIP SHA256，原始诊断显示 timer/new task/settings/日详情进出已通过流程，二次打开日详情后 edge drag 0.02→0.78 事件合成超时 160s，app log 明确 SystemGestureGate timeout。不是业务断言或视觉验收，保持右滑返回回归，不删测试。优先复现实拍/独立手势、检查边缘与系统识别冲突，不误判。任务左滑独立步骤随后运行。
- 1月1日目标不变，不修改 main、不录制模拟器视频、不盲目发中间版本。用户新参考集中在 Docs/Interface-QA.md 顶部，最新 docs-only `a3274bbbdc1647f8050f1b00ec69995f80e2c3e2`。

## 最新开发检查点 — 2026-12-25 00:51（北京时间）

此检查点覆盖较早的源码与 CI 状态。用户已否定 #644 真机观感，停止频繁发送仅通过编译的试验包；下一阶段须根据真实静态界面及交互验收反复修。用户明确 Neural Expressive 参考方向，以知序自己的品牌、原生 SwiftUI/Metal、克制的有效动效实现。详细新增的设计研究与读到/未读状态记录在 [Interface-QA](Interface-QA.md)，优先使用用户原实机参考。不要把参考逐条盲目塞入产品。

- #655 source `a592deb9afe83cf67c2b67a3b08e2ab8caabe5a4`, run `51624741491`: 真实 Release 编译、Run unit tests 和 UI target 编译均成功；独立 native light/dark stills 步骤还在执行，未获得可审阅结果。新增真正的内容、辅助、交互控制三层材质与中性主题画布；保留真实动态液态玻璃、关系适配及原功能。
- #650 source `c3d184cd6581743e78f3bc002f2898b0aaaed307`, run `51622363888`: build/unit/UI target 成功，实际本地交互测试步骤失败，诊断正在上传，job log 暂不可读；必须取真实 xcresult/断言再定位。Mori HTTPS 重定向拒绝安全增强仍保留。
- #652 baseline canceled；#654 build success。最新代码 `b7889f712a163f2e5e61af684d237065a82bd039`, #660 run `51627947677` 已触发。新增正向/反向真实 scroll geometry coverage，若没有隐藏内容则关闭该边模糊，羽化适配 viewport；Mori键盘和卡片吸入不破坏；发送按钮保留36pt视觉、44pt真实触区，计时Done同样满足44；严格单测/UI断言、静态截图查看。待核验编译，不能声称新 shader/视觉已通过。
- 参考来源与后续审查：Apple HIG materials、Anthropic 实际视觉审查研究、Google Neural Expressive、用户小红书多篇，以及 Cantrip 渐进模糊和热区（作者原文）、Libraries.dev SwiftUI Thinking Orbs / Wave、Open UI 实例、BUCK × Google。见 Interface-QA。确保清晰、温暖、有方向，留白合理；不是全局光效、假高级、功能删减或贴图。仍坚持黑球由同一粒子构成，勿叠加其他小球。
- 原普通聊天仍不支持 Dot 发送，Work/Codex 5h 实际0%，预计01:22重置，周39%（00:43检查）。按许可继续现有仓库直接开发，不假称已切换 GPT-6.3-Astra。后续如有真实可使用的已有任务优先切换用户明确指定模型；云端工作与 CI 不依赖用户设备。1/1 08:00 RC 提审准备目标不变；main 保持不动。

## 1.0 发布候选目标 — 2026-12-25 00:11（北京时间）

用户已委托持续自主开发，**2027-01-01 08:00 北京时间**是交付 App Store 提审准备版的检查点；12-25 08:00 仍检查当日测试包，之后不停工。用户不再频繁查看项目，由开发者自行学习后续分享的设计链接、取舍合适效果，避免无用装饰与贴图。无需每次确认可逆开发，重大进展、实际阻塞和最终结果再通知。

- 当前验证：#644 iOS Release/Metal 编译和 **121 个单元测试全通过（0 failures）**，但完整 UI target 编译在 `MoriVisualUITests.swift:167` 因同一函数重复声明 `end` 失败，未开始 UI 执行。已实际修正 `d1c676e437c0c93c7e196cddb0a71a5863304ea6`，将边缘返回终点命名为 edgeReturnEndpoint，保留全部原断言；该提交触发构建。先查 actual run。#647 已通过前置检查，Release Build 正在执行。
- 12/25：完成现有动效/界面/交互回归，不能用简化效果绕过错误；重点看新粒子、内容浮层、左滑、详情返回、真实键盘。
- 12/26：计时/记录/任务/洞察、后台恢复和冷启动、同步、无网、Widget 与 Live Activity 端到端可靠性。
- 12/27：全局动态材质与 Mori 一致性、触控/无障碍、多设备和主题、性能和能耗。保持真实粒子、可打断动作和渐进模糊。
- 12/28：隐私、数据最小化、健康权限与拒绝后的功能、在线第三方 AI 明示同意/撤回、离线功能、安全及网络防滥用、模型/API/第三方素材许可。维持独立品牌，不复制未授权的产品名、图标或受保护资产。
- 12/29：上架配置与合规材料。核查 App Store 官方 SDK/Xcode 要求、签名和能力、PrivacyInfo.xcprivacy、required reason API、隐私标签、年龄评级、出口与地区等适用申报、产品信息、支持/隐私链接、真实界面截图和审查说明。官方基准：[App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)、[Submitting](https://developer.apple.com/app-store/submitting/)、[Privacy manifests](https://developer.apple.com/documentation/bundleresources/privacy-manifest-files)、[Membership](https://developer.apple.com/programs/)。
- 12/30–31：冻结最优 RC，严格回归，保留可侧载 IPA 与正式归档配置；不假装已签名或 Apple 已审核。提前收敛，不为赶 deadline 弱化测试。
- 1/1：交付真实已校验 RC、测试证据、具体未验证/阻塞事项和审查准备资料。Apple Developer Program 会员、证书/签名、App Store Connect、必要真实设备验证与平台审核是独立前提，用户过去未确认购买会员。未经用户进一步许可不购买、不提交审核、不公开发布、不合并 main。

## 当前接续检查点 — 2026-12-25 00:02（北京时间）

**此节覆盖下方所有过时的日期、源码状态和设计描述。** 此前夜间交付检查点为 2026-12-25 08:00；已延长总目标至 2027-01-01。不要从旧 #610 或旧版设计倒退。

- 工作分支 `work/mori-life-system`，稳定 `main` 不动。最新**源码和构建**提交 `40c0fb4b629b4bd74bdb377d472a587619e72852`，#647 run `51620474408` 排队；此档案的独立修改不代表新 IPA。待查实际 CI。
- #644 source `ef01fd2090e0a6e514fbc6f9939fe6381fc5e004` run `51616901480` 的 Release iOS/Metal 编译与 Run unit tests 成功，独立 UI 验证仍在运行。artifact `17781112829`；已实际下载校验 IPA 107340908 bytes（SHA-256 `f1bd1ca182b1dd016b40adfbcaaf2a26f46c4d3fe3e145a5f20065f4765eeeeb`），已向用户交付 #644 测试版而非最终版，之后勿重复发同一包。
- 最新 Mori 规格：**由粒子本身组成肉眼观察的实心纯黑球**，不是在粒子层上淡入一个解析圆盘或贴图。36,864 个稳定球壳点与约 2,082 个白眼点，native Metal point primitive，同一 immutable 粒子人口全阶段，眼点参与扩散、思考、聚拢；禁止恢复 isCore/stationarySurface/surfaceBatch/旧PNG。源码覆盖和独立单测已过，真机观感、粒子密度、帧率仍需验收。
- 专注：保留原单一主题色进度圈，仅移除额外描线及开始/结束装饰线。输入焦点反馈改为 Google Material 式单色，禁止旧彩虹轮廓。
- 左滑：任务必须保留完成、编辑、高亮红删除图标，历史仅删除；二次确认；按钮高度随真实胶囊。用真实几何 Path.union 合并卡片、拉丝颈部与动作圆角轮廓，拖动期间单一实时玻璃材质、完全展开时分离。不是贴图、简单渐变或不连贯的按钮，保留即时反向、无障碍和手势互斥。#613 的 AX frame 超出实际显示范围断言已有代码修复，新的真实 UI 测试尚待查。
- 滚动渐进模糊：参考 iOS26/StressWatch 实机图，主四页面、单日详情应在固定清晰控件后真实滚动，由独立 native material frost 叠加，不能 alpha mask 截断内容。#647 同一逻辑扩展到 Mori 对话，动态测量顶部 hero/底部 composer，键盘 safe area 不忽略；吸入健康卡片时关闭霜化以不遮挡轨迹。
- 洞察右侧时间详情：使用实际可见日期控件 AnchorPreference 及 native glass 实时几何展开缩回；单一稳定背景，不放大日期字、不使用整页 zoom 快照；返回可实时右滑预览并取消。
- 用户明确：对体积没有硬限制，重质量、真实动态材质和原生渲染，拒绝贴图和无用资源填充。保留离线模型的实际功能；不盲目追大包。不要再录模拟器视频，保留单测、自动 UI 测试、静态诊断与 IPA 校验。区分源码、编译、单测、UI、真机验收。
- 下一步：检查 #644 的实际 UI job 与 #647 的同源编译/单测/UI，定位真实失败日志，保持原测试强度；检查键盘/健康卡吸入、左滑动作范围和洞察源位置。免费 Sideloadly 签名下 App Group 缺失无法保证真实 widget 共享数据，不可承诺平台限制已解决。原任务聊天恢复可发送后先确认没有重复执行者与同一开发分支的写入冲突。

## 1. 最高优先级规则

- 所有开发、修复和文档更新只允许提交到 `work/mori-life-system`。
- 不修改 `main`，不擅自合并，不强推，不删除分支。
- 用户不写代码；需要主动检查实际源码、编译日志和 Actions 状态，不把工作转嫁给用户。
- 严格区分：源码已修改 / 已提交 / CI 编译成功 / 单元测试通过 / IPA 已打包 / 真机已验证。没有证据不得标记完成。
- 保留现有功能、液态玻璃材质、转场和交互；修复局部问题时避免重写无关模块。
- 不伪造 IPA、构建状态、真机截图、性能结果或下载路径。
- 每次代码提交后核对对应 Actions run；失败时先读完整错误日志、定位并修复，再构建。
- 真实设备体验（触控、键盘、动态岛、HealthKit授权、Widget跨进程同步、动画观感）不能由 CI 代替。

## 2. 产品与视觉约束

- 产品为 FocusClock / 知序，目标是专注计时、任务管理、效率洞察和 Mori AI 伴侣。
- 主导航为四个 Dock 标签，包含设置；避免重复入口。
- 全局视觉采用克制、清晰的 Apple 风格 Liquid Glass；转场强调共享元素连续性和“从哪里来、回哪里去”。
- Mori 当前最新明确方向：**一个纯黑球体、白色眼睛、Grok Bot 式粒子机器人**。持续自然运动；思考时粒子化/形成思考状态；进入 Mori 页面也使用流畅粒子共享元素转场。
- 不要重新引入旧版奶油白叶片小精灵、旧 PNG 角色、多肢体、多球体或复杂装饰。较早文档中关于叶片、披叶、胸前星形和旧插画运行时的描述已过时，除非用户重新明确要求。
- 用户要求的 Mori 页面草图布局：顶部居中粒子球；中部独立的 2×2 健康卡片（健康状态、心率、睡眠时长、HRV）；底部悬浮输入栏与发送按钮。对话中 Mori 留在上方，用户消息靠右、Mori 回复靠左。思考态需清晰，并可取消。
- 用户要求发送问题前，四张健康卡片依次被 Mori 中心黑洞吸入；吸入完成后才进入 AI 思考。不是简单缩小淡出，而是要有明显的拉扯、弯曲、压缩、旋转和粒子卷入效果。
- Mori 纯黑球体，不要蓝色/青色外发光；如有黑洞吸积环，视觉以黑、白、灰为主。
- 用户不接受用演示图冒充真实 App 截图。

## 3. 当前代码与构建基线

### 已核实的 GitHub 状态

- 分支 HEAD 在核对时为 `df8d6dda400b74c58783c372c4e8a6261f4a3643`。
- 对应 Actions Build Unsigned IPA #483，run ID `51325273521`。
- #483 状态：`completed / failure`。不是 queued。
- job ID：`158558438270`。
- 步骤：检出、安装 XcodeGen、输入校验、生成 Xcode 项目均成功；`Build Unsigned App` 失败；单元测试、IPA打包、Artifact上传均 skipped。
- 日志中的首个明确编译错误：`FocusTask.swift:548:37`，Swift 编译器无法在合理时间内完成该表达式的类型检查（“unable to type-check this expression in reasonable time”）。
- `MoriParticles.metal` 第180、181行有未使用变量 `depthGlow`、`verticalTint` 警告；不是当前导致失败的首个错误。
- 因 #483 编译失败，当前提交没有对应 IPA；不得把旧 run 的 IPA 当作当前版本。
- #482 run `51324958242`（commit `ca82085348cb6555daae939f9fe905e691692be2`）当时为 queued；后续每次接续都要重新查状态，不能沿用旧状态。
- #483 的链接：https://github.com/sleepy177/FocusClock/actions/runs/51325273521
- 档案提交只修改 `Docs/PROJECT-CONTEXT.md`；workflow 对 Markdown / Docs 路径设置了 `paths-ignore`，因此该文档提交不会自动触发 IPA 构建。

### 最近实现变更（源码层面；尚不能等同于已验收）

- Mori 粒子球：纯黑外观、眼睛与连续粒子运动；有眨眼、视线、思考/响应状态和形变等行为。
- Mori 对话输入：已调整底部 safe area、悬浮 composer、输入变化后的滚动定位；真机键盘上移和多行输入体验仍需验收。
- Mori AI 请求：`MoriAIService.swift` 对配置 endpoint 发起 HTTPS `/chat` 请求；当前是否能在实际安装版本正常发消息，仍需真机验证。
- 健康卡片：源码中有独立卡片和 2×2 布局改动，但完整草图页面布局尚未完成/验收；之前文档中的“按可用指标自适应列数”等旧描述可能与最新草图要求冲突，以用户最新要求为准。
- 健康卡片吸入：最近提交加入黑色中心、灰白吸积环及 Canvas 粒子向中心螺旋汇聚；卡片错峰移动、旋转、3D扭曲、压缩、模糊和消失。该版本因其他 Swift 文件编译错误未能完成 CI，动画效果尚未通过编译或真机验收。
- 任务行左滑：已有自定义跟手滑动、拉丝高光、完成/编辑/删除等方向的修改；需要核对当前源码实现是否完整，随后做手势冲突、删除尺寸、红色对比度和动画验收。
- 小组件、Live Activity、HealthKit、Insights、任务编辑和历史记录均有大量实现；不能因代码存在就视为跨进程同步或真机功能已验证。

## 4. 立即待办（按顺序）

1. **修复当前 CI 编译失败**：打开 `FocusTask.swift` 第548行附近的完整表达式，拆分局部变量/子表达式，避免仅凭猜测修改。确认编译器报错消失。
2. 检查同一提交的完整构建日志；重新触发最新工作分支构建，确认 Build、单元测试、IPA 打包和 Artifact 上传逐项成功。
3. 完成 Mori 草图页面结构：顶部单球、中部四张独立卡片、底部 composer；对话态布局不能丢失卡片或让 Mori 消失。
4. 验证卡片黑洞吸入动画：四卡片依次吸入、明显空间扭曲与粒子卷入、完成后才发起 AI 请求；确保球体/黑洞层级和卡片中心坐标正确。
5. 验证 Mori 对话链路：真实请求、成功回复、失败提示、重试、取消、键盘避让、滚动到底部。
6. 复核任务页面：左滑不会误触导航/进入专注页；按钮尺寸与胶囊高度匹配；删除红色清晰；拉丝边缘连续；编辑更新原任务而非重复创建。
7. 逐项检查 Widgets / Live Activity 与 App 内计时是否真正同步；特别验证冷启动、后台/前台、暂停/继续/结束。
8. 完成 CI 后再由用户在 iPhone 安装 IPA，进行真机验收；收集实际截图/反馈，修复后再次构建。

## 5. 关键源码入口

- `ContentView.swift`：主界面、Insights、Mori页面及大量视图逻辑（文件较大，修改前先定位具体结构）。
- `MoriParticleView.swift`：Mori 原生粒子视图。
- `MoriParticles.metal`：Metal 粒子渲染与 shader。
- `MoriAIService.swift`：Mori AI 网络请求。
- `MoriLifeSystem.swift`：Mori状态/行为逻辑。
- `FocusTask.swift`：任务界面与编辑组件；当前编译错误位于约第548行。
- `FocusWidgetIntents.swift`、`FocusWidgetSnapshot.swift`、`FocusHomeWidget.swift`、`FocusTodayWidget.swift`：Widget命令与快照。
- `FocusLiveActivityWidget.swift`、`FocusActivityAttributes.swift`：Live Activity。
- `worker/`：Mori AI Worker。
- `Tests/`：单元测试。
- `.github/workflows/build.yml`：CI 构建流程。
- `Docs/Interface-QA.md`、`Docs/Mori-Implementation-Status.md`、`Docs/Mori-Life-System.md`：已有专题文档；部分内容较早，可能与最新纯黑球方向冲突。接续时应同步修正过时描述，不能盲目照搬。

## 6. 新聊天接续指令

开始时：
1. 读取本文件。
2. 查询 `work/mori-life-system` 当前 HEAD 和最近 Actions runs。
3. 读取失败 run 的 job 日志（如果有失败）。
4. 对照源码确认本文件记录仍准确。
5. 先处理“立即待办”中的最高优先级事项。

完成工作后：
- 更新本文件中的 HEAD、run ID、构建结果、实际修改内容和未完成事项。
- 只把有日志/测试/真机证据的事项标记为通过。
- 保留历史失败原因，直到有后续成功构建明确覆盖。


## Continuation update — 2026-12-23 20:30 local

This update supersedes stale implementation notes above wherever they conflict with the latest source and the user's current visual requirements.

- Latest code commit at this update: `c4bf7671a5372d46d390e323d0e0a8ebd77e7f02`; subsequent commits `348eddaa`, `c16c92d` and `ad35061` update only project handoff/QA documentation. Stable `main` remains untouched.
- Build run #485 (`51329966185`, commit `d0f056ed91bdb70208a1b75171dcffe4a2256b6c`) has passed checkout, XcodeGen installation, input validation and project generation; the Release iPhoneOS compile is in progress. Run #486 (`51331946312`, commit `c4bf7671a5372d46d390e323d0e0a8ebd77e7f02`) is queued. No IPA is available yet.
- Latest task-row change: task swipe reveal now exposes only the delete action; the previous complete/edit actions were removed. Horizontal intent ratio is aligned to 1.75, matching the history row. Commit: `c4bf7671a5372d46d390e323d0e0a8ebd77e7f02`.
- Mori current runtime is a single pure-black ball with two white pill eyes. `MoriOrbView` is the resting/idle ball. `MoriParticleView` is the native Metal renderer used for thinking and for the full-screen open/close particle transition. Do not reintroduce leaf, cape, star, secondary objects, blue/teal body tint, or the old PNG mascot.
- Important implementation gap: the current Metal particle positions use procedural sinusoidal deformation and state-dependent swirl. They are not yet a port of the spring-driven SDF/outline animation model in the MIT-licensed reference `ThePeeps191/grok-bot-characters`. The reference is a behavior/design study; do not embed its web/SVG runtime in the native iOS app.
- Mori detail source currently contains four 2×2 health cards, a permission explanation when access has not been granted, and a bottom safe-area-inset composer with a 1–3 line TextField. The four cards are stacked and then sucked into the central black-hole effect before `onSubmitConversation` starts the AI request. Keyboard placement, visual hierarchy, card timing and full-screen transitions still require physical-device QA.
- `Mori-Implementation-Status.md` and older QA prose contain historical descriptions of the former leaf/cape/star character; those descriptions are not current specifications.


## Latest continuation — 2026-12-23 20:40 local

- Latest code commit: `1a4322ec2033bf1078b881b9770f41c822f11aff`. It makes the Mori health-card send sequence cancellable on view dismissal, disables repeated sends during stacking/absorption, and only invokes the AI submit callback after suction completes.
- Task swipe delete-only change remains at code commit `c4bf7671a5372d46d390e323d0e0a8ebd77e7f02`.
- #485 (`51329966185`) and #486 (`51331946312`) have both passed the Release iPhoneOS build step and are still running simulator unit tests. #487 (`51332546354`) validates the latest cancellable-chat change and is queued.
- No IPA has been packaged or uploaded yet. The #485/#486 artifacts, if produced, are not the latest code commit; final delivery must use a successful run for `1a4322e` or a later code commit.


## Source and CI update — 2026-12-23

- Latest code commit: `dc1f225dbb974cae9508814b450fdf7bb32772e7`.
- `089ac82` aligned idle and particle eyes to the Grok Bot upper-right placement and removed unreachable accent-particle branches. The renderer is one body plus two eyes.
- `dc1f225` ports the reference damped spring response (`k=170`, `d=18`) into deterministic gaze target transitions and subtle body-scale motion. It uses a fixed cadence, not a random action scheduler.
- #485 (`51329966185`) and #486 (`51331946312`) completed successfully, including Release build, simulator tests, IPA packaging and artifact upload. #486's artifact is for the earlier task-swipe commit `c4bf767`, not current code.
- #487 (`51332546354`), #488 (`51332904435`) and #489 (`51333372163`) are queued for the successive Mori send, particle-eye and spring-gaze changes. No IPA for `dc1f225` has been produced yet.
- Stable `main` remains at `41c4adc` and has not been modified.


## Latest source update — 2026-12-23

- Latest code commit: `d0fc6d7ecc42c33854ab235a28eff1396d66c353`.
- HealthKit UI no longer claims "Connected" merely because the authorization request completed. If no readable samples exist, the four cards remain visible with unavailable values and explain that HealthKit does not disclose whether read access was denied; the retry control refreshes data without pretending to re-prompt.
- `Design/Mori/README.md` and `Docs/Mori-Life-System.md` have been rewritten to make the single pure-black sphere/two-white-eyes direction authoritative and mark former illustrated assets as historical only.
- CI: #485 and #486 succeeded; #486's artifact is an intermediate build for `c4bf767`. #487 is testing the cancellable chat sequence. #488, #489 and #490 are queued for particle-eye, spring-gaze and HealthKit UI changes. No artifact for `d0fc6d7` exists yet.
- Stable `main` remains unchanged.


## Final implementation batch — 2026-12-23

- Latest code commit: `3f160595a9ae94f28c03e0601a52687a3b5b04c8`.
- Task swipe reveal is delete-only; destructive Liquid Glass tint is now stronger on iOS 26 (0.34 opacity versus 0.16 for ordinary tinted surfaces). Delete key remains a square matching the measured row-pill height and is absent until swipe reveal.
- Mori: single pure-black sphere/two white eyes; resting gaze uses the Grok Bot damped spring constants k=170/d=18; particle renderer has matching eye placement and no unused accent particle branch.
- Mori chat: card stack/suction sequence is single-flight and cancellable on dismissal; AI submission happens after suction completes.
- HealthKit: permission copy explains data scope, refresh triggers, local-only handling and the features unavailable without access. No-data state does not claim "Connected"; HealthKit read-denial ambiguity is explained. Reads are single-flight and invalidated on clear.
- Build queue: #487 (`51332546354`) succeeded. #488–#492 were queued under the old per-commit concurrency groups. #493 (`51334846385`) is the latest code build and is pending. The workflow now uses a branch-level concurrency group: active validation is preserved, newer pending builds replace older pending builds.
- No IPA for `3f16059` has been produced yet. Stable `main` remains unchanged.


## Latest handoff correction — 2026-12-23

- Latest code HEAD: `750323fa353f70ea94dc02d990c00884ea0e8a76`.
- The latest task-row commit restores **complete, edit, and delete** actions to the task swipe rail. Preserve this newest source behavior. It does not restore long-press editing. Completed task rows omit the complete action; edit and delete remain.
- Task swipe uses horizontal intent ratio 1.35 because its content contains a nested task-selection button; this is deliberately more tolerant of diagonal horizontal drags. History rows remain delete-only.
- Delete surface remains square and matches measured pill height/width. iOS 26 destructive Liquid Glass tint is 0.34 opacity; other tinted surfaces retain 0.16.
- Mori's obsolete `adjustCape` action is now `settle`; custom Codable decoding migrates previously saved `adjustCape` state to `settle`. A unit test covers the migration.
- #487 succeeded. The latest code build for `750323f` is run #496 (`51335591526`), currently pending. Earlier queued builds are historical and not final delivery. No IPA for this HEAD has been produced.
- Stable `main` remains untouched.


## Latest visual validation batch — 2026-12-23

- Latest code commit: `a05e4f70a3a0b27a1cbe87b4fb1630a6e7bc5e16`.
- Pure-black Mori remains one sphere with two white eyes. A hairline white rim appears only in dark mode; Metal particles use a near-black silhouette rim so the body does not disappear against a dark system background.
- Lock Screen Live Activity now sets the ActivityKit container background to clear so its internal native GlassEffect surface can render; older systems retain the material fallback. This needs iOS 26 device confirmation.
- The task swipe rail follows the latest user commit: active tasks expose complete/edit/delete; completed tasks expose edit/delete; no long-press editing. Task rows use horizontal intent ratio 1.35; history remains delete-only. Delete dimensions match the measured pill and destructive glass tint is 0.34.
- HealthKit permission copy and single-flight reads are in place. Mori chat card absorption is cancellable. The legacy `adjustCape` action migrates to `settle`.
- CI: #487 succeeded. #488 and #489 were cancelled before a build result. #490 (`51333858127`), #491 (`51334565387`) and #492 (`51334649908`) remain queued under the earlier per-commit concurrency groups. #493–#496 were coalesced/cancelled after the branch-level concurrency change. Latest #497 (`51336278185`) is pending for this code commit. No latest IPA exists yet.
- `main` remains untouched.


## Latest swipe-rail correction — 2026-12-23

- Latest code commit: `63556175b387bccb431718b9fd77330f9d7b5004`.
- The task card now clamps horizontal over-drag to the exact action-rail reveal width. Previously the card could slide past the rail and cover/cut the delete button. The brushed streak and subtle scale response remain.
- Current task swipe actions follow the latest branch commit: active = complete/edit/delete; completed = edit/delete; no long-press edit. History = delete-only. Task horizontal intent ratio = 1.35.
- Latest build #498 (`51336621324`) is pending for this source. #497 was replaced by #498. #490/#491/#492 remain queued under older per-commit concurrency groups. No latest IPA yet.


## Latest contrast and theme pass — 2026-12-23

- Latest code commit: `96f31aa506e2298ea8b8d45b5a0764c507330930`.
- Added shared `FocusColorContrast.swift` to app and widget targets. Solid fills choose black/white by relative luminance; accent text is retained only when it reaches 4.5:1 against the current system surface; Liquid Glass surfaces use adaptive primary text.
- Applied to the focus primary/end controls, Mori send and Health permission buttons, readiness badge/actions, duration Done, task creation icon, settings Save, swipe delete icon, chart labels, widget controls, and Live Activity status accents.
- Static scan across 18 Swift files found no remaining direct white foreground styles or raw accent/tint foreground styles in the reviewed app/widget surfaces.
- CI: #487 is the last successful package run for an older commit. #498 (`6355617`) and #501 (`96f31aa`) are pending; #499/#500 were cancelled by subsequent pushes. No IPA for current code exists.
- Build concurrency is branch-scoped, but two pending runs remain in the current runner queue; do not assume every old pending run is automatically coalesced.
- Stable `main` remains unchanged. Light/dark device visual QA remains outstanding.


## Build queue recovery — 2026-12-23

- Workflow commit: `c58404f853889a3f5c5105ce66e7eca547128396`; concurrency group moved from `focusclock-v2` to a fresh branch-scoped `focusclock-v3` lane to bypass stale pending v2 runs.
- Latest build #502 (`51339194793`) is queued on `macos-latest` for the current branch head. It includes code through `96f31aa` plus the workflow-only lane change.
- Old v2 runs #498 and #501 remain pending; they have no jobs and are not the delivery candidate. Latest run #502 is the candidate to validate and package.
- No IPA for the current source exists until #502 completes Build, Unit Tests, Package IPA, and artifact upload successfully.


## Latest gesture-arbitration correction — 2026-12-23

- Latest code commit: `cd703cd6e04a5318a2e2a5ab36a5658a119a47d6`.
- `LiquidSwipeDeleteRow` now attaches its horizontal drag recognizer with `.simultaneousGesture`, so vertical drags remain available to the parent `ScrollView`, including when a finger starts on a task/history pill.
- Horizontal swipe still uses task-row intent ratio 1.35 and the exact-width clamp that prevents the capsule from covering the action rail.
- CI #502 (`51339194793`) is queued; #503 (`51339540678`) is pending in the v3 branch lane and includes this latest gesture change. No IPA for the current code yet.


## Latest history gesture arbitration — 2026-12-23

- Latest code commit: `6a1ba2a70e1f48bd21599e6dc8fcbcd2f18fbdf7`.
- The root-level horizontal tab-switch gesture is now disabled on both Tasks and Timeline/History, in addition to Readiness. This prevents row swipe-to-delete gestures from falling through into tab navigation.
- The row drag is simultaneous with the parent scroll view; horizontal intent reveals the row action rail, vertical intent remains available to the scroll view.
- CI #502 (`51339194793`) remains queued; #504 (`51340520951`) is the latest pending run and includes the tab-gesture exclusion. #503 was replaced. No IPA for the current code yet.


## Latest contrast sweep — 2026-12-23

- Latest code commit: `2b7e4adefb94312a5ae32c3d4295a334c0a80e63`.
- The remaining fixed red foregrounds were removed from AI-consent revocation and both widget End icons; they now use the shared contrast-aware foreground helpers.
- Static review across the app/widget Swift sources found no direct fixed white, black, or red foreground declarations, and no unprocessed accent/tint foregrounds in the reviewed surfaces.
- Latest build #505 (`51341065406`) is pending; #502 (`51339194793`) is queued ahead of it in the v3 branch lane. No IPA for this code commit yet.


## Mori effect source completion pass — 2026-12-23

- Idle remains the flat black sphere. Thinking now separates native Metal body particles on a damped spring, drives continuous orbital flow, and keeps both eyes face-locked; the response phase reverses the spring and gathers the field before returning to the sphere.
- Full-screen particle expansion uses a wider per-particle diffusion/curl path. The fragment shader preserves the near-black silhouette edge color so the particle shell remains visible on dark surfaces.
- The floating chat composer remains pinned through a bottom safe-area inset. Its data-handling note hides only while the keyboard is active so the user's multiline draft has more room.
- The four health cards retain their staggered stack → black-hole suction sequence, and the AI request starts after absorption. No IPA has been packaged for this source pass yet. Builds are gated by the final [build-ipa] marker or manual dispatch.
- main remains untouched.


## Final response spring and clean build lane — 2026-12-23

- The response pulse now decays to zero with the same damped spring as the particle reassembly, so the Metal field reaches the resting sphere silhouette before the SwiftUI handoff.
- The final IPA run uses a fresh concurrency lane to avoid waiting behind stale queued validation runs from earlier source commits. Older runs are not delivery candidates.


## Regression pass — 2026-12-24 (Asia/Shanghai)

- Keep the latest user requirements authoritative: four Dock tabs; no daily pie chart or redundant daily-session summary; task row swipe exposes icon-only complete/edit/delete (completed rows omit complete), history delete-only, no long-press edit, high-contrast red delete and visible second confirmation; vertical scrolling and horizontal row actions must not trigger tab navigation.
- Mori remains one native Metal black orb with two white eyes. The full-screen transition interpolates in the MTKView frame clock, not just SwiftUI target values; reopening and closing track measured orb positions. The detail uses one mounted hero above a single scroll viewport with four permission-aware health cards and a bottom safe-area composer. Sends dismiss the keyboard, scroll back to cards, animate stack and staggered shader suction to measured orb center, then request AI. Health metrics remain local and are not included in the AI request. Long historical AI messages are bounded to the Worker's UTF-16 and encoded byte limits without altering the new user draft.
- The widget queue changes already present on the branch were preserved; history deletion refreshes the shared snapshot. Free signing may not grant App Group / HealthKit entitlements; physical-device verification is required.
- Added regression tests for Metal transition progression and interruption, Worker payload length/emoji/byte limits, and source preflight guards preventing these regressions. The local Linux source-preflight checks pass (46 matching Swift/Metal uniforms). This is not an Xcode compilation or real-device test; the build marker triggers the final Release IPA and separate XCTest jobs. Verify the exact corresponding commit and artifact before delivery. Stable main unchanged.

- Follow-up source inspection: the stitchable card distortion now receives its measured size argument as required by the Metal function. Live Activities are resolved from ActivityKit at each update rather than cached across widget actions. Widget finishes immediately update today's completed duration, reset at midnight, and keep the frozen event separately for durable history reconciliation. The idle start widget displays the next session duration and schedules an expiry entry. These changes require the corresponding new build and an actual device test.

## 2026-12-24 — 31.56-second true-device video regression
User permits IPA/application up to 1 GB for fidelity, not padding. Original single black sphere with two white eyes only; no legacy mascot, no proprietary asset copy; native SwiftUI + Metal. Record at 2.5/5.0s: task cards leave the row, clipped content and disconnected action geometry; 8.4–9.2s: blank screen due to detail background above transition renderer; 10–15s: close button overlaps status bar, blurred cards are featureless blocks, composer covers history; 17.5s: sparse disconnected return field; 22.5s: composer leaves a gap and obscures chat; 25–30s: clipped insights histogram, record row overflows its card, header clips Mori.
Changes: vendor actual MIT Libraries.dev DistortionWavesKit (native SwiftUI and three Metal shaders, pinned source tree and bundled LICENSE); shared WaveFront radial mask and live full-screen Metal overlay, safe-area-aware detail, persistent prepared renderer, black orb core in same particle draw, smooth white eyes drawn last; independent keyboard-aware sibling composer; compact real health metrics with only values blurred before access; rasterizable stack/absorption cards; explicit task request opens native task editor only on user tap. Sweeping row layout keeps content inside its width, matched height action keys and native glass merge, monotonic interruptible settle motion. Header and Dock reserve layout space, all 12 monthly hour bins fit. Retain all widget/Live Activity/timing and existing AI limits/tests. Real-device revalidation required, especially glass behavior, keyboard, wave quality, health entitlements and widget sync. Do not claim visual parity without testing.


## Overnight widget midnight reconciliation — 2026-12-24 (Asia/Shanghai)
- Preserve actual natural countdown expiry separately from the snapshot's update timestamp. If an expired countdown is reconciled after midnight, history uses the expiry day and the Today widget excludes the previous day's duration. A subsequent start clears the completion timestamp. Added regression coverage including event encoding and restart; CI/device testing remains pending. Existing per-event queue, UI and Mori animations unchanged.


## Overnight logical timer identity — 2026-12-24 (Asia/Shanghai)
- Widget and app timer snapshots now carry a stable optional session UUID through pause/resume and serialization. A widget finish event uses the same UUID as the app's history record; repeated finishes of the same logical session therefore reconcile to one record, rather than a fresh event UUID per surface. Legacy data remains decodable, with a new UUID for restored active legacy timers. Naturally expired app countdowns also record their deadline rather than foreground time. Added a regression test for two copied snapshots finishing the same session and restarting with a new UUID. This is source-level only until a corresponding build and tests run; device cross-process synchronization still needs physical testing. #589 archive succeeded; XCTest had been cancelled before starting and was retried, so this commit intentionally avoids starting another build while the old test job queues. Next validation must target this new HEAD.


## Overnight synchronized Mori full-screen wave — 2026-12-24 (Asia/Shanghai)
- #589 (`931145f`) now has a successful Release archive, IPA artifact and 82 XCTest passes (rerun of the cancelled test job). The later stable-session-ID changes were source-only and still require their own build.
- The fullscreen Metal bloom previously ran on a fixed 0.92/0.86-second clock while the authored Libraries.dev wave used a separate longer duration. The overlay now passes the same opening and return duration to the Metal frame-clock retargeter, so the orb reaches the destination/source at the wave endpoint instead of settling early. Existing local/idle renderer defaults and reduced-motion behavior remain. New regression test checks the midpoint and endpoint in both directions, and CI preflight requires this plus the logical timer-ID regression. True-device animation, keyboard and cross-process behavior remain unverified.


## Overnight real-app simulator recording — 2026-12-24 (Asia/Shanghai)
- #591 (`19994b1`) completed both Release archive and XCTest successfully. To verify the actual Mori interaction beyond source tests, add a separate native XCUITest scheme and stable accessibility identifiers without altering visual styling. The hosted ARM iPhone simulator will open Insights, tap Mori, show keyboard and check composer position, send a harmless synthetic test message through the existing consent and production AI path, record the card/particle transition, check response, close and reopen. The workflow records the simulator display into an MP4 and uploads it alongside the XCUITest result bundle under the exact source SHA, even if UI verification fails. No personal user data or health permissions are used. This is a real Simulator recording, not physical-device validation; the release archive and unit tests retain their own steps.


## Overnight alternate simulator runner — 2026-12-24 (Asia/Shanghai)
- #592 (`f3bf220`) Release build and IPA succeeded; downloaded and verified Build-Info, archive integrity and matching SHA-256. Its two macos-26 ARM simulator attempts were cancelled after queueing for approximately 15 minutes with no runner ID assigned and no steps started. This is a scheduler problem, not a reproduced source or XCTest failure. Use the official standard Apple Silicon `xcode-27` runner image for the unit/UI test and recording job; preserve the existing proven Intel Release compiler. This also checks UI behavior under the user's intended iOS 27 simulator. Reference: https://github.blog/changelog/2026-10-15-xcode-27-runner-image-generally-available/ . Do not represent this as real-device verification or claim the new runner succeeded until logs confirm it.


## Xcode 27 verification and recording command correction
- #593 compiled the unsigned app and passed all 84 XCTest cases on the official Xcode 27 ARM simulator. Recording failed before UI tests ran because simctl status_bar batteryState accepts `discharging`, not `unplugged`. Correct the option and make cosmetic status bar setup optional so it can never block actual UI verification. No app feature code was changed by this correction.

### 2026-12-24 07:00 CST — actual simulator review (#594)
- #594 (`1f36322`) release build succeeded; 84 unit tests and the actual Mori UI test passed on iOS 27. Recorded app video confirms particle opening and returning, software keyboard-safe composer, synthetic AI consent/send/reply.
- Frame inspection found duplicate orbs at opening handoff, gray oversized suction-card mesh and literal Markdown markers in assistant response. Next revision makes the Metal overlay own the orb immediately, uses stable native frosted material on shader-sampled tiles, clamps inverse pinch sampling and renders inline assistant Markdown with preserved whitespace. These are actual video-based fixes, not yet visually validated until CI passes.
- Physical iPhone signing, widget/Live Activity and visual smoothness still need on-device confirmation.

### 2026-12-24 07:30 CST — #595 second simulator review
- #595 (`0346dfa`) release, 84 unit tests and actual Mori UI test passed. IPA verified against SHA256 and ZIP integrity. Re-recording shows large stretched card polygons no longer dominate suction and the real chat route passes; health cards still appear dark under the masked backdrop, and local thinking cloud hits the renderer's square boundary. Final visual patch resolves adaptive card surfaces before shader sampling, preserving legible labels, and compresses only the local thinking cloud into a circular envelope while leaving full-screen transition field unchanged. Needs new build/recording validation.

### 2026-12-24 — user two-video regression and system swipe reference
- Observed on the real iPhone video: widget changes controls to running but app remains at 25:00 and no island; task rail compresses card/title and narrow controls create visual artifacts; mid-wave field forms a tall oval; reopening long chat hides health metrics; Markdown markers appear in older build and long reply starts midway. Second video is the system swipe-motion reference, not a request to copy a proprietary interface.
- Changes based on current #596 source (f2a2817): native LiveActivityIntent for all three actions; real app process persists and launches timer, recovers foreground Live Activity, explicitly detects App Group container availability rather than reporting a fake running widget. If free signing strips App Group, widget provides real start/pause/stop actions with a clear unavailable-state message and the app uses local storage. Live Activity authorization and actual cross-process state with App Group still require physical-device testing.
- Native task/record row keeps constant-size glass and content, translating intact surface as rail opens, holds stable delete confirmation ID, clears a cancelled vertical gesture, and requires explicit tap for actions. No long press or full-swipe auto-complete. Added actual UI regression for left/right pull and two-step delete.
- Mori: a full-screen mid-wave interval with decorrelated particles and radial contrast, physical-aspect spiral, less idle particle jitter, visible suction warp until late fade, stable stack z-order. Health cards shown first on reopen with latest-messages shortcut; replies scroll to start and remain selectable, Chinese Markdown bullets render natively. Composer draft survives dismissal of unsubmitted messages and keyboard does not trigger repeated forced scroll. NavigationStack transparent background on iOS 26+ removes opaque header seam. Keep one original black orb, native SwiftUI/Metal, no old asset, no main changes.
- Source preflight and visual/unit tests added; do not assert actual visual quality or sideload signing behavior without corresponding build + recording and phone test.

- Follow-up frame review of #596 real simulator: the first frame after tapping the Insights orb is displaced downward by approximately one safe-area inset. Source and target now come from the actual Metal renderer's global/window frame; the full-screen overlay and masks each convert that frame exactly once relative to their own viewport. This avoids named coordinate spaces crossing NavigationStack hosting boundaries. Added safe-area conversion regression. #597 compiled and its exact unsigned IPA passed archive integrity and SHA verification; new coordinate correction needs its own corresponding build and actual simulator review.


### 2026-12-24 — Mori visual fidelity and reading mode (new user references)
- Authoritative user instruction: Mori's body is **pure black (#000)**, a single smooth moving orb with two white capsule eyes, no gray rim, silver highlights, grain, texture, old PNG, accessories, or extra mascot. Particles are the mechanism for positional exchange, full-screen entrance/return, active suction and thinking, never the resting skin. The MetalForge Umbra curious preview was inspected live; its simple body, paired eyes and subtle leaning/gaze/blink were used as movement inspiration. Its proprietary download/assets were not copied. Do not modify the original native MoriLifeSystem engine or main.
- Two supplied video references: https://xhslink.com/o/8pUBo2TwX1F (reading: make input yield space); https://xhslink.com/o/78dPZMg8SJA (AI loading: orderly moving paths). The original implementation uses a shared Metal analytic silhouette and two analytic capsules, a sparse deterministic set of interleaved orbital particle routes for actual thinking, continuous spring reassembly and the existing measured full-screen wave. The same rig handles health-card suction without a separate Canvas black-hole layer. No invented backend work phases. Dark mode raises surrounding background contrast, never recolors Mori.
- The composer remains a real keyboard-safe sibling; a small tap/swipe handle collapses it to reading mode and restores the same draft; iOS 18+ real user scroll geometry also collapses on advancing and expands on reverse. Programmatic scroll-to-reply and focused/busy states cannot hide it. iOS 17 retains the explicit handle. Existing AI disclosure and consent gates remain, with health data local.
- Correct the hosted widget intent XCTest race: the real foreground app is permitted to consume the sync or completion queue while an ActivityKit request awaits; validate pending values if present, always validate persisted start/pause/resume/finish and stable running session IDs. Independent queue tests still require exactly-once consumption and durable event IDs. No widget implementation changes in this visual revision.
- New reading-mode and shader static regression contracts, actual simulator UI assertions for hiding/restoring composer, existing keyboard/consent/send/close/reopen path. Build and recorded simulator video must match this exact commit; source preflight alone is not proof of Metal compilation, visual fidelity, free-signing or physical-device behavior. Package budget <= 1 GB for useful assets only, never artificial padding.

### 2026-12-24 — user-requested tap-origin animated border beam (next development handoff)
- User explicitly identified the Libraries.dev “Animated border beam component” reference: https://libraries.dev/beam . The native iOS 17+ implementation is documented at https://github.com/Jakubantalik/Libraries.dev/blob/main/packages/border-beam/ports/ios/BorderBeamKit/README.md ; Swift API at https://github.com/Jakubantalik/Libraries.dev/blob/main/packages/border-beam/ports/ios/BorderBeamKit/Sources/BorderBeamKit/BorderBeam.swift . The upstream license is MIT; retain its notice if copying code. The stock rotating/pulsing effect has no tap-origin parameter; simply toggling it on focus does not satisfy this requirement.
- On every tap within the Mori composer, including when the field is already focused, begin colored light at the actual touch location projected onto the capsule perimeter. Sweep both directions along the perimeter until full coverage, then fade away. No persistent rainbow outline. Keep the existing multiline field, keyboard-safe floating capsule, liquid glass, send and reading mode; capture the location without interfering with caret placement/gestures, keep the overlay noninteractive. Use native SwiftUI/Metal without WebView. Store a normalized perimeter position so the effect follows layout changes, and respect Reduce Motion with brief static emphasis. Color belongs to the UI boundary, not Mori's pure-black body.
- Acceptance: record real app frames from the exact build; use two widely separated taps, one while focused, showing different first-light origins, bidirectional sweep, complete perimeter coverage and fade, with editing/send/keyboard still functioning. Separate a local composer/beam visual smoke case from the live backend reply test so service latency cannot obscure this new visual check. Preserve XCTest diagnostics and attempted video if recording fails.
- #599 (`5daf678`) release build and standalone unit test step succeeded, but the combined simulator recording job was cancelled and its recording step marked failed; no matching video artifact is available. See https://github.com/sleepy177/FocusClock/actions/runs/51476759059/job/159079226685 . The precise failure cause remains unverified. The #596 recording validates only #596, not #599. This documentation-only handoff does not implement the beam or create a new IPA; no change to main.

### 2026-12-24 — app-wide motion integration, native source revision
- Reference selection: Libraries.dev border beam, wave, liquid fusion and original black-sphere particle motion. No decorative liquid metal surface, sensor-driven magnetic effect, new permissions, imported proprietary characters, WebView, old Mori PNG, or always-on rainbow. Original native adaptations; retain the vendored DistortionWavesKit MIT notice.
- Shared FocusInteractionMotion: tap-location projection and two-way perimeter reveal, full coverage, fade to the original glass border, retrigger while editing. Mori composer, task title/category, settings motto and endpoint; timer uses only the chosen accent. Preserve simultaneous editing interaction and reduced-motion static feedback.
- One frame-clock tab-reveal coordinator freezes the current composition when interrupted, exposes the destination with a vendor wave front starting from the selected Dock slot center (not a literal screen touch measurement), subtracts newly revealed regions from older layers, and keeps a common background. No page-wide opacity swap. Disable this reveal for Reduce Motion or nested navigation. Real native zoom for iOS 18+ insight day/week/month source cells and task creation; on iOS 17 or Reduce Motion preserve native navigation without custom zoom.
- Task and history swipe: maintain existing action and gesture arbitration; add a concave fusion neck on the frosted-material fallback only, preserve native glass container on supported systems. Mori health-card absorption uses the actual thinking phase and unfolds at reply/error/cancellation. Keep Mori black; no independent black-hole overlay. Warm the travelling/destination/source Metal renderers and wait for GPU completion before ownership handoff, with bounded timeout to avoid trapping navigation if drawable unavailable.
- New unit tests cover rounded beam geometry, tap projection, timeline coverage, retarget continuity and device-size wave endpoints. New isolated simulator UI case tests real app task creation, Dock, two composer taps, typing, close/reopen and reading mode without contacting AI. Separate recording from backend/task swipe test; upload local recording and diagnostics independently. Source checks are not proof of appearance or device performance; matching CI/Xcode and actual recording evidence remain required. Main unchanged.

### Full-capacity native build (after #600)
- Target is approximately 100 MB IPA, not a minimum byte-padding exercise. Bundle two BAAI BGE-small v1.5 encoders (MIT, SHA-256 checked pinned snapshots, Core ML FP16); build refuses incomplete model assets. Measure final compressed IPA, not uncompressed model size. No runtime model download.
- Optional on-device Mori suggestions for Chinese/English focus, task planning, breaks and reviews. This is semantic classification + deterministic, record-aware advice, not a local general-purpose generative model. Seven-day aggregate focus history, interruptions and pending task count only; not health data or task titles. Cloud remains explicitly opt-in and local messages must never enter cloud payloads, even after switching modes. Unsupported questions abstain.
- Preserve black Mori sphere, eyes, deterministic particle motion, native Metal wave, keyboard-safe composer, reading collapse, shared element transitions, and widget/timer contracts. Add touch-origin glass reflection on primary controls and entry surfaces, without replacing the existing edge beam.
- Repair swipe-delete confirmation: first tap arms; confirmation persists within open rail until second tap, another swipe, row closure or background. QA explicitly waits beyond the former timeout.
- CI: actual two-language Core ML inference, offline simulator conversation, existing 96+ tests, online chat and swipe regression tests. All results and IPA size must be verified before claiming delivery.

### #602 renderer review
- Actual #600 MP4 showed duplicated mid-transition frames and a dense central cloud rather than full-screen movement. Keep the exact black sphere and two eye shapes, but render only the three analytic surface instances at rest; retain stable seeds for ~8.5k transition particles and ~512 thinking route points. Native-pixel local sphere and bounded full-screen drawable.
- Wider full-displacement interval and low-discrepancy sites cover every region; coverage distribution test and slow-drawable traversal guard added. Frame-clock cap prevents a severely delayed frame from skipping the midpoint; a completed Metal endpoint frame normally controls handoff, with the bounded fallback retained. Do not claim visual smoothness until new simulator footage is reviewed.

### #602 validation follow-up (2026-12-24)
- #602 IPA succeeded; hosted ARM unit tests ran 102 cases with two failures: actual bilingual model inference returned `outside` for known distraction examples. Isolated Intel QA instead reported `invalidOutput`. No matching UI recording was produced because the unit test step failed before visual testing. #600's local visual test and live Mori dialogue passed; its task-deletion UI regression failed. #601 preserves deletion confirmation across the open swipe rail and adds touch-origin glass reflection on main controls. Retain these effects, do not claim verified in later IPA without actual evidence.
- Correct a plausible FP16 BERT export numerical bug without weakening intent tests: retain pinned model weights and use finite -10000 additive padding mask in eager BERT export (prevents conversion of float32 minimum to infinity and possible 0×infinity). Trace using a representative padded question and independently compare another sequence's traced/eager embedding. Validate on actual Core ML runtime before claiming fixed. Keep the standalone unit-test result failing if red, but let independent UI build/recording execute after a successful project generation to capture actual visual evidence even when an unrelated unit test fails. This is not a substitute for full green validation.


### 2026-12-24 — user-directed continuation: proactive but optional rhythm support
- #604 (84f5266, run 51519808696): pinned FP16 model conversion and hosted ARM unit-test step completed successfully; release archive and simulator recording were still running when this batch was prepared. Do not infer final release or visual pass from the unit step.
- Add a user-controlled, one-time shorter timer suggestion only for at least four comparable countdown records in seven days, with at least half (and at least two) ending substantially early. Disregard unknown legacy outcomes, accidental starts, old/future data, stopwatch sessions and dissimilar planned durations; selected tasks need their own evidence. Use a bounded lower-median interrupted duration. No HealthKit access, cloud request, new permissions or new data collection. Disable suggestions in quiet mode or when autonomous behavior is disabled. Keep the regular timer start and plan unchanged unless the user taps the optional suggestion.
- The selected one-time duration changes the real timer and widget snapshot, not the saved duration or task estimate. Preserve the original plan in an optional backward-compatible snapshot field, queue the actual finished event before restoring the live idle plan, and preserve logical completion identity across a potential command replay. New unit/recorded UI tests cover this flow with synthetic history.
- Core ML model prediction now checks output dimensions and finite norm, and retries a failed accelerated inference once on the identical CPU-only model, never on a cloud service. Existing intent tests and local-only message protection remain intact. Device accelerator behavior still requires a real iPhone test.
- No proprietary asset copy, no main change. Existing Metal transitions, glass, reading mode, swipe actions, and bilingual model assets are retained. This batch requires its own build and recordings.

### #605 build and verification checkpoint (2026-12-24)
- Release source commit `830aba0fcdada862a8adfe9b6f85d2e36323ed08` on `work/mori-life-system`; Actions run `51521255431`. Model preparation, full unit-test step, Xcode Release app archive, IPA packaging and upload all succeeded. The actual downloaded IPA is 107,207,734 bytes (102.24 MiB); its SHA-256 is `d2c5f2719152c8b5c2a71cf74d91acae259193641a5abf308923e281d24766f9`. Verified both ZIP levels, artifact provenance, matching checksum, compiled Chinese and English Core ML models, bundled Metal library, widget extension and coaching assets. Delivered as `FocusClock-605-830aba0.ipa` in user Library. `main` remains `41c4adc73f7888e806444b3792d71ef84c9ee17b`.
- #604's recorded local simulator UI test passed. Reviewing sampled frames showed the original black orb, a screen-wide particle field in the thinking/transition sequence, blurred health cards with permission flow, composer above the software keyboard and return to Insights. The recording's source FPS is low, so it does not prove continuous transition smoothness. #605's local UI test has been compiled and is running with fresh synthetic history and the new 25→10 minute suggestion assertion; the online and swipe regression recording is separate. Do not mark #605 finished visually until those steps and their recordings have been checked. A running or failed UI step does not invalidate the verified ZIP/provenance, but limits validation claims. Real free-signature App Group, Live Activity, HealthKit and GPU/ANE device testing remain outside hosted simulator validation.

- #604 additional online/gesture UI result: the recording step ultimately failed; inspected the downloaded xcresult diagnostics artifact 17742915350. `testInsightsMoriKeyboardAndReturn` passed (124.258 s), including the real online assistant response, permission dialog, keyboard-safe composer, reading collapse and return/re-entry. `testTaskSwipeRevealsActionsAndRequiresConfirmation` started but stalled at application launch; XCTest reported a launch-progress timeout before swipe assertions. This is not a passing swipe test, and not evidence that a particular swipe assertion failed. Next diagnostic should isolate the swipe case on a fresh simulator rather than sharing the prior UI test launch state. #605 is independently running its local UI workflow; do not infer its success from #604.

### 2026-12-24 — user requests equally rich graphics and motion
- #605 release package remains checksum verified (107.21 MB): compiled bilingual encoders occupy 103.63 MB / 96.67%; the native graphical material itself is small. #605's ARM unit-test step succeeded but the subsequent local simulator recording job was cancelled, so no new #605 visual pass is claimed.
- Do not pad the IPA with videos, repeated raster assets or unrelated textures. Rich graphics must be visible and interactive; use native GPU-accelerated SwiftUI/Metal rather than imported proprietary interface copies. Preserve original black Mori, existing native particle wave, liquid glass, tap-origin beam, interruptible swipe and Dock wave. No music/audio added, no new permissions, no network dependency for visuals.
- Add FocusDialVisual: optical depth, measured cap synchronized with the same animatable progress fraction as the arc, brief paired caustic lines that expand from the progress endpoint on focus/resume and retract toward it on pause/ready. Native Canvas is only live for the 760 ms state event, not a continuous idle animation. It is hidden from hit testing/accessibility and canceled when off tab/background/reduced motion; state drives it, not an independent timer. Native central labels and actual timing remain untouched.
- Weekly horizontal and monthly hourly distribution bars share a proportional, gradient material and smoothly interpolate the normalized ratio including changes in the denominator; zero data is uncolored. Respect Reduce Motion; preserve chart labels and existing navigation. No new decorative cards or secondary copy.
- Unit coverage of cap geometry, finite fractions, responsive sizing, expanding/retracting finite pulse; existing actual local UI recording now also switches weekly/day and checks live start/pause/resume/end. Online and swipe validations have separate XCTest runs with simulator restart and separate recordings; prior launch-timeout was not a passing swipe test. YAML/shell input syntax checked locally; only hosted Xcode can validate native compile and simulator appearance. Do not claim real-device performance or visual smoothness from low-FPS capture. Main remains protected.

### 2026-12-24 — physical-device feedback, post-#606
- Reviewed the supplied 86-second real iPhone recording and 17-second system interaction example. Actual Mori thinking looks like wire rings; chat becomes an unrelated white canvas and gray blocks, cards scroll out of sight, repeated device-only responses miss capability questions; the task card title disappears as its action rail expands. The home widget explicitly reads shared data unavailable while Dynamic Island starts and counts down: the free-signed build lacks an accessible shared App Group. Do not fake widget synchronization or bypass iOS entitlement boundaries. Real app/ActivityKit state remains usable; full cross-process timeline synchronization requires signing with matching accessible App Group entitlements.
- #606 build and unit tests passed; local UI recording failed before reaching motion at MoriVisualUITests.swift:33 (suggestion was absent). Downloaded xcresult and last frame show first-launch setup with no imported history. Use a debug-only base64 test environment fixture, explicitly mark timer configured, and separate the optional rhythm UI case from the visual smoke case so a fixture fault cannot block the motion assertions. Retain those assertions, no weakening of core tests.
- Replace four wire trajectories with the same stable sparse 3D particle volume (every 13th body point, low-discrepancy radii and depths, coherent rotation, spring continuity). Resting orb and eyes remain analytic, pure black/white. Widen coverage without extra raster assets. Independent QA must inspect actual footage before claiming rhythm/smoothness.
- Theme-matched opaque detail backdrop and legibility veil, material-based message capsules, transparent composer footer, accessible health shortcut to the existing four cards, explicit on-device/online mode Menu on the existing disclosure. Existing consent and local-message filtering remain; local mode can answer specific identity/greeting/low-mood phrases honestly, no auto-cloud fallback.
- Fix the rail's oversized glass: clip fixed-width leading-anchored content into the visible viewport before applying material so title stays while action buttons have their own glass and height. Preserve native merge, fallback bridge, interruptible settle, confirmation and actions. No main edits. Hosted Xcode compile, all tests, IPA and same-commit recording still need verification.

- User 17:18: no simulator video recordings in future builds. Disable all `simctl recordVideo` invocations and MP4 artifacts; retain separated XCTest cases, xcresult diagnostics, compilation and IPA provenance. Use user-provided real-device feedback for aesthetic/physical behavior.

### #609 delivery checkpoint (2026-12-24 17:35 CST)
- Release commit `ed273b63004b8a72869d50d349d98821e7d40dae`, run `51554069261`: model preparation, Xcode release, IPA package and upload succeeded. Downloaded artifact 17755457286, verified Build-Info.txt commit/ref/run, SHA-256 `ceaf3ae947bffdb1e9b16ef3e916703831fc9880e58fb04ee598995bf01b2acb`, inner ZIP integrity, 107,242,129 bytes. Saved full `FocusClock-609-ed273b6.ipa` to user Library and sent the verified private link. No video delivered.
- #608 (`d0c36f6`, run 51553897017) unit test and UI build steps passed. #609 changes only workflow/docs, so the app and tests are identical. #609's own unit_tests job had runner ID 0 and was cancelled before allocation; successfully requested retry of job 159332993491. Do not claim #609 exact UI tests or device performance passed until verified. User asked to resume in the original Focusclock chat after usage resets; avoid duplicating work. Main remains at `41c4adc73f7888e806444b3792d71ef84c9ee17b`.

### #609 follow-up repair — user directed (2026-12-24)
- #609 release remains verified and usable, but exact UI QA retry was cancelled before a runner executed it (job 159342024942); #608 had successful unit/UI compilation but a cancelled local QA job with unavailable logs. Do not conflate cancellation with a passing test or invent a failure assertion. No new #609 device footage was supplied with this follow-up; repairs target confirmed source-level edge cases and prior physical-device feedback.
- Mori close used to be disabled during opening and can freeze while the drawable is suspended. Move the same close control outside the animated mask, reverse the existing travelling renderer if already visible, or dismiss an unrevealed warm-up. On backgrounding or Reduce Motion activation settle the intended endpoint, cancel old tasks, avoid double orb/stranded UI. Retain native shader, black orb, detail materials, health shortcut, composer and exact same movement when not interrupted.
- Task/history rail: reserve a wider leading content viewport on phone/tall rows; keep square actions if space permits, same measured height throughout, preserve the original title layout, clipping, native merge, fallback bridge, red deletion, complete/edit buttons and persistent confirmation. Reset transient motion/gesture state on background, disappearance or size change; a tap during closing cannot activate hidden task content. Right drag on closed row is inert.
- Widget: cached/fallback pause after timer zero now settles the natural completion through the existing durable queue rather than leaving zero running. Today's active cumulative clock uses native absolute-date Text, with deadline and midnight timeline entries; idle and break totals remain static, status at expiry is honest. App Group remains mandatory for actual shared timeline values; no entitlement bypass. System refresh and free-signature verification still require a real device.
- Expand narrow, honest offline replies for common natural identity/network/privacy/memory questions, including whitespace and punctuation; no automatic cloud fallback, permissions, health data transmission or generative capability claim.
- Add independent regression tests for close policy, title viewport, action dimensions, native clock baselines, expired intent and local capability boundaries. UI tests wait for actual hittable source after interruption/return, and assert rail geometry. Save unit xcresult separately even when other QA fails. No simulator video recording, no main edits; build and test results must be checked for this exact source.

### #610 delivery checkpoint (2026-12-24)
- #609 follow-up repair release source `6c91ce4c013e42bf3862170dd7ae60d8d392e568`, run `51585840802`. Model preparation, native particle/project validation, Xcode Release compilation, IPA packaging and upload all succeeded. Downloaded artifact 17767728167, verified outer/inner ZIP, exact commit/ref/run, SHA-256 `3d7adf85bfb19c35d70554fcee9c7216cbc226479c622921e3fb78796528b42d`. The actual IPA is 107,258,925 bytes; delivered as `FocusClock-610-6c91ce4.ipa` (Library). Verified both compiled encoders, CoachAssets, native Metal and widget extension. Compressed models are 60,562,846 bytes EN and 43,070,812 bytes ZH; no filler or recording assets.
- Exact-source independent unit/UI job 159438997183 was still queued at delivery; no test pass claimed. Follow its current state and logs, then inspect xcresult if a test actually fails. No simulator recordings. Real-device motion, keyboard/gesture behavior, signing-dependent App Group, HealthKit, Live Activity and inference still require physical testing. Main unchanged. This checkpoint is docs-only and is not a new IPA source revision.

### User delivery format — 2026-12-24
- User does not read source or build diagnostics; deliver a single unsigned IPA for their own Sideloadly signing. If delivering a ZIP, it must contain only the IPA. Keep source, xcresult, Build-Info.txt and SHA-256 outside the user-facing archive. Workflow commit `2ecfa1c460db20b0475f6a858d13884260f50ae2` splits `FocusClock-IPA-<sha>` (one IPA) and `FocusClock-Provenance-<sha>` (commit/ref/run and checksum). For future verification download both artifacts separately, verify their matching source and digest, then return the IPA itself via Library. This packaging-only update does not warrant a new app build; #610 IPA still applies unchanged.
