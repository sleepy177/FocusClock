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

// Match the iOS client ceilings. Bound the decoded provider stream even
// when Content-Length is missing or represents a compressed response.
const MAX_UPSTREAM_BYTES = 128 * 1024;
const MAX_REPLY_UTF16 = 12_000;

function cancelBody(body: ReadableStream<Uint8Array> | null): void {
  if (body) void body.cancel().catch(() => {});
}

async function readBoundedUpstreamJSON(response: Response, signal: AbortSignal): Promise<unknown> {
  const length = response.headers.get("Content-Length");
  if (length !== null && (!/^\d+$/.test(length) || Number(length) > MAX_UPSTREAM_BYTES)) {
    cancelBody(response.body);
    throw new Error("Invalid upstream length");
  }
  if (!response.body) throw new Error("Missing upstream body");
  const reader = response.body.getReader();
  const stopReading = () => { void reader.cancel(signal.reason).catch(() => {}); };
  signal.addEventListener("abort", stopReading, { once: true });
  const decoder = new TextDecoder("utf-8", { fatal: true });
  let received = 0;
  let text = "";
  try {
    while (true) {
      signal.throwIfAborted();
      const { done, value } = await reader.read();
      signal.throwIfAborted();
      if (done) break;
      received += value.byteLength;
      if (received > MAX_UPSTREAM_BYTES) throw new Error("Upstream exceeds byte limit");
      text += decoder.decode(value, { stream: true });
    }
    text += decoder.decode();
    return JSON.parse(text);
  } catch (error) {
    // Cancellation must not prolong the error path if the remote source stalls.
    void reader.cancel().catch(() => {});
    throw error;
  } finally {
    signal.removeEventListener("abort", stopReading);
    reader.releaseLock();
  }
}

function getBoundedReply(value: unknown): string | null {
  if (value === null || typeof value !== "object" || Array.isArray(value)) return null;
  const choices = (value as { choices?: unknown }).choices;
  if (!Array.isArray(choices) || choices.length === 0) return null;
  const message = choices[0]?.message;
  if (message === null || typeof message !== "object" || Array.isArray(message)) return null;
  const content: unknown = message.content;
  if (typeof content !== "string" || content.length > MAX_REPLY_UTF16) return null;
  const reply = content.trim();
  return reply.length > 0 ? reply : null;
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
    try {
      const rate = await env.CHAT_LIMITER.limit({ key: ip });
      if (rate?.success === false) return json({ error: "请求过于频繁，请稍后再试。" }, 429);
      if (rate?.success !== true) return json({ error: "AI 服务暂时不可用，请稍后重试。" }, 503);
    } catch {
      // Fail closed: a missing/unavailable rate limiter must never send paid requests.
      return json({ error: "AI 服务暂时不可用，请稍后重试。" }, 503);
    }

    const contentLengthHeader = request.headers.get("Content-Length");
    if (contentLengthHeader !== null) {
      const declaredLength = Number(contentLengthHeader);
      if (!/^\d+$/.test(contentLengthHeader) || !Number.isSafeInteger(declaredLength) || declaredLength < 0) {
        return json({ error: "Invalid Content-Length." }, 400);
      }
      if (declaredLength > 20_000) {
        return json({ error: "请求内容过长。" }, 413);
      }
    }

    // Bound actual streamed bytes and the upload time, independently of
    // Content-Length. Cancel a stalled/oversized body without waiting on
    // the remote sender; it must never lead to an upstream model request.
    let rawBody: string;
    const uploadTimeout = AbortSignal.timeout(10_000);
    try {
      if (!request.body) return json({ error: "Request body is required." }, 400);
      const reader = request.body.getReader();
      const stopReading = () => { void reader.cancel(uploadTimeout.reason).catch(() => {}); };
      uploadTimeout.addEventListener("abort", stopReading, { once: true });
      try {
        const decoder = new TextDecoder("utf-8", { fatal: true });
        let byteLength = 0;
        let text = "";
        while (true) {
          uploadTimeout.throwIfAborted();
          const { done, value } = await reader.read();
          uploadTimeout.throwIfAborted();
          if (done) break;
          byteLength += value.byteLength;
          if (byteLength > 20_000) {
            void reader.cancel().catch(() => {});
            return json({ error: "请求内容过长。" }, 413);
          }
          text += decoder.decode(value, { stream: true });
        }
        rawBody = text + decoder.decode();
      } catch (error) {
        void reader.cancel().catch(() => {});
        throw error;
      } finally {
        uploadTimeout.removeEventListener("abort", stopReading);
        reader.releaseLock();
      }
    } catch {
      if (uploadTimeout.aborted) return json({ error: "请求上传超时，请稍后重试。" }, 408);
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
    const wireMessages: ChatMessage[] = [];
    for (const message of messages) {
      if (!message || typeof message !== "object" || Array.isArray(message) ||
          (message.role !== "user" && message.role !== "assistant") ||
          typeof message.content !== "string" || message.content.trim().length === 0 ||
          message.content.length > 2_000) {
        return json({ error: "消息格式无效或单条消息过长。" }, 400);
      }
      totalChars += message.content.length;
      // The native app's WireMessage contains only these two fields. Never
      // forward arbitrary client fields (metadata, identifiers, health data,
      // tool arguments) even if an older or modified client includes them.
      wireMessages.push({ role: message.role, content: message.content });
    }
    if (totalChars > 10_000 || wireMessages[wireMessages.length - 1].role !== "user") {
      return json({ error: "对话内容过长或格式无效。" }, 400);
    }

    const timeout = AbortSignal.timeout(35_000);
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
          messages: [{ role: "system", content: SYSTEM_PROMPT }, ...wireMessages],
          stream: false,
          temperature: 0.7,
          max_tokens: 700,
        }),
        // Bound provider latency so the app never waits indefinitely.
        signal: timeout,
      });

      if (!upstream.ok) {
        // Expose only the upstream status, never the provider response body or credentials.
        console.error("DeepSeek upstream returned HTTP", upstream.status);
        cancelBody(upstream.body);
        return json({
          error: `模型服务暂时不可用（上游 HTTP ${upstream.status}）。请检查 DeepSeek API 凭据与账户状态。`,
        }, 502);
      }

      const result = await readBoundedUpstreamJSON(upstream, timeout);
      const reply = getBoundedReply(result);
      if (!reply) return json({ error: "模型暂时没有生成回复。" }, 502);
      return json({ reply });
    } catch (error) {
      if (timeout.aborted || (error instanceof Error && error.name === "TimeoutError")) {
        return json({ error: "模型服务响应超时，请稍后重试。" }, 504);
      }
      return json({ error: "连接模型服务失败，请检查服务配置后重试。" }, 502);
    }
  },
};
