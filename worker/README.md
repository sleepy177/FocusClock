# 沐芽 DeepSeek 安全代理

iOS 客户端不保存 DeepSeek API Key。请求通过 Cloudflare Worker 转发，密钥只保存在 Worker Secret 中。

## 本地源码回归（不部署、不访问外部模型）

在仓库根目录使用 Node.js 24（或支持 TypeScript type stripping 的 Node.js 22.13+）：

```sh
node --experimental-strip-types --test worker/tests/response-guard.test.mjs
```

测试以合成请求及本地 mock upstream 调用实际 Worker fetch 入口，不使用真实密钥/网络。检查请求实际流式最多20,000字节、10秒上传截止、只投递现有客户端WireMessage的role/content两字段（额外健康/设备/工具字段不转发），流式解码响应最多128 KiB、返回字符串最多12,000个UTF-16码元、严格UTF-8、JSON结构、超限/断流/超时取消和限流不可用时禁止访问上游。

仓库工作分支 `work/**` 的 worker 变更会触发现有自动部署和生产聊天 smoke test。本源码候选仅位于独立审查分支；上线批准前不要合并到该分支、执行部署或生产测试。审查分支另备候选手动部署门槛：不监听push，只有明确手动确认且填写精确已审核commit SHA，独立无secret合成测试成功后才允许进入mori-production环境。该环境需账号持有人实际配置保护与密钥，不能将候选YAML误当成已配置审批。本地回归不证明实际 Cloudflare/DeepSeek、身份准入或全局配额。

## 部署

1. 安装 Node.js 与 Wrangler：`npm install -g wrangler`
2. 登录 Cloudflare：`wrangler login`
3. 在本目录执行：`wrangler secret put DEEPSEEK_API_KEY`，在终端提示中粘贴**新生成的** DeepSeek Key。不要把 Key 发到聊天、写进源码或提交到 Git。
4. 执行：`wrangler deploy`
5. Wrangler 会输出 Worker URL，通常形如 `https://zhixu-mori-ai.<你的 workers.dev 子域名>.workers.dev`。
6. 在知序 App 设置中的「沐芽 AI 服务地址」填写该 URL（不要附加 `/chat`）。

健康检查：在浏览器打开 `<Worker URL>/health`，应返回 `{"status":"ok","service":"zhixu-mori-ai"}`。

## 安全与数据处理

- Worker 使用 Cloudflare Rate Limiting：每个来源 IP 每分钟最多 10 次请求。限流拒绝返回429，绑定异常或结果无效返回503，不调用付费上游。
- 单条消息最多 2,000 字符；单次最多 20 条对话消息、总计最多 10,000 字符；模型输出最多 700 tokens；候选 Worker 对解码上游响应限制128 KiB、正文字符串最多12,000个UTF-16码元。
- Worker 不写入对话日志，也不将请求体写入响应或分析事件。
- 对话消息会被发送到 DeepSeek API 以生成回复。不要向模型发送密码、支付信息或其他不必要的敏感信息。DeepSeek 仍会按其服务条款和隐私政策处理请求数据。
- Rate Limit 是基础滥用防护，不等同于用户身份认证。正式商业发布前，应进一步加入 Apple App Attest/DeviceCheck 等客户端证明和服务端配额监控。

## 轮换密钥

如果曾经把旧 API Key 发到聊天或提交到仓库，应先在 DeepSeek 控制台撤销旧 Key，再生成新 Key，并重新运行 `wrangler secret put DEEPSEEK_API_KEY`。


## 模型版本

Worker 使用 `deepseek-flash`，并显式关闭思考模式以降低普通陪伴对话的延迟与 token 消耗。模型名称和调用格式按 DeepSeek 当前官方 API 文档设置。
