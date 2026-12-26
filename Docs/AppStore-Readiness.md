# 知序 iOS 提审准备（2026-12-25，北京）

这是一份提审前检查表，不代表已签名、已在 App Store Connect 创建记录或已提交审核。当前开发分支继续使用用户认可的 unsigned iPhoneOS Release IPA；正式上传由用户后续明确授权，main 不动。

## 2026-12-27 00:58 · #828 当前实际候选

- [#828](https://github.com/sleepy177/FocusClock/actions/runs/51977912451) 源 `52edc3d03b4cc949122bdc9cbea31eb84b6b4e45` 两真实 job success；实际Mac Foundation回归、双BGE CPU、源合同、设备iPhoneOS27.2 Release均通过。实际唯一 [artifact17923633831](https://github.com/sleepy177/FocusClock/actions/runs/51977912451/artifacts/17923633831) 外ZIP 136091548 B，SHA-256 `ed9c6508f0f52b4c202da86ad2a954ebc90d886e2db8d8cb0bd33ad1f53b8724`，IPA136373594 B，SHA-256 `f45c394256afe0f58dc2ddbc9978986d6b3867841600dc4ed64cc9fded5f3254`，两级CRC通过；App和Widget build828、ARM64、min17/SDK27.2、双PrivacyInfo、Metal114796B、双FP32权重存在且大小相符，无签名。已存Library `libfile_7f05b5cd4fbc8191bbf75057ccb4c0e2`，已实际交付用户（完整IPA owner链接与GitHub备用）。不发旧包。
- 源与已编译回归确认：独立按钮保持正圆、同一安全区等距布局；真实照片顶部/底部可变半径高斯（两次各17 taps，额外overscan）；原Mori光谱入场、连续思考环/待机眼神与身体、同一玻璃停靠左右2pt、44×60命中框与既有边返回位于其下、原胶囊/新建任务/四Tab硬切、联网精准授权不变。实际真机需要确认纯色/照片/短长列表的自然边缘过渡（不能用渐变线伪装）、日周月原生交互、Mori启停与反向、真实左/右驻边点击回位、键盘、快速拖动、降低动态、无障碍、大字、Duo和普通设备。
- 未签候选不是分发archive。实际付费Apple Team/IDs/权限、生产及数据合规、正式公开隐私/支持、地区、真机系统功能与视觉仍为独立门槛。未运行模拟器、未自动录屏、未代签或发布。

## 2026-12-26 17:18 · #819 历史真实候选（两录屏修正、自动路由明确授权）

- [#819](https://github.com/sleepy177/FocusClock/actions/runs/51926319118) `3a6416610b4eb05ea7a09b1a4325bd658b4a284f` 两真实job success；真实Apple Silicon Xcode27.2 build27B52/iPhoneOS27.2 ARM64 Release132s，source-only 51 Float uniforms及完整用户视觉/行为静态合同、真实Mac Foundation既有恢复/终止/任务/权限/轮盘/健康等宿主保留。新增336实际同源墙纸crop/scroll viewport/透明tile、423真实单玻璃手势速度/临界阻尼/连续反向含#817原严断言、4无空目标历史入口状态，79实际回复边界/自动路由及取消、115实际Mac CPU双BGE/前后台历史校准（中文512余弦1.0、英文384 0.99999964），ImageIO55/健康59+50+23、Activity52及已有其他宿主均通过。不调用实际用户数据/HealthKit/线上服务，不使用模拟器；Mac数学与实际设备编译不是GPU/真机渲染验收。
- 唯一真实 [artifact17903278825](https://github.com/sleepy177/FocusClock/actions/runs/51926319118/artifacts/17903278825) 已实际下载，外ZIP136092845 bytes SHA256 `fa2e7c44cc69f617ea3644a957fbfdbc06e0801035a0f42a27fe812e3c90f2dd`，两级CRC通过，唯一IPA136375983 bytes SHA256 `7d8d6e0347fd01f826f9e7d6e028f41fa9470dbb35fa85340fc46f0c42d55ab5` 与CI一致，App+Widget ARM64无签名/profile、1.0/build819、实际SDK27.2/min17、iPhone/iPad支持、双PrivacyInfo源值、五语15表135值准确、2个FP32真实权重与原包逐字节一致、原固定模型manifest和两准确MIT许可（两编码器共享BGE版权，另原生DistortionWavesKit版权）；Metal93664 bytes实际四shader入口，实际App原生UITextView/MoriComposerGlass及同源physics符号可见。已保存Library `libfile_4a8f5d2af5f481918c6c4a810ccf2148`，主Dot已实际向用户发owner Library链接与GitHub备用（`Sentinel_17a03071aeac819197a6b2980affc9b2`；超过20MiB原生附件限制，链接交付非直接附件）；#815中间未发、#816旧合同与#817严几何失败无包、#818设备job排队cancelled无执行/IPA，勿重复发旧候选。
- **物理设备验收待实测：** 58.867s及7.866s用户真实录屏未见版本号，针对源和视频的明确缺陷修正已编译。检查同一照片背景上下外侧真正连续、正文与Orb/Composer不重叠、键盘文字/发送/dismiss清晰、初入健康同时穹光过程中无黑矩形、真实卡片吸入、日期同一来源返回及R角、真实整栏长按→唯一竖玻璃→点回位、快速打断/滚动隔离与Reduce Motion；无空目标/无重复图标但独立删除/确认均保留。Mori本机可答始终本机，不提供手选模型；确需实际线上才经新范围/精准接收方明确授权，旧手动授权不足，拒绝保本机及历史；真实生产/隐私与正式AppGroup签名、设备Duo姿态、App Store gate独立，不能由IPA推定完成。

## 2026-12-26 15:36 · #814 历史真实候选（SDK升级与Duo适配源）

- 真实[#814](https://github.com/sleepy177/FocusClock/actions/runs/51915587568) source `18d410a70567c54d4cbcd63752f52027af07bf98` 两job success，真实Apple Silicon Xcode27.2 27B52/iPhoneOS27.2 ARM64 Release142s、实际包min17及iPhone左右横/iPad四方向，新增114局部折缝相机/系统侧栏与14物理外边frost真Mac几何，原可靠性/隐私/导出/55字体及双CPU101全保。实际 [artifact17900165063](https://github.com/sleepy177/FocusClock/actions/runs/51915587568/artifacts/17900165063) 唯一IPA136347516 bytes未签1.0/build814已由主Dot实际交付一次；双CRC/SHA/双PrivacyInfo/15表135值/双BGE权重与原包完全相同/Mori真实Metal/许可、实际App-only新ReservedRegions/system bar edge和旧原生控件/Widget metadata已核。无模拟器/真实用户或生产。Duo真机各姿态与普通iPhone/iPad真实已签设备/原美术和动效体验未测，不得声称Duo完全优化、画面或上架通过。 [接续档](PROJECT-CONTEXT.md)和[真实签名验收清单](Release-Candidate-Plan.md)更新；正式签名/可访问性、公开政策、生产与旧健康备份/大陆独立门槛不变。

## 2026-12-26 14:18 · #813 历史实际候选

- 真实[#813](https://github.com/sleepy177/FocusClock/actions/runs/51906714598) source `78b7d3deed2746e7f1d6c77731ec915054ded309` 两job success，55真实Mac CoreText五语布局/历史阈值，完整#812本机删除/导出/隐私与101双CPU模型保留; iPhoneOS ARM64 Release340s，实际 [artifact17896680270](https://github.com/sleepy177/FocusClock/actions/runs/51906714598/artifacts/17896680270) 唯一IPA136286987 bytes未签1.0/build813已由主Dot交付一次。双CRC/SHA/双PrivacyInfo/15表135值/双BGE/Metal/许可、真实App-only布局/周AX/历史及前轮导出/Widget metadata回验通过，Mac字体实测非实际iPhoneUI。无模拟器/真实用户数据/生产服务。 [接续档](PROJECT-CONTEXT.md)与[11组签名设备验收](Release-Candidate-Plan.md)已同步。签名/实际可访问性、真实公开政策/支持、生产、旧Health混合字段与备份、大陆准入仍独立门槛，不称正式可提审。

## 2026-12-26 12:10 · #812 历史实际候选

- 真实[#812](https://github.com/sleepy177/FocusClock/actions/runs/51893668132) source `227892b56cc31ec547a59eca6fb6065f3acb127d` 两job success，新增31真实raw删除/重开、30实际allowlist导出/冗余存储，双BGE真实Mac CPU/对话101例；iPhoneOS ARM64 Release334s，唯一 [artifact17890958815](https://github.com/sleepy177/FocusClock/actions/runs/51893668132/artifacts/17890958815) 136274198 bytes未签两端1.0/build812主Dot已实际交付。双PrivacyInfo/15表135值/双BGE/Metal/许可、真实原生fileExporter及确切五语说明App-only、#811真实Widget元数据均完整核。无模拟器、真实用户/服务/系统数据；实际File picker/保存/取消、系统分享时延及真实签名/设备仍待。见[接续档](PROJECT-CONTEXT.md)与[11组真机验收](Release-Candidate-Plan.md)。正式隐私/支持URL、实际生产服务、Apple团队及签名、地区准入、存量Health/旧备份仍独立gate。

## 2026-12-26 11:59 · 用户数据控制源修（原实现，实证结果见上）

- 实际发现历史删除可能先清同ID仅effective idle所需journal再清canonical而导致raw重启复活，新增实际raw可证终止/不同owner并严格旧队列先查、ack后再查、再保存删除，失败保持可见行/重试并保旧终止证据；真实存储/reopened合成回归待CI。
- 新本人主动设置普通专注/任务可读JSON导出，实际读取允许字段、不造旧缺值、拒不完整/损坏及链接异常路径、不改变原数据，iOS17公开系统File exporter明确范围及用户选择位置/取消，无自动上传、非完整备份；健康/stateRaw/认知负荷/其他域与恢复原件均排除。普通记录/任务/Mori仅清完全同字节安全UUID冗余暂存，潜在独有和旧恢复原件保留；Mori显式清除安全预检和真实空提交后残留不确定独立UI。新11组[Release-Candidate-Plan.md](Release-Candidate-Plan.md)物理候选测试待签名。过去混合Health与备份、真实服务、公开URL、大陆、正式账号/签名均未因此解决，未迁移/部署或访问实际用户数据。

## 2026-12-26 08:05 · #811 最新真实候选

- 最新真实[#811](https://github.com/sleepy177/FocusClock/actions/runs/51867189958) source `bbbf71d6fdc0244292975aeec765aab37bcc8c15` 两job success、真实Mac新增针对已签Widget计划绑定的25合成存储回归及双CPU本机模型/历史87例，实际iPhoneOS ARM64 Release247s，唯一 [artifact17880333871](https://github.com/sleepy177/FocusClock/actions/runs/51867189958/artifacts/17880333871) 136232042 bytes未签两端1.0/build811已由主Dot交付、完整包内meta、双PrivacyInfo、15表135值、双模型/Metal/双MIT及新增五国语言10条本机限制文案只在App实证。实际两 `extract.actionsdata` 四动作，新增绑定Start仅hidden且无标题参数，原主动Shortcut可discover无参、Toggle/End仍隐藏。无真实用户/线上/HealthKit/WidgetKit/模拟器。实际物理设备签名同步/真实刷新及正式Apple审核尚未完成；旧安装缓存需新timeline。详见[接续档](PROJECT-CONTEXT.md)、[Release-Candidate-Plan.md](Release-Candidate-Plan.md)。签名、正式公开隐私/支持、服务、大陆、旧混合字段备份等P0仍然独立。

## 2026-12-26 05:04 · #810真实候选与正式门槛

- 最新实际[#810](https://github.com/sleepy177/FocusClock/actions/runs/51846051963) source `31d453aac62f06cc75b55b218745cd23354d17f0`，两job success、iPhoneOS ARM64 Release 280s、无编译warning；实际完整 [artifact17872766453](https://github.com/sleepy177/FocusClock/actions/runs/51846051963/artifacts/17872766453) 136199869 bytes 未签双目标1.0/build810；新增26普通轮门票及23五语结构理由合成Host、既有所有Host/真实Mac CPU两模型及实际二进制/两privacy/15表135值/五语理由逐核通过（实际英短字面由已编译ARM64 Swift small String原样重构）。主Dot已发用户；具体SHA和实证见[接续档](PROJECT-CONTEXT.md)。
- **正式发布不是未签IPA。** 新增 [Release-Candidate-Plan.md](Release-Candidate-Plan.md) A-G真实门槛和10组可执行签名真机清单。实际主App/Widget bundle IDs、AppGroup、HealthKit、Live Activities 只是源码及实包声明；需要本人真实分发Team、标识和profiles，真机验收、distribution archive实际Validate、ASC记录、市场区/年龄/权利/支持和公开隐私URL。真实线上安全/滥用/费用、Cloudflare/DeepSeek生产模型IP/日志/留存及用户权利尚未验证；旧Health混合字段及既有备份不能保证迁移和删除，需本人决定，禁止自动修改。大陆需独立模型备案/授权、地方登记/适用评估/ICP，未决定地区，不得假称App Review即大陆可上架。
- 已重新对照真实源码/包及当前Apple官方公开要求；Widget仅同组1C8F.1、App CA92.1+1C8F.1，历史#809真实符号中共享UserDefaults fallback仍可见但appex条件禁止，正式阶段可编译隔离并检查真实privacy archive验证，无证据不擅增理由。现只见HTTPS/系统DataProtection非自带加密源码，正式ASC实际加密问卷由本人确认，不能草率设false。政策、支持URL、开发主体真实公开信息、正式截图/无障碍标签未验证，不发布或代填。现无新的模拟器/账号/支付/迁移/真实服务/Worker/main变更或无意义构建计划。



- 最新 #800 (`8c1074a`，run51822529226) 两真实 job success；原宿主43秒、新206几何/渲染策略3秒，ARM64 App/Widget 未签名、136046658 bytes，实包五种健康系统用途+App/Widget系统元数据共15表135项逐值一致，Widget无健康用途，不加写权限，双PrivacyInfo/Metal/双模型/双许可证通过。真机切换、系统共享、权限提示、视觉/流畅、实际签名和正式提审仍未核。#799远端最终cancelled，无可发包。

- **真实开发构建可追溯性已核**：#798/#800实际两端1.0/build1；最新#801真实CI及实下载两个ARM64目标均为1.0/build801、设置版本标识实际在App二进制，包两端一致。市场1.0未改变，正式签名/ASC构建号仍提交时核，不自动上架。Apple [distribution](https://developer.apple.com/documentation/xcode/preparing-your-app-for-distribution)、[CFBundleVersion](https://developer.apple.com/documentation/BundleResources/Information-Property-List/CFBundleVersion)。
- **现有App icon实证**：源 `Assets.xcassets/AppIcon.appiconset/FocusClock.png` 实为JPEG 1024×1024/8bit RGB（三通道，无透明源）；文件后缀与实际编码不一致，但#800无编译警告、actool实际产iPhone120px/iPad152px PNG及Assets.car且Info.plist已有AppIcon索引。[Apple app icons](https://developer.apple.com/design/human-interface-guidelines/app-icons)要求1024正方形bitmap或Icon Composer；当前未证实实际上架阻断，也不为后缀改画/去除原素材来源元数据。正式签名ASC时核真正Asset catalog大图像和icon验证；无模拟器截图。

- 最新 #801 (`b2f7478`/run51825906331) 真实两job成功，旧206和新增151原生控件/轮选择合成通过；实包136100471 bytes，无签名，两端1.0/build801可追溯，5国语言15表135值、双PrivacyInfo/BGE/MIT/Metal验证。实际物理UI/选择/屏幕阅读器/签名/线上服务/提审仍待。
- **线上Mori真实客户端安全与服务发布必须分开验收**：本轮源将成功回复限制在128KiB解码字节/12,000 UTF-16、禁止隐式cookie/cache/credential，失败仅本机五语言与真实HTTP，取消及同接收方明确同意保留。#801旧源实时接收无上界。真实Worker `/health` 是固定ok而非生产LLM检查，`/chat` 只有IP限频、无可证准入/全局费用配额。独立服务端滥用/花费控制、生产实际成功回复与保留证据仍是上线前门槛，未调用/部署任何真实服务，不以内嵌secret替代。见 [Worker-Privacy-Audit.md](Worker-Privacy-Audit.md)。

- 最新 #802 (`85549e0`/run51828681304) 两实际job成功、原宿主与206/151几何控件保留、新67真实合成联网字节/UTF16/HTTP/取消通过；实包136107068 bytes、ARM64未签名、两端实际1.0/build802与双PrivacyInfo/五语言15表135值/Metal/双模型/两许可核验，App二进制实际五语言错误文案。无真实生产请求、模拟器或Worker改动；签名/实机/线上服务/正式提审仍待。
- 新增真实macOS Intel CPU双BGE校准（#802真实中512维/英384维；#803先验384错误一次纠正）/固定意图与域外弃答、原生本机失败五语、不伪造自动联网、私有对话同步及有效权威后清理的宿主验收（真实CI待结果）；不当iPhone GPU/NE性能/线上DeepSeek或提审验收。正式签名/生产/地区要求不变。
- 最新 #804 (`2b40b03`/run51832139995) 两真实job success、原三宿主保留、新54实际Mac CPU预测/同步/取消等合成过：中文512维/源余弦1.0、英文384维/源余弦0.99999964，真实已知意图、个性建议与域外弃答。实际实包136109051 bytes、两ARM64未签名1.0/build804、双PrivacyInfo/15表135值/Metal/两模型FP32确切metadata/两MIT许可及五语本机/在线失败文案核验；无Host合成代码嵌入、无模拟器/真实服务调用。#803错误先验维度无IPA。正式签名/真机NE/HealthKit/AppGroup/上线服务、地区和App Store合规仍待。
- 实源修复：独立已提交终止journal可在可信有效owner下退休旧Live Activity，即使第二次raw idle发布失败；不ack/重置新owner，真实前台长延迟不误按后台预约压音。合成Foundation与设备CI待证，不声称系统真实通知到达/签名共享。无新增权限或后台常驻。
- 最新#805 (`e5f93a9`/run51834990662) 两实际job success，旧全部宿主/真实CPU双模型再通过、新52真实终止/前台声合成；实包136116318 bytes、两端1.0/build805、ARM64未签名、双PrivacyInfo、15表135值、模型/Metal/两许可全核。设备实际ActivityKit/通知送达、不重复声、签名AppGroup、App Store正式审查不是合成证明。
- 背景照片实源改为系统用户选择原生文件优先受保护临时copy、真实像素2880当前图/320图库预览、旧照只读降采样不重写，即使删除索引失败也拒晚回调恢复已物理删除数据。新本机JPEG derivative不复制原EXIF/GPS；未上传照片/新增权限或自动删除用户旧图。合成Mac ImageIO真实宿主待CI，签名真机实际选图、系统iCloud/方向/视觉/内存仍需要验证。
- 最新#806 (`e82be1f`/run51838107119) 两实际job success、原所有宿主及真实双CPU模型保留，新55真实Mac ImageIO/像素/方向/metadata/文件/删除generation合成；实包136147683 bytes ARM64双端未签名1.0/build806、双PrivacyInfo/15表135值/两模型含metadata/Metal/双MIT全核，实际导入与五语失败文案仅App。未上传、未获取用户照片、未动旧照，无模拟器；真实Picker、用户视觉/内存、签名系统权限及正式分发仍待。
## 2026-12-26 · 精确第三方源码/模型、权限本地化及实际二进制隐私核对（正式分发仍待实际审查）

- **本机双语编码器授权与来源已实证。** #798 实际 `CoachAssets/manifest.json` 指向 [BAAI/bge-small-zh-v1.5 固定 7999e1d…](https://huggingface.co/BAAI/bge-small-zh-v1.5/blob/7999e1d3359715c523056ef9478215996d62a620/README.md) 和 [BAAI/bge-small-en-v1.5 固定 5c38ec7…](https://huggingface.co/BAAI/bge-small-en-v1.5/blob/5c38ec7c405ec4b44b94cc5a9bb96e735b38267a/README.md)；2026-12-26实际查阅两精确版本官方模型卡，均标MIT且允许免费商业使用。[官方 FlagEmbedding MIT](https://github.com/FlagOpen/FlagEmbedding/blob/master/LICENSE) 与工程/实包 `CoachAssets/LICENSE-BGE.txt` 1065 bytes SHA256 `587a673933425dbc36ec61268d3b954051b2d3ef3c9b322ede357976055ffdd5` 含版权许可。编译锁原始weights SHA256中文 `354763b9b1357bc9c44f62c6be2276321081ed2567773608c0d0785b61d5a026`，英文 `3c9f31665447c8911517620762200d2245a2518d6e7208acc78cd9db317e21ad` 与实包元数据一致；转换FP32、96 token、端侧语义分类非文本生成，不替代线上DeepSeek/产线/大陆备案证明。

- **真实第三方原生源码归属已核。** DistortionWavesKit [官方 package LICENSE](https://raw.githubusercontent.com/Jakubantalik/Libraries.dev/main/packages/distortion-waves/LICENSE) MIT/2026 Jakub Antalik 与#798实包根 `LICENSE` 1070 bytes SHA256 `915a283980628a0ca9e7b423ebafc6f3a0fa1e630ff17d34e59034808d92011c` 一致。通过实际GitHub树 `3c1c839d49f8505ad79d8006c127795291322afb` 对比七份native vendor源码，六份blob逐字一致，第七`DistortionWave.swift` 400行中仅309、330、349三处 `ShaderLibrary.bundle(.module)`→`ShaderLibrary.default`，完全符合UPSTREAM自述本机编译适配。正式包保留两份许可，不代表未知参考素材/付费资产获授权。

- **必需理由 API 实证与界限。** Apple [现行类别和理由](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitype) App本机UserDefaults CA92.1/同组1C8F.1、Widget同组1C8F.1符合源码；#798 ARM64两端实际解析LC_SYMTAB undefined/import符号，已知类别直接相关的仅NSUserDefaults/AppStorage。App还调用Apple公共 [CACurrentMediaTime](https://developer.apple.com/documentation/quartzcore/cacurrentmediatime%28%29) 作本地动画时钟，其内部基于mach_absolute_time；现行清单仅直接systemUptime/mach_absolute_time，两端无这二者直接导入，也未见其他列举stat/lstat/fstat/getattrlist/磁盘空间/键盘列表直接导入或对应ObjC selector字串。此为真实unsigned二进制有限核查，不是ASC签名后的隐私报告/自动合规，线上自由文本/IP/实际持久数据权利仍需真实产线证据。

- **系统权限语言。** #798实包曾仅中文NSHealthShareUsageDescription、开发语言en、无.lproj/InfoPlist.strings；虽应用内五语言用途说明，其他支持语言系统许可提示可能fallback中文。Apple [QA1937](https://developer.apple.com/library/archive/qa/qa1937/) 建议独立本地化隐私用途，[HealthKit read purpose](https://developer.apple.com/documentation/bundleresources/information-property-list/nshealthshareusagedescription) 与实际 `requestAuthorization(toShare: [], read: readTypes)`（睡眠、静息心率、HRV SDNN、活动能量）相符，不添写权限/临床数据或新健康功能。Apple [HealthKit privacy](https://developer.apple.com/documentation/healthkit/protecting-user-privacy) 要求实际健康/健身目的明确且有隐私政策，保留可选趋势和休息建议、不包装成诊疗。

- **系统小组件/快捷指令语言。** #798内部已有五语言，但WidgetKit gallery两标题/说明及AppIntent标题/说明使用中文键且两包无Localizable.strings，实际系统资源缺失；此次已在源码补五语言及共享计时/灵动岛介绍的条件准确文案（#800实际iPhoneOS Release及包内15表135值全匹配已核，系统UI仍待签名真机），保持原核心行为、认可视觉和签名限制。实际XcodeGen固定 [2.49.1源码](https://raw.githubusercontent.com/yonaskolb/XcodeGen/2.49.1/Sources/XcodeGenKit/SourceGenerator.swift) 已核 en.lproj + 其他.lproj由同一资源父目录生成同名variant group；系统文案按iOS系统/应用首选语言，不声称应用内语言必然覆盖系统设置。实际显示待签名真机。

## 已具备（以实际源码 / #798 的构建证据为准）

- Xcode 26.6 / iOS 26 SDK 的设备 Release 构建，iOS 最低 17.0；App 与 Widget 的 ARM64 可执行文件、原生 Metal 和两个离线模型均已打包查验。
- App 的正式 bundle ID 在 `project.yml` 为 `com.focusclock.user.app`，Widget 为同前缀的 `.widget`。已有 App Group、HealthKit、Live Activities 配置；两 target 均含正确命名的 `PrivacyInfo.xcprivacy`，分别声明所用 UserDefaults reason。App manifest 还申报 Other User Content。真实签名和设备权限不由这些源码声明单独证明。
- 本机模式独立可用；首次偏好实际在线模式选项，绝非已授权或自动上传。首次发送须明确同意实际接收方、健康权限仍完全独立。Mori 外观颜色为本机偏好，实际 #791 二进制包含新偏好 key，沿用主 App 已申报的自身设置 UserDefaults reason，不加入聊天/健康数据处理。Worker 代码没有主动记录请求正文；使用 Cloudflare IP 限流并转发到 DeepSeek。不能仅凭本地代码推断云平台或上游保留策略，也不承诺绝对零收集。

- #791 新增独立本机task/history逐行损坏与重复ID恢复、原字符串备份后才保存，以及widget入队完成仅经应用历史回读成功后ack；真实宿主12未来计划/历史归属重启和两集合恢复已过，不能据此宣称数据断电级持久。正式设备应验证迁移/损坏恢复、部份历史保留，并查实际本App本地完成写失败及现代widget journal失败处理；目前正式签名及提交均未进行。此前#795验包完整；最新#798完整验包135969084字节，主App及Widget ARM64未签名、两份PrivacyInfo及双模型/Metal与实际包内两份第三方许可证均核。

- #792 新的专注历史App私有保护文件路径、真实同目录原子替换及临时写同步、原始损坏字节先备份，旧偏好迁移后权威文件优先；真实Mac Host实际损坏/迁移/删除/不可写全部通过。维持专注历史原有系统备份政策（不同于专门备份排除的Mori对话），仅本App保留可选readiness数据，不加入共享Widget journal。#793真实Mac新增8无记录短轮/休息终止、8双写结果、不同ID legacy与queue、损坏key与新owner策略过，#794实际Mac新增4组开始暂停继续、缺/失败/损坏存储、旧owner/phase及同raw终止回归并正常iPhoneOS Release通过；实际设备文件保护/开始暂停/终止/断电测试未做，不能宣称完整持久性保证。

## 12 月 25 日 · 中国大陆 storefront 新增合规阻断（仅事实与待选方案，不是产品变更）

- 主Dot 12/25 实际核 [Apple 中国大陆合规信息](https://developer.apple.com/help/app-store-connect/manage-compliance-information/view-china-mainland-compliance-information/)：大陆 storefront 所有App须分别申报AI生成/合成与安全评估。提供聊天功能须提供获批LLM或算法备案名称/号；第三方技术授权/使用协议须明确备案技术所有方、我方实际开发主体为获授权使用方；如适用安全评估另需实际截图/报告。普通App Review通过不等于大陆可提供。已在大陆提供的既有App 2027-01-31前验证并非未上架新App的豁免。 [Apple App及合规信息](https://developer.apple.com/help/app-store-connect/reference/app-information/app-and-compliance-information/) ICP等如适用另核。
- [网信办2026-11-20通报](https://www.cac.gov.cn/2026-11/20/c_1796918603542950.htm) 明确直接API调用已备案模型的应用/功能由地方网信办登记、公开所用模型名称和备案/上线编号。当前开发分支实际Worker源码 `worker/src/index.ts` 请求模型硬编码 `deepseek-flash`；[DeepSeek官方首个API调用](https://api-docs.deepseek.com/zh-cn/quick_start/your_first_api_call/) 12/25显示该别名发布模型升级 V4.1-Flash-1214（旧v4别名亦路由）。[DeepSeek模型算法公示](https://cdn.deepseek.com/policies/zh-CN/model-algorithm-disclosure.html) 存在DeepSeekChat备案，但不能据此断言覆盖实际V4.1-Flash-1214及我方应用；[开放平台条款](https://cdn.deepseek.com/policies/zh-CN/deepseek-open-platform-terms-of-service.html) 为公开条款参考，不构成Apple所要求明确开发主体的第三方授权文件。线上生产实际部署/配置/模型别名最终路由、对应备案、授权主体文件、地方登记、评估和ICP适用性均未确认；API key/能正常调用不等于合规授权。不访问私密配置/密钥、不部署Worker、不联络第三方、不提交或代用户声明“否”。
- 用户未决定中国大陆首发。可逆准备方案A：如用户选择大陆，独立真正不提供生成式AI/聊天的纯本机专注/任务/洞察候选，并实际核该候选功能与官方申报范围，不能仅“默认关闭在线”或把本机生成被误称无AI；不删当前功能、不立即实施。方案B：其他已获准地区先行，按实际可用AI/隐私合规与签名准备，大陆待上述证据及用户选择。用户决定storefront、真实研发主体及正式提交/付款前仅准备资料，不擅自限制地域或发布。该项非视觉/功能修复，不因此单独构建。

## 12 月 25 日 23:47 / 12 月 26 日 00:06 · 实际提审源码与 #797 验包核查

- 新增 [App Store 提审材料候选](AppStore-Submission-Draft.md)，有中英文名称/副标题/关键词/描述候选、review notes、隐私数据类型与实际用途/待证事实、政策正文候选、合成数据真机检查表。真实商品名占用/SKU/主体及联系/支持/隐私 URL、价格与地区、年龄级别、加密出口及区域问卷一律待实际查证，不冒称已完成。
- **App内可查：** 当前新增设置原生“隐私与数据”说明当前各真实数据处理和授权撤回/本地清除；实际首次在线选项不意味着授权，提交、发送、接收回调必须满足同一当前模式+接收方+同意。Apple [5.1.1](https://developer.apple.com/app-store/review/guidelines/) 必须实际发布政策且 App 内与 ASC 可访问同一真实链接，并有服务方实际保护/数据留存/权利请求流程；目前说明并非最终法律政策，正式公开链接仍为硬阻断。无服务方未知承诺。
- **真实设备隐私/可用性：** 补 `.privacySensitive()` 到真实任务名/个人时间/进度；两Widget严格区别首次空快照、缺AppGroup、真实损坏/不可读；签名及系统实际锁屏遮盖/Widgets/Activity待物理设备核。依据 [Apple WidgetKit策略](https://developer.apple.com/documentation/widgetkit/developing-a-widgetkit-strategy)、[Live Activity HIG](https://developer.apple.com/design/human-interface-guidelines/live-activities) 12/25实际核。健康/照片仅选用后本机：健康当前不足不使用缓存，照片明确删除实际失败不消失，保留不可读索引、不读用户真实数据，照片picker取消不事先写。真实 #797 Mac Host 新增在线授权矩阵、Widget空/缺组/损坏区分、照片实际删除与失败留存/重试均通过；正规设备目标编译成功。仍不是锁屏/权限真机验收。
- **正式数据标签：** [Apple App Privacy Details](https://developer.apple.com/app-store/app-privacy-details/) 按实际服务处理、请求之后能访问的数据与IP的真实用途判断。当前 App manifest Other User Content/Not Linked/Not Tracking/UserDefaults理由与Widget manifest确实存在；生产身份关联/日志、保留、提供者实际策略、医疗信息自由文本等仍需调查实际流程，不能把当前manifest当已证明全部披露。源码无主动健康/专注/任务/照片上送及广告/分析SDK；线上自由文本不保证无用户敏感信息。默认WorkerIP限流，不推断实际存储或追踪。
- 正式提交依旧不在本轮授权范围。无模拟器、截图、自动demo、Worker部署或main改动。

- **HealthKit 当前日期一致性**：#806旧源8个独立 `Date()`/`Calendar.current` 窗口可能跨当地午夜或时区，旧快照可能长期显示为今天。候选源码改用实际同一民用日窗口、完成/用值前重新验证、过期释放并由当前已有按钮刷新；不新增健康读取/权限、后台轮询、存储或上送。独立真实Mac Foundation合成日历和iPhoneOS Release等待CI，实际HealthKit授权、跨日和时区/无数据仍为签名真机验收项。健康功能仅作个人自我管理趋势，非医疗诊断。#806已确认主Dot实际送达。

- #807：实际两job成功，独立真Mac Foundation59项合成民用日/时区窗4s，其他宿主及真实双模型CPU通过，真实设备Release171s无编译warning。实包136153124 bytes、1.0/build807、两ARM64未签名、双隐私/Metal/五语系统资源及两模型校准许可核验；五语健康过期提示真实仅App。没有真实HealthKit查询或设备验收。旧混合健康派生值的系统备份敏感性（上文共用历史字段/普通偏好）为后续明确gate；Apple [5.1.3(ii)](https://developer.apple.com/app-store/review/guidelines/) 12/26核实健康信息不得存iCloud，[备份排除官方规则](https://developer.apple.com/documentation/foundation/optimizing-your-app-s-data-for-icloud-backup) 明确设置只是系统提示、重写可能重置、需每次保存设置且非永不备份保证。未核实真实用户备份，不能追溯删除或声称合规已经完成。不自动更改旧记录、保留普通专注备份政策。

- **当前健康推断防新持久化、存量仍待决定：** 候选源新普通history只写用户手动状态，无HealthKit回退；真实Mori健康倾向及其动作冷却仅当前内存展示，不写普通UserDefaults，非健康连续行为/手动备份不变。五语授权/设置明确历史版本可能保留粗略混合状态、旧系统备份不能由App核实删除。旧 `stateRaw` 和Mori已有来源不明状态不自动重写，正式提审前需决定存量方案（在受保护、不适合备份的本机位置保精确原字节及旧迁移/损坏资料，逐字节验证、安全回退后单独处理普通备份副本，须用户选择；禁止从混合字段猜来源；不保证以前系统备份被清除）。[Apple 5.1.3(ii)](https://developer.apple.com/app-store/review/guidelines/)、[HealthKit privacy](https://developer.apple.com/documentation/healthkit/protecting-user-privacy)、[Apple backup exclusion](https://developer.apple.com/documentation/foundation/optimizing-your-app-s-data-for-icloud-backup) 12/26实查；备份标记会重置、每次设置且不是排除保证。未访问真实用户历史/系统备份、没有执行迁移/删除，正式签名及政策复核仍必需。开发仅普通device构建，不能声称已经满足所有App Store规则。

- 最新 #808 (`860178b` / run51841962652) 两真实job成功，Mac59日期+50新隐私隔离合成真实状态机/编码/旧身份保留和晚回调，设备Release377秒无编译warning。实包136160703 bytes、两ARM64未签1.0/build808、双PrivacyInfo/15表135值、Metal/双模型/许可、健康当前内存及旧备份说明五语仅App。两目标实际 `UIRequiredDeviceCapabilities=['arm64']`、`UIDeviceFamily=[1,2]`、无强制healthkit/ATS例外/UIBackgroundModes，支持iPhone/iPad且健康非硬安装条件；实际签名端能力、系统授权和设备UI仍未验，旧来源混合状态/系统备份正式门槛仍不宣称完成。

- **实际App隐私/可访问性候选：** 在真实健康、对话、专注任务/历史和私人文案上标记Apple公开 [privacySensitive](https://developer.apple.com/documentation/SwiftUI/View/privacySensitive%28_%3A%29)，仅真实 [privacy redaction reason](https://developer.apple.com/documentation/swiftui/redactionreasons/privacy) 存在才标准处理敏感内容，特定自定义辅助标签给通用名称。未强制活动画面遮罩、未测试或宣称系统截图/录屏/任务切换器保护，普通视觉和操作不改。长聊天原完整本机消息只在聊天分支LazyVStack与等值视图优化，健康格真实测量保持，Reduce Motion相应改变；源码证据非物理帧率，需真实签名UI、VoiceOver、长回复首行和系统隐私上下文验证。#808已实际向用户交付。

- #809真实两job success、iPhoneOS Release232s、全部旧Mac合成/真实双CPU通过；实包136188333 bytes、1.0/build809 ARM64未签、双privacy/15表135/Metal/双模型许可均过，App实际公开SwiftUI privacySensitive/RedactionReasons/EquatableView链接符号存在，#808为0。实际系统红acted环境/VoiceOver、长对话/输入/首行/帧率和系统截图保护未物理核，不声称此能力或签名/上架已完成。

- 普通时长轮候选仅实际末次定稿/真实生命周期发布当前共享闲置计划，active Start真实原子及owner守卫不变，实际Widget timeline reload不是每个移动输入值，[Apple Keeping a widget up to date](https://developer.apple.com/documentation/widgetkit/keeping-a-widget-up-to-date/) 官方建议限制不必要刷新。健康当前理由候选五语言结构化即时展示、没有额外采样或持久化推断。源和合成Host/设备编译需实证；签名Widget/AppGroup/后台/用户名自评/五语真机切换和真实材料仍待。#809已确认实际交付。

## 提审还必须完成

- [ ] #797仅前台音效与实际绝对时钟；可选系统本机通知已在真实 #798 新Host/设备CI验证编译与本机纯策略；实际系统交付未验证。默认关，仅用户实际确认/系统许可后安排真实倒计时结束单次提示。无网络、任务/健康/聊天或推送注册，声音跟原开关和系统许可，真实交付需签名设备核权限、后台/锁屏、暂停/恢复/手动结束、跨Widget/App及系统免打扰/延迟，不能宣称必达或后台唤醒。

- [ ] Apple Developer 账户、真实团队 ID、App 与扩展的 distribution provisioning/signing、App Group、HealthKit/Live Activities 能力、真实设备签名验证。当前 unsigned IPA 不是可上传 App Store 的签名档案，免费签名不能保证 App Group 跨进程。
- [ ] App Store Connect 产品记录、描述、截图、年龄分级、支持 URL、公开隐私政策 URL、App Privacy 披露与提交时 SDK 要求复核。隐私政策准确说明同意、数据类型、用途、接收方、存储/保留及删除和撤回途径，尤其在线 AI 与健康数据的边界。截图只在用户明确要求时制作；不因这份清单自动启用模拟器。
- [ ] 核实生产 Cloudflare 日志/保留、DeepSeek 隐私/保留、删除请求链路、生产服务认证和配额。不能依赖只按 IP 限流作为商业服务全部保护。正式在线功能仅于实际确实有明确知情同意、经核实策略且通过配置检查时启用。
- [ ] 本轮已实现独立明确确认的本机历史清除、受保护/备份排除的原子存储迁移、失败保留，以及按实际接收方的 v2 明确同意/跨服务历史隔离。真实 Mac Foundation 迁移/清除/损坏及不可写保留、32停靠恢复政策、仅同一接收方 wire 与 Xcode26.6 iPhoneOS Release 已在#791真实CI通过；签名真机核验实际保护/排除属性、断电/锁屏、清除及撤回、以前备份限制与远端数据权利流程仍不可省略。参见 [Worker 与客户端隐私核查](Worker-Privacy-Audit.md)。
- [ ] 实际授权设备验证：计时与后台/重启记录、小组件与灵动岛、健康授权及拒绝、离线模型、在线错误/撤回、真实手势与全部固定动效验收。非模拟器静态检查与编译不等价于这些验证。
- [ ] 准备签名 archive、验证分发包及 App Store Connect 的实际检查结果。用户尚未要求购买或正式发布；不得代替用户付款、上传提交或改 main。

## 官方要求（2026-12-25 核查，正式提审前复核）

- [当前上传最低 Xcode 26 / iOS 26 SDK 要求](https://developer.apple.com/support/upcoming-requirements/requirement-20260428a/)
- [Apple App Store 提交要求](https://developer.apple.com/app-store/submitting/)（2027 年 4 月起 SDK 27 等后续要求，以提交日公告为准）
- [Apple App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)：5.1.2 第三方 AI 的个人数据分享及明确同意，5.1.3 健康数据限制。
- [Apple App Privacy 管理与公开隐私政策](https://developer.apple.com/help/app-store-connect/manage-app-information/manage-app-privacy/)
- [WidgetKit/App Intents 官方交互与进程规则](https://developer.apple.com/documentation/WidgetKit/Adding-interactivity-to-widgets-and-Live-Activities)：LiveActivityIntent 在 App 进程执行；Widget 参数在渲染创建时须赋值，动作结果交由真实共享数据。
- [Privacy Manifest 文件名规范](https://developer.apple.com/documentation/BundleResources/privacy-manifest-files?changes=_9__2)
