import Foundation

enum MoriChatPhase: String, Codable, Equatable {
    case idle
    case thinking
    case responding
    case failed
    case cancelled
}

/// A restrained whole-character motion profile for the thinking presentation.
/// Energy bands tune rhythm only; they never become chat states.
struct MoriThinkingMotionProfile: Equatable {
    let breathingFrequency: Double
    let breathingAmplitude: Double
    let tiltFrequency: Double
    let tiltAmplitudeDegrees: Double

    static func forBand(_ energyBand: MoriEnergyBand) -> MoriThinkingMotionProfile {
        switch energyBand {
        case .low:
            return .init(breathingFrequency: 0.46, breathingAmplitude: 0.0035,
                         tiltFrequency: 0.19, tiltAmplitudeDegrees: 0.22)
        case .balanced:
            return .init(breathingFrequency: 0.62, breathingAmplitude: 0.0055,
                         tiltFrequency: 0.29, tiltAmplitudeDegrees: 0.38)
        case .high:
            return .init(breathingFrequency: 0.78, breathingAmplitude: 0.0075,
                         tiltFrequency: 0.39, tiltAmplitudeDegrees: 0.55)
        }
    }
}

// Assistant output uses a small readable Markdown surface in native Text.
// Keep original conversation data untouched for persistence / requests.
enum MoriMarkdownDisplay {
    static func formatted(_ source: String) -> AttributedString {
        var inCodeFence = false
        let lines = source.components(separatedBy: "\n").map { line -> String in
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("```") {
                inCodeFence.toggle()
                return line
            }
            guard !inCodeFence else { return line }
            if line.hasPrefix("- ") || line.hasPrefix("* ") {
                return "• " + String(line.dropFirst(2))
            }
            return line
        }
        let display = lines.joined(separator: "\n")
        return (try? AttributedString(
            markdown: display,
            options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        )) ?? AttributedString(display)
    }
}

enum MoriAIServiceError: LocalizedError, Equatable {
    case invalidEndpoint
    case invalidResponse
    case redirected
    case httpStatus(Int)
    case emptyReply
    case messageTooLong
    case responseTooLarge
    case timeout
    case network

    // The app renders this typed failure in its currently selected language.
    // Keep a predictable fallback for diagnostics; never expose remote error text.
    var errorDescription: String? {
        switch self {
        case .invalidEndpoint:
            return "Mori AI 服务地址无效。请在设置中填写 HTTPS Worker 地址。"
        case .invalidResponse:
            return "Mori AI 服务暂时无法处理请求，请稍后重试。"
        case .redirected:
            return "Mori AI 服务地址已重定向。为保护对话隐私，消息没有转发。"
        case .httpStatus(let status):
            return "Mori AI 服务请求失败（HTTP \(status)）。"
        case .messageTooLong:
            return "单条消息过长，请缩短后重试。"
        case .emptyReply:
            return "Mori 暂时没有生成回复，请再试一次。"
        case .responseTooLarge:
            return "Mori 收到的回复过大，请尝试缩短问题后重试。"
        case .timeout:
            return "Mori 这次思考超时了，网络或模型服务响应较慢。请重试。"
        case .network:
            return "暂时无法连接 Mori AI 服务，请检查网络后重试。"
        }
    }
}

/// Bound both the decoded bytes and UTF-16 text before JSON/Markdown can
/// allocate further memory or the reply reaches persistent chat history.
/// Unknown or compressed lengths still pass through the actual byte counter.
struct MoriReplyBuffer {
    static let maximumBodyBytes = 128 * 1_024
    static let maximumReplyUnits = 12_000
    private(set) var data = Data()

    init(declaredLength: Int64) throws {
        guard declaredLength <= Int64(Self.maximumBodyBytes) else {
            throw MoriAIServiceError.responseTooLarge
        }
        if declaredLength > 0 { data.reserveCapacity(Int(declaredLength)) }
    }

    mutating func append(_ byte: UInt8) throws {
        guard data.count < Self.maximumBodyBytes else {
            throw MoriAIServiceError.responseTooLarge
        }
        data.append(byte)
    }
}

