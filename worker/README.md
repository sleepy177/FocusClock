# 沐芽 DeepSeek 安全代理

iOS 客户端不保存 DeepSeek API Key。请求通过 Cloudflare Worker 转发，密钥只保存在 Worker Secret 中。

## 部署

1. 安装 Node.js 与 Wrangler：`npm install -g wrangler`
2. 登录 Cloudflare：`wrangler login`
3. 在本目录执行：`wrangler secret put DEEPSEEK_API_KEY`，在终端提示中粘贴**新生成的** DeepSeek Key。不要把 Key 发到聊天、写进源码或提交到 Git。
4. 执行：`wrangler deploy`
5. Wrangler 会输出 Worker URL，通常形如 `https://zhixu-mori-ai.<你的 workers.dev 子域名>.workers.dev`。
6. 在知序 App 设置中的「沐芽 AI 服务地址」填写该 URL（不要附加 `/chat`）。

健康检查：在浏览器打开 `<Worker URL>/health`，应返回 `{"status":"ok","service":"zhixu-mori-ai"}`。

## 安全与数据处理

- Worker 使用 Cloudflare Rate Limiting：每个来源 IP 每分钟最多 10 次请求。
- 单条消息最多 2,000 字符；单次最多 20 条对话消息、总计最多 10,000 字符；模型输出最多 700 tokens。
- Worker 不写入对话日志，也不将请求体写入响应或分析事件。
- 对话消息会被发送到 DeepSeek API 以生成回复。不要向模型发送密码、支付信息或其他不必要的敏感信息。DeepSeek 仍会按其服务条款和隐私政策处理请求数据。
- Rate Limit 是基础滥用防护，不等同于用户身份认证。正式商业发布前，应进一步加入 Apple App Attest/DeviceCheck 等客户端证明和服务端配额监控。

## 轮换密钥

如果曾经把旧 API Key 发到聊天或提交到仓库，应先在 DeepSeek 控制台撤销旧 Key，再生成新 Key，并重新运行 `wrangler secret put DEEPSEEK_API_KEY`。


## 模型版本

Worker 使用 `deepseek-flash`，并显式关闭思考模式以降低普通陪伴对话的延迟与 token 消耗。模型名称和调用格式按 DeepSeek 当前官方 API 文档设置。
