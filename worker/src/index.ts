interface Env {
  DEEPSEEK_API_KEY: string;
  CHAT_LIMITER: {
    limit(options: { key: string }): Promise<{ success: boolean }>;
  };
}

interface ChatMessage {
  role: "user" | "assistant";
  content: string;
}

const SYSTEM_PROMPT = `你是沐芽，知序（FocusClock）里的长期专注伙伴。你的表达安静、温暖、清晰，有生命感，像一位默契可靠的伙伴，而不是监工、客服或机械语音助手。

行为原则：
- 先理解用户当下真正需要什么，再给简洁、具体、可执行的回应。
- 用户专注时保持克制；用户主动交流时认真倾听，不说教、不催促、不制造负罪感。
- 不虚构用户的健康数据、专注记录、个人经历或应用状态。你只能使用本轮对话中明确提供的信息。
- 不声称自己能在后台持续监控用户，也不声称已执行未实际执行的操作。
- 涉及健康问题时提供一般信息，不作诊断；遇到紧急危险建议联系当地急救或专业人员。
- 默认使用用户当前使用的语言；中文表达自然、直接，避免模板化套话。
- 回答优先简明；复杂问题再分点说明。`;

function json(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      "Content-Type": "application/json; charset=utf-8",
      "Cache-Control": "no-store",
      "X-Content-Type-Options": "nosniff",
    },
  });
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);
    if (request.method === "GET" && url.pathname === "/health") {
      return json({ status: "ok", service: "zhixu-mori-ai" });
    }
    if (request.method !== "POST" || url.pathname !== "/chat") {
      return json({ error: "Not found" }, 404);
    }
    if (!env.DEEPSEEK_API_KEY) {
      return json({ error: "AI service is not configured." }, 503);
    }

    const ip = request.headers.get("CF-Connecting-IP") || "unknown";
    const rate = await env.CHAT_LIMITER.limit({ key: ip });
    if (!rate.success) {
      return json({ error: "请求过于频繁，请稍后再试。" }, 429);
    }

    const contentLengthHeader = request.headers.get("Content-Length");
    if (contentLengthHeader !== null) {
      const declaredLength = Number(contentLengthHeader);
      if (!Number.isFinite(declaredLength) || declaredLength < 0) {
        return json({ error: "Invalid Content-Length." }, 400);
      }
      if (declaredLength > 20_000) {
        return json({ error: "请求内容过长。" }, 413);
      }
    }

    // Enforce the byte limit while reading; Content-Length may be absent or invalid.
    let rawBody: string;
    try {
      if (!request.body) return json({ error: "Request body is required." }, 400);
      const reader = request.body.getReader();
      const chunks: Uint8Array[] = [];
      let byteLength = 0;
      while (true) {
        const { done, value } = await reader.read();
        if (done) break;
        byteLength += value.byteLength;
        if (byteLength > 20_000) {
          await reader.cancel();
          return json({ error: "请求内容过长。" }, 413);
        }
        chunks.push(value);
      }
      const bytes = new Uint8Array(byteLength);
      let offset = 0;
      for (const chunk of chunks) {
        bytes.set(chunk, offset);
        offset += chunk.byteLength;
      }
      rawBody = new TextDecoder("utf-8", { fatal: true }).decode(bytes);
    } catch {
      return json({ error: "Invalid request body." }, 400);
    }

    let body: unknown;
    try {
      body = JSON.parse(rawBody);
    } catch {
      return json({ error: "Invalid JSON body." }, 400);
    }
    if (body === null || typeof body !== "object" || Array.isArray(body)) {
      return json({ error: "JSON body must be an object." }, 400);
    }

    const messages = (body as { messages?: ChatMessage[] }).messages;
    if (!Array.isArray(messages) || messages.length < 1 || messages.length > 20) {
      return json({ error: "消息数量无效。" }, 400);
    }

    let totalChars = 0;
    for (const message of messages) {
      if (!message || !["user", "assistant"].includes(message.role) ||
          typeof message.content !== "string" || message.content.trim().length === 0 ||
          message.content.length > 2_000) {
        return json({ error: "消息格式无效或单条消息过长。" }, 400);
      }
      totalChars += message.content.length;
    }
    if (totalChars > 10_000 || messages[messages.length - 1].role !== "user") {
      return json({ error: "对话内容过长或格式无效。" }, 400);
    }

    try {
      const upstream = await fetch("https://api.deepseek.com/chat/completions", {
        method: "POST",
        headers: {
          "Authorization": `Bearer ${env.DEEPSEEK_API_KEY}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          model: "deepseek-flash",
          thinking: { type: "disabled" },
          messages: [{ role: "system", content: SYSTEM_PROMPT }, ...messages],
          stream: false,
          temperature: 0.7,
          max_tokens: 700,
        }),
        // Bound provider latency so the app never waits indefinitely.
        signal: AbortSignal.timeout(35_000),
      });

      if (!upstream.ok) {
        // Expose only the upstream status, never the provider response body or credentials.
        console.error("DeepSeek upstream returned HTTP", upstream.status);
        return json({
          error: `模型服务暂时不可用（上游 HTTP ${upstream.status}）。请检查 DeepSeek API 凭据与账户状态。`,
        }, 502);
      }

      const result = await upstream.json() as {
        choices?: Array<{ message?: { content?: string } }>;
      };
      const reply = result.choices?.[0]?.message?.content?.trim();
      if (!reply) return json({ error: "模型暂时没有生成回复。" }, 502);
      return json({ reply });
    } catch (error) {
      if (error instanceof Error && error.name === "TimeoutError") {
        return json({ error: "模型服务响应超时，请稍后重试。" }, 504);
      }
      return json({ error: "连接模型服务失败，请检查服务配置后重试。" }, 502);
    }
  },
};