/// Chat consent is granted for the configured HTTPS endpoint. Never allow
/// URLSession to silently replay a message body at a redirected destination.
final class MoriChatRedirectDelegate: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest,
                    completionHandler: @escaping @Sendable (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

/// Separate actual local capability from permission. The stored legacy
/// manual-mode recipient consent is insufficient for automatic escalation:
/// it additionally needs the exact new scope's explicit authorization.
enum MoriAutomaticRoutingPolicy {
    enum Route: Equatable { case local, requestConsent(String), online(String) }

    static func route(canAnswerLocally: Bool, localOnly: Bool, configuredEndpoint: String,
                      consentedEndpoint: String, automaticConsentEndpoint: String) -> Route {
        guard !canAnswerLocally, !localOnly,
              let recipient = try? MoriAIService.normalizedChatURL(endpoint: configuredEndpoint).absoluteString else { return .local }
        guard recipient == consentedEndpoint, recipient == automaticConsentEndpoint else { return .requestConsent(recipient) }
        return .online(recipient)
    }

    static func permitsOnline(localOnly: Bool, recipient: String?, configuredEndpoint: String,
                              consentedEndpoint: String, automaticConsentEndpoint: String) -> Bool {
        guard let recipient, recipient == automaticConsentEndpoint else { return false }
        return MoriAIService.permitsOnlineRequest(localMode: localOnly, messageRecipient: recipient,
            configuredEndpoint: configuredEndpoint, consentedEndpoint: consentedEndpoint)
    }
}

enum MoriAIService {
    static let defaultEndpoint = "https://zhixu-mori-ai.zhixu-mori.workers.dev/chat"

    private static let redirectDelegate = MoriChatRedirectDelegate()
    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 40
        configuration.timeoutIntervalForResource = 45
        configuration.waitsForConnectivity = false
        // Ephemeral alone still permits in-memory cookies, credentials and
        // caching across requests. Consent is scoped to this exact endpoint
        // and its explicit JSON body, never implicit browser-style state.
        configuration.httpShouldSetCookies = false
        configuration.httpCookieAcceptPolicy = .never
        configuration.httpCookieStorage = nil
        configuration.urlCredentialStorage = nil
        configuration.urlCache = nil
        return URLSession(configuration: configuration, delegate: redirectDelegate, delegateQueue: nil)
    }()

    private struct WireMessage: Encodable {
        let role: String
        let content: String
    }

    private struct RequestBody: Encodable {
        let messages: [WireMessage]
    }

    private struct ResponseBody: Decodable {
        let reply: String?
    }

    // Match the Worker's JavaScript UTF-16 limits and UTF-8 body limit.
    // A previous long model reply must never poison every subsequent request.
    static let maximumMessageUnits = 2_000
    static func canSend(_ message: String) -> Bool {
        let trimmed = message.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && trimmed.utf16.count <= maximumMessageUnits
    }

    /// The actual current mode and canonical recipient must agree with the
    /// specific recorded message and explicit consent, not merely with a
    /// previously approved service or a cached view value.
    static func permitsOnlineRequest(localMode: Bool, messageRecipient: String?,
                                     configuredEndpoint: String, consentedEndpoint: String) -> Bool {
        guard !localMode, let recipient = messageRecipient,
              let actual = try? normalizedChatURL(endpoint: configuredEndpoint).absoluteString else { return false }
        return recipient == actual && consentedEndpoint == actual
    }

    static func makeRequestBody(messages: [MoriChatMessage], recipientEndpoint: String) throws -> Data {
        let recipient = try normalizedChatURL(endpoint: recipientEndpoint).absoluteString
        guard let latest = messages.last, latest.role == "user", !latest.localOnly,
              latest.recipientEndpoint == recipient else {
            throw MoriAIServiceError.invalidResponse
        }
        // Native composer already trims before committing. A migrated or
        // corrupt historical user record must not bypass the wire budget by
        // surrounding a short draft with arbitrarily large whitespace.
        guard latest.content.utf16.count <= maximumMessageUnits else {
            throw MoriAIServiceError.messageTooLong
        }
        guard canSend(latest.content) else { throw MoriAIServiceError.invalidResponse }

        // Preserve the new user message verbatim. Older history is optional;
        // skip invalid entries and shorten overlong historical text by whole
        // characters so emoji and composed characters remain valid.
        // Local-only, older untagged or other-recipient history is never
        // forwarded, even after the user approves a different service.
        var recentMessages: [WireMessage] = messages.dropLast().filter {
            !$0.localOnly && $0.recipientEndpoint == recipient
        }.suffix(19).compactMap { message in
            guard ["user", "assistant"].contains(message.role) else { return nil }
            var units = 0
            let prefix = message.content.prefix { character in
                let next = units + String(character).utf16.count
                guard next <= maximumMessageUnits else { return false }
                units = next
                return true
            }
            let content = String(prefix)
            guard !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
            return WireMessage(role: message.role, content: content)
        }
        recentMessages.append(WireMessage(role: latest.role, content: latest.content))
        let encoder = JSONEncoder()
        while true {
            let data = try encoder.encode(RequestBody(messages: recentMessages))
            let totalUnits = recentMessages.reduce(0) { $0 + $1.content.utf16.count }
            if totalUnits <= 10_000, data.count <= 20_000 { return data }
            guard recentMessages.count > 1 else { throw MoriAIServiceError.messageTooLong }
            recentMessages.removeFirst()
        }
    }

    static func normalizedChatURL(endpoint: String) throws -> URL {
        let trimmed = endpoint.trimmingCharacters(in: .whitespacesAndNewlines)
        guard var components = URLComponents(string: trimmed),
              components.scheme?.lowercased() == "https",
              let host = components.host, !host.isEmpty,
              components.user == nil, components.password == nil else {
            throw MoriAIServiceError.invalidEndpoint
        }

        components.scheme = "https"
        components.host = host.lowercased()
        if components.port == 443 { components.port = nil }
        let normalizedPath = components.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        if normalizedPath == "chat" || normalizedPath.hasSuffix("/chat") {
            components.path = "/" + normalizedPath
        } else {
            components.path = normalizedPath.isEmpty ? "/chat" : "/" + normalizedPath + "/chat"
        }
        components.query = nil
        components.fragment = nil
        guard let url = components.url else { throw MoriAIServiceError.invalidEndpoint }
        return url
    }

    /// A private or third-party service can return arbitrary error text.
    /// Use only the HTTP status; do not read, log or present its error body.
    static func validateReplyStatus(_ status: Int) throws {
        guard !(300..<400).contains(status) else {
            throw MoriAIServiceError.redirected
        }
        guard (200..<300).contains(status) else {
            throw MoriAIServiceError.httpStatus(status)
        }
    }

    static func decodeReply(_ data: Data) throws -> String {
        guard data.count <= MoriReplyBuffer.maximumBodyBytes else {
            throw MoriAIServiceError.responseTooLarge
        }
        guard let decoded = try? JSONDecoder().decode(ResponseBody.self, from: data) else {
            throw MoriAIServiceError.invalidResponse
        }
        guard let raw = decoded.reply else { throw MoriAIServiceError.emptyReply }
        guard raw.utf16.count <= MoriReplyBuffer.maximumReplyUnits else {
            throw MoriAIServiceError.responseTooLarge
        }
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { throw MoriAIServiceError.emptyReply }
        return text
    }

    static func reply(endpoint: String, messages: [MoriChatMessage]) async throws -> String {
        try Task.checkCancellation()
        let url = try normalizedChatURL(endpoint: endpoint)
        let body = try makeRequestBody(messages: messages, recipientEndpoint: url.absoluteString)

        var request = URLRequest(url: url, timeoutInterval: 40)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.httpShouldHandleCookies = false
        request.httpBody = body

        do {
            try Task.checkCancellation()
            let (bytes, response) = try await session.bytes(for: request)
            let transfer = bytes.task
            // Cancel even on early status/declared-length/actual-byte failure.
            // Once fully consumed, cancelling a completed task is harmless.
            defer { transfer.cancel() }
            return try await withTaskCancellationHandler {
                try Task.checkCancellation()
                guard let http = response as? HTTPURLResponse else {
                    throw MoriAIServiceError.invalidResponse
                }
                try validateReplyStatus(http.statusCode)
                var buffer = try MoriReplyBuffer(declaredLength: http.expectedContentLength)
                for try await byte in bytes {
                    if buffer.data.count % 1_024 == 0 { try Task.checkCancellation() }
                    try buffer.append(byte)
                }
                try Task.checkCancellation()
                return try decodeReply(buffer.data)
            } onCancel: {
                transfer.cancel()
            }
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as MoriAIServiceError {
            if Task.isCancelled { throw CancellationError() }
            throw error
        } catch let error as URLError {
            if Task.isCancelled || error.code == .cancelled {
                throw CancellationError()
            }
            if error.code == .timedOut {
                throw MoriAIServiceError.timeout
            }
            throw MoriAIServiceError.network
        } catch {
            if Task.isCancelled { throw CancellationError() }
            throw MoriAIServiceError.network
        }
    }
}
