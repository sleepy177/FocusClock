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

struct MoriChatMessage: Codable, Identifiable, Equatable {
    let id: UUID = UUID()
    let role: String
    let content: String

    init(role: String, content: String) {
        self.role = role
        self.content = content
    }

    enum CodingKeys: String, CodingKey {
        case role, content
    }
}

enum MoriAIServiceError: LocalizedError {
    case invalidEndpoint
    case invalidResponse
    case server(String)
    case emptyReply
    case timeout
    case network(String)

    var errorDescription: String? {
        switch self {
        case .invalidEndpoint:
            return "Mori AI 服务地址无效。请在设置中填写 HTTPS Worker 地址。"
        case .invalidResponse:
            return "Mori AI 服务暂时无法处理请求，请稍后重试。"
        case .server(let message):
            return message
        case .emptyReply:
            return "沐芽暂时没有生成回复，请再试一次。"
        case .timeout:
            return "沐芽这次思考超时了，网络或模型服务响应较慢。请重试。"
        case .network(let message):
            return "暂时无法连接沐芽 AI 服务：\\(message)"
        }
    }
}

enum MoriAIService {
    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 40
        configuration.timeoutIntervalForResource = 45
        configuration.waitsForConnectivity = false
        return URLSession(configuration: configuration)
    }()

    private struct RequestBody: Encodable {
        let messages: [MoriChatMessage]
    }

    private struct ResponseBody: Decodable {
        let reply: String?
        let error: String?
    }

    static func reply(endpoint: String, messages: [MoriChatMessage]) async throws -> String {
        let trimmed = endpoint.trimmingCharacters(in: .whitespacesAndNewlines)
        guard var components = URLComponents(string: trimmed),
              components.scheme?.lowercased() == "https",
              components.host != nil else {
            throw MoriAIServiceError.invalidEndpoint
        }

        let normalizedPath = components.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        if normalizedPath == "chat" || normalizedPath.hasSuffix("/chat") {
            components.path = "/" + normalizedPath
        } else {
            components.path = normalizedPath.isEmpty ? "/chat" : "/" + normalizedPath + "/chat"
        }
        components.query = nil
        components.fragment = nil
        guard let url = components.url else { throw MoriAIServiceError.invalidEndpoint }

        var recentMessages = Array(messages.suffix(20))
        guard !recentMessages.isEmpty,
              recentMessages.allSatisfy({ ["user", "assistant"].contains($0.role) && !$0.content.isEmpty && $0.content.count <= 2_000 }),
              recentMessages.last?.role == "user" else {
            throw MoriAIServiceError.invalidResponse
        }

        // The Worker enforces a 10,000-character total request limit. Trim
        // the oldest context before sending so a long conversation still works.
        while recentMessages.count > 1 &&
              recentMessages.reduce(0, { $0 + $1.content.count }) > 10_000 {
            recentMessages.removeFirst()
        }
        guard recentMessages.reduce(0, { $0 + $1.content.count }) <= 10_000 else {
            throw MoriAIServiceError.invalidResponse
        }

        var request = URLRequest(url: url, timeoutInterval: 55)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.httpBody = try JSONEncoder().encode(RequestBody(messages: recentMessages))

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let error as URLError {
            if Task.isCancelled || error.code == .cancelled {
                throw CancellationError()
            }
            if error.code == .timedOut {
                throw MoriAIServiceError.timeout
            }
            throw MoriAIServiceError.network(error.localizedDescription)
        } catch {
            if Task.isCancelled { throw CancellationError() }
            throw MoriAIServiceError.network(error.localizedDescription)
        }
        guard let http = response as? HTTPURLResponse else {
            throw MoriAIServiceError.invalidResponse
        }

        let decoded = try? JSONDecoder().decode(ResponseBody.self, from: data)
        guard (200..<300).contains(http.statusCode) else {
            throw MoriAIServiceError.server(decoded?.error ?? "Mori AI 服务请求失败（HTTP \(http.statusCode)）。")
        }
        guard let text = decoded?.reply?.trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty else {
            throw MoriAIServiceError.emptyReply
        }
        return text
    }
}
