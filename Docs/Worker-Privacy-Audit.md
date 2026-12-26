# Mori 聊天数据处理与发布前核查（2026-12-25，北京）

本文件依据 5ad1bcad / #781 实际源代码核查及本轮客户端改动，不代表已检查生产账户日志或已发布新的 Worker。正式隐私政策需要与实际部署及用户选择一致，不能把源代码的意图当成服务方的保留承诺。没有调用真实在线聊天、读取用户实际对话或访问任何 API 密钥。

## 2026-12-27 03:00 · 生产部署触发器的独立安全候选（没有启用）

- 实际仓库原 `deploy-mori-worker.yml` 对 `work/**` 的 worker 变更推送会更新密钥、部署并调用真实聊天 smoke test。为避免未来改源码误上线，独立 [review/mori-response-guard](https://github.com/sleepy177/FocusClock/tree/review/mori-response-guard) 已再追加 `22d4037cf1f0d1543df8987f5a99befe1e18c667`：移除候选push生产触发，只保手动明确布尔确认+精确review commit SHA；独立无密钥的69项本地mock入口测试先通过，才允许部署job进入 `mori-production` 环境。该环境的实际审批/secret保护需账号持有人另外配置，不声称已经启用。没有改变main或work的现有workflow，不合并或运行；当前真实review push runs为空。
- 实际本地YAML结构解析、108组明确条件模型、两个Bash/Node脚本语法及69项原功能检查通过；并非真正GitHub Actions运行。对照 [GitHub官方workflow语法](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax#onworkflow_dispatchinputs) 的布尔inputs和默认分支条件。未来上线需明确授权、检查实际默认分支/环境和当前审核SHA、真实模型隐私和全局配额，不能因源码候选即可代部署。#828仍是最新已交付IPA。

## 2026-12-27 02:30 · 线上数据最小化与请求上传边界（独立候选，未部署）

- 当前 iOS 实际 `MoriAIService.swift` 的 `WireMessage` 只编码 role/content。原 Worker 对合法 role/content 对象直接展开入上游，若变更客户端意外携带附加设备、健康、工具参数等字段，会一并转发。已在同一独立 [review/mori-response-guard](https://github.com/sleepy177/FocusClock/tree/review/mori-response-guard) 追加源 `9a7e5d8a5f97b5c50d1a378c8f0232257e05a120`，重建有明确白名单的 role/content 对象（正文用户自愿输入不被默默删除）；现有 iOS 请求合同不变。请求读取另外设实际 UTF-8 20,000 字节及10秒上传上界、取消逾期流；超时/异常不访问模型。原响应限幅与限流异常安全503保留。
- Node24调用真实Worker入口、合成流及mock provider 69/69通过，验证额外字段没发出、精确字节边界、无长度/短假长度、分段UTF-8、异常字段与恶意长度、停滞的上传和上游响应主动取消。无真实网络/真实密钥/用户数据。该非work审查分支实际push runs为空；正式部署需独立明确授权。#828仍是最新已交付设备包。

## 2026-12-27 02:03 · Mori 服务端响应防护独立候选（未部署）

- 当前 #828 iOS 客户端及已交付 IPA 不变。实际旧源 `worker/src/index.ts`（blob c5a153e0ef4307d61f38122d02a59540c5ddf8e4）曾直接使用 upstream.json()，成功上游响应缺少服务端读取上界；限流 binding 抛错时未明确处理。新增独立审查 [候选 `review/mori-response-guard`](https://github.com/sleepy177/FocusClock/tree/review/mori-response-guard)，源 commit `32d558648f47b9d3d2cff314c045b5778fb61dc8`。逐字节原始源匹配后，实际通过 Node 24 的 Worker fetch 入口进行合成 mock 测试：52/52 实际通过，128 KiB 流式解码上界、12,000 UTF-16 单位正文上界、异常 JSON/UTF-8/非字符串、超长/假Content-Length、真实延迟流模拟取消/超时、限流错误/失败不调用上游、原输入验证和无缓存响应。未使用生产密钥、未联网调用外部模型，非真实 Cloudflare 运行。
- **实际工作流边界：** `.github/workflows/deploy-mori-worker.yml` 在 `work/**` 的 worker/ 推送时自动部署、更新密钥并真实生产聊天 smoke test。因此候选故意只在 `review/` 分支保存，未提交到工作分支，已确认该候选没有 push workflow run；本次工作分支仅文档，不触发部署/IPA。未经单独生产上线授权不得合并/触发该流程。仍需全局费用/身份准入、生产保护与供应商真实留存政策，不能把此次限制当成所有上线阻断解除。

## 12 月 26 日 · 设备端真实CPU模型检查与私有对话事务（#804真实通过）

- 本机仍只使用既有本地BGE中英文意图编码器及已授权/可用的专注行为统计，不上传本机消息、不读健康原始数据。新增验收仅用独立macOS CPU Host.app、原固定模型及合成语句，非用户设备推理或线上测试；未更换模型、源权重或服务。#804真实Mac CPU中文512维cosine1.0与英文384维cosine0.99999964、已知意图/域外/权限和私有文件54合成均过，设备Release及实包136109051 bytes核验通过。不得推断实际iPhone NE/GPU、生产服务或旧备份处理。
- 新私有对话文件先保护、真实字节核验、FileHandle同步数据/关闭成功才原子替换；同步失败不动原权威/旧重复偏好。只在有效权威读/成功提交后尽力清已知暂存拷贝，损坏/不可读不清，显式清除仍须成功才显示结果。只本机现时文件，不承诺掉电级持久、旧备份或远端副本消失。CoreML错误不显示原始本机路径/技术细节、当前五语明确不会自动联网。

## 12 月 26 日 · 真实客户端有界接收与服务上线额外门槛（#802已通过设备编译/合成宿主）

- 客户端改用 [URLSession.bytes](https://developer.apple.com/documentation/foundation/urlsession/bytes%28for%3Adelegate%3A%29) 128KiB实际解码字节硬边界、原始回复12,000 UTF-16单元。已知过大的声明或第一个越界字节即取消Task；不会以未完成回复覆盖/污染聊天历史。非2xx只认HTTP状态，不解析/展示服务返回的任意error内容，新本地译文为五种支持语言。新的成功回复仍由服务生成。自定义端点功能、实际同意/撤回/本机模式隔离与取消结果守卫不变。
- Apple [ephemeral 配置](https://developer.apple.com/documentation/foundation/urlsessionconfiguration/ephemeral) 默认不写磁盘但仍可在进程内保有状态。本轮实际关闭 `httpShouldSetCookies`、`httpCookieStorage`、`urlCredentialStorage`、`urlCache` 和每请求cookie；[credential store nil](https://developer.apple.com/documentation/foundation/urlsessionconfiguration/urlcredentialstorage)、[cache nil](https://developer.apple.com/documentation/foundation/urlsessionconfiguration/urlcache) 为官方机制。无新身份数据、凭据、后台上传或信任绕过。取消本机接收并不回收服务已经接收的消息。
- 直接读当前协议源 `worker/src/index.ts`：GET `/health` 无条件返回 `status=ok`，实际不尝试查询上游或秘密配置，故不能以此端点成功证明生产LLM已可用。POST `/chat` 仅实际按CF-Connecting-IP约10/60s限制，没有可证的客户端准入或全局每日/每用户费用上限；此不是生产安全完成。公网分发须另行授权并验证可行服务端身份/滥用与整体预算控制（不能用客户端内嵌密钥），还有实际Cloudflare/DeepSeek日志、留存、合规授权、用户权利与必要的生产正常回复实证。没有改动/触发部署、读取账户/秘密、真实探测或调用DeepSeek。当前代码和小型纯Foundation回归不构成在线可用保证。#802 source 85549e0/run51828681304 Mac实际67合成回复边界/取消通过且iPhoneOS Release真实成功，独立实包136107068 bytes校验及五种实际App错误译文确认；没有对真实服务发任何请求。

## 设备端数据与用户控制

- Mori 读取/展示健康数据需独立 HealthKit 权限；真实离线助手接收用户设备端问题、近七日专注汇总/中断数/待办数，不读取健康数据，不发网络聊天。在线请求没有自动附带健康、专注、任务、设备记录；但用户主动输入的文本自身可能包含个人资料，不能声称其中绝无敏感信息。
- 旧 `mori.chat.conversation.v1` 是子界面 UserDefaults JSON，可能随之前的系统备份保留，且旧页面离开后保存归属不稳定。新父级单一归属把成功读出的旧记录迁移为 `Application Support/MoriPrivateHistory/conversation-v2.json`；iOS 文件及目录显式 Data Protection `completeUntilFirstUserAuthentication`（启动后首次解锁前不可读，并非锁屏后全程不可访问），目录和每次原子替换的待提交文件设置备份排除。只在新受保护内容校验及同目录原子 rename 实际成功后删除旧重复偏好；旧损坏/不可读和写失败不以空数据覆盖。真实iOS属性须在签名真机验收；宿主仅验证真实纯Foundation迁移/文件事务。
- 本机对话直到用户明确清除才删除；设置提供独立本地清除按钮和破坏性确认。确认后提交权威空文件并清理已知旧副本、未提交临时记录及当前未发送草稿；取消晚到结果，避免重新生成已清的记录。专注/任务/健康记录、角色外观和在线授权不被改动。清除此设备不是擦除以前系统备份或远端收到的任何 copy；没有服务器删除 API 的确证。必要时制定支持渠道来处理访问/删除/副本请求，不自动处理实际用户历史。
- 旧授权文案未说明真实 IP/连接处理、自定义接收服务和保留不确定性。v2 仅在用户主动在线发送或重试时重新明确同意该实际规范 HTTPS endpoint。显示精确接收地址、默认 Cloudflare Worker → DeepSeek 链，明确自定义服务后端/转交/保留不可验证，IP与连接元数据可能被网络服务处理，用户可拒绝继续使用设备端或撤回。一次授权不会转给其他服务。撤回停止新的在线发送和本机在途结果；无法保证服务器撤销已收到的数据。
- 线上 wire 只有 `role` / `content`；新的本地 message ID / provenance 不进入网络。既有设备端、本机模式、旧无已知接收方和其他服务的历史保留在设备但不自动带到请求。最近上下文仅用同一规范接收方已经明确发送的线上消息（最多20条；现行UTF-16与UTF-8体积限制继续）。如果用户明确选择重试，按本次同意发送其指定的最后一条；不附带其他服务历史。URLSession禁止重定向重放，未获新许可不上传历史。

## Worker 生产侧事实和未知

- 已实际读取 `worker/src/index.ts`：使用 Cloudflare `CF-Connecting-IP` 为 `CHAT_LIMITER` key；`worker/wrangler.toml` 配置10次/60秒。Cloudflare 官方 [Rate Limiting](https://developers.cloudflare.com/workers/runtime-apis/bindings/rate-limit/) 明确限流按运行位置、本地计数是近似而非严格全局，来源IP多人共享，不等价于身份验证/全局每人配额。商业发布需经过独立认证/服务端配额设计（如 Apple App Attest/DeviceCheck 与服务账户约束）；当前仅基础滥用保护。
- 代码未主动记录请求正文或健康数据；唯一相关日志 `console.error("DeepSeek upstream returned HTTP", upstream.status)` 只含状态码。但 Cloudflare 官方 [Workers Logs](https://developers.cloudflare.com/workers/observability/logs/workers-logs/) 说明 invocation logs 可能包含请求/响应元数据、连接IP等，且新 Worker 默认可能启用观测；当前仓库 wrangler.toml 没有明确 observability 配置，因此**不能推出生产零日志、实际保留时间/访问权限/地区**。需要由账户拥有者核对 Cloudflare Dashboard 实际 Logs/Traces/采样/出口/保留、访问权限和删除流程，按必要性减少字段、关闭不需要的采集；不要把聊天正文、凭据或标识写入日志。未执行或更改生产配置。
- Worker 实际向 DeepSeek 的 HTTPS `/chat/completions` 转交验证后的消息，API key 仅 Worker secret。第三方 [Multi-round Conversation](https://api-docs.deepseek.com/guides/multi_round_chat/) 的无状态上下文说明不是不保存/不训练/零保留承诺。2026-04-29 生效的 [DeepSeek Open Platform Terms](https://cdn.deepseek.com/policies/en-US/deepseek-open-platform-terms-of-service.html) 3.3 / 5.5 与 [DeepSeek Privacy Policy](https://cdn.deepseek.com/policies/en-US/deepseek-privacy-policy.html) 明确区分开发者提供的下游应用用户个人数据；消费端隐私政策不自动覆盖。正式发布前需核实实际API服务约定、保留/训练选择、跨境处理/删除与合作方式并对用户准确说明。当前不声明零保留，既不能把设备清除说成云删除，也不能凭仓库推断生产实际账户选项。
- 目前 Worker 部署 workflow 对 work/** 的 worker/** 或自身workflow推送会自动保存Secret、发布并实际调用一次模型烟测，本轮没有改任何这些路径或运行部署。任何生产观测配置/服务端认证或发布改动需独立明确授权；本轮仅客户端与文档。

## Apple 提审相应前提

按 [Apple Review Guidelines 5.1](https://developer.apple.com/app-store/review/guidelines/) 和 [Generative AI HIG](https://developer.apple.com/design/human-interface-guidelines/generative-ai) 在实际在线发送前披露第三方接收方和取得明确同意。Apple [File Protection](https://developer.apple.com/documentation/foundation/fileprotectiontype/completeuntilfirstuserauthentication) 和 [Backup exclusion](https://developer.apple.com/documentation/foundation/urlresourcekey/isexcludedfrombackupkey) 提供上述原生机制；不声称历史备份能被自动擦除。AppStore Connect 的公开隐私 URL、数据披露（包括实际是否保留 IP/连接数据、具体目的/关联方式）、支持和服务方权利请求流程应如实核对；仅源码无日志不是生产或审核通过证据。当前 unsigned IPA 不可直接提审。

## 12 月 25 日 23:47 · 当前客户端在线撤回/切换与实际说明更新（12/26 00:06 #797 真实 Mac Host及设备CI通过）

- 初始偏好实际是在线模式选项（不是默认本机），但规范服务同意必需，无授权不发送。设备端建议独立可选、无自动网络fallback。当前根提交/发送/收到异步结果写入前都必须符合实际模式、当前规范接收方及同意；设置换接收方须再次同意，切本机/撤回/换不同服务取消旧不兼容在线任务并令其ID失效。不能回收服务已收到内容。
- 设置恒有可展开真实隐私说明，用户可查看当前实际接收方处理、不确定留存、Health用途和停止、历史保护与备份限制；既有撤销与本地清除保持。它不是已发布公开隐私政策，Apple 5.1.1 实际链接及合作方留存/保护/权利请求机制是正式 gate。实际资料候选见 [AppStore-Submission-Draft.md](AppStore-Submission-Draft.md)。无网络测试/用户真实对话/密钥/Worker部署。
