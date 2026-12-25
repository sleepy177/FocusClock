# Mori 聊天数据处理与发布前核查（2026-12-25，北京）

本文件依据 5ad1bcad / #781 实际源代码核查及本轮客户端改动，不代表已检查生产账户日志或已发布新的 Worker。正式隐私政策需要与实际部署及用户选择一致，不能把源代码的意图当成服务方的保留承诺。没有调用真实在线聊天、读取用户实际对话或访问任何 API 密钥。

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
