import Foundation

/// Real Foundation source checks with synthetic bytes only; no URL is contacted.
@main
struct MoriReplyLimitCheck {
    private static var count = 0

    static func require(_ result: Bool, _ detail: String) {
        precondition(result, detail)
        count += 1
    }

    static func expectError(_ expected: MoriAIServiceError, _ detail: String, _ body: () throws -> Void) {
        do {
            try body()
            preconditionFailure("Expected reply failure: \(detail)")
        } catch let failure as MoriAIServiceError {
            require(failure == expected, "\(detail): \(failure)")
        } catch {
            preconditionFailure("Unexpected failure: \(detail): \(error)")
        }
    }

    static func encodeReply(_ text: String) throws -> Data {
        try JSONSerialization.data(withJSONObject: ["reply": text])
    }

    static func main() async throws {
        let limit = MoriReplyBuffer.maximumBodyBytes
        let maximumUnits = MoriReplyBuffer.maximumReplyUnits
        require(limit == 131_072 && maximumUnits == 12_000, "published local reply budget")

        // Both an honest Content-Length and an absent/misleading declared
        // length must be subordinate to the actual, decoded byte count.
        let declaredLengths: [Int64] = [-1, 0, 1, Int64(limit)]
        for declared in declaredLengths {
            var buffer = try MoriReplyBuffer(declaredLength: declared)
            for _ in 0..<limit { try buffer.append(0x20) }
            require(buffer.data.count == limit, "exact byte budget accepted")
            expectError(.responseTooLarge, "one more actual byte") { try buffer.append(0x20) }
            require(buffer.data.count == limit, "failed append never grows buffer")
            expectError(.responseTooLarge, "failed buffer cannot grow on a repeated append") {
                try buffer.append(0x20)
            }
        }
        for declared in [Int64(limit) + 1, Int64.max] {
            expectError(.responseTooLarge, "oversized declared length") {
                _ = try MoriReplyBuffer(declaredLength: declared)
            }
        }

        // Real JSON decoder, not a separate model. The exact encoded cap is
        // valid even when most of the body is harmless trailing whitespace.
        var exactBody = try encodeReply("ok")
        exactBody.append(Data(repeating: 0x20, count: limit - exactBody.count))
        let exactDecoded = try MoriAIService.decodeReply(exactBody)
        require(exactDecoded == "ok", "valid JSON at exact byte budget")
        exactBody.append(0x20)
        expectError(.responseTooLarge, "decoder cannot bypass byte budget") {
            _ = try MoriAIService.decodeReply(exactBody)
        }

        let ascii = String(repeating: "a", count: maximumUnits)
        let chinese = String(repeating: "测", count: maximumUnits)
        let emoji = String(repeating: "😀", count: maximumUnits / 2)
        for text in [ascii, chinese, emoji] {
            let decoded = try MoriAIService.decodeReply(encodeReply(text))
            require(decoded == text, "reply UTF-16 boundary preserves full text")
            expectError(.responseTooLarge, "one extra UTF-16 unit") {
                _ = try MoriAIService.decodeReply(encodeReply(text + "a"))
            }
        }
        expectError(.responseTooLarge, "padding cannot bypass raw-text limit") {
            _ = try MoriAIService.decodeReply(encodeReply(String(repeating: " ", count: maximumUnits) + "a"))
        }
        let trimmed = try MoriAIService.decodeReply(encodeReply("  正常 reply \n"))
        require(trimmed == "正常 reply", "normal Unicode reply remains readable")
        for empty in ["", " \r\n\t"] {
            expectError(.emptyReply, "empty reply is not persisted") {
                _ = try MoriAIService.decodeReply(encodeReply(empty))
            }
        }
        for emptyJSON in ["{}", "{\"reply\":null}", "{\"error\":\"untrusted remote detail\"}"] {
            expectError(.emptyReply, "no remote error masquerades as a reply") {
                _ = try MoriAIService.decodeReply(Data(emptyJSON.utf8))
            }
        }
        for malformed in ["<html>bad endpoint</html>", "{", "{\"reply\":42}", "[]"] {
            expectError(.invalidResponse, "malformed response rejected") {
                _ = try MoriAIService.decodeReply(Data(malformed.utf8))
            }
        }

        for status in [200, 201, 299] {
            try MoriAIService.validateReplyStatus(status)
            require(true, "successful HTTP status")
        }
        for status in [300, 301, 302, 303, 304, 307, 308, 399] {
            expectError(.redirected, "no redirected recipient allowed") {
                try MoriAIService.validateReplyStatus(status)
            }
        }
        for status in [199, 400, 401, 403, 404, 413, 429, 500, 502, 503, 504] {
            expectError(.httpStatus(status), "status-only service failure") {
                try MoriAIService.validateReplyStatus(status)
            }
        }

        let recipient = try MoriAIService.normalizedChatURL(endpoint: "https://synthetic.invalid/chat").absoluteString
        let exactMessage = MoriChatMessage(role: "user",
            content: String(repeating: "a", count: MoriAIService.maximumMessageUnits),
            recipientEndpoint: recipient)
        let exactRequest = try MoriAIService.makeRequestBody(messages: [exactMessage], recipientEndpoint: recipient)
        require(!exactRequest.isEmpty && exactRequest.count <= 20_000, "valid exact outgoing message")
        let padded = MoriChatMessage(role: "user",
            content: String(repeating: " ", count: 50_000) + "a", recipientEndpoint: recipient)
        expectError(.messageTooLong, "legacy raw padded latest message cannot bypass wire budget") {
            _ = try MoriAIService.makeRequestBody(messages: [padded], recipientEndpoint: recipient)
        }
        let previous = MoriChatMessage(role: "assistant",
            content: String(repeating: "😀", count: 5_000), recipientEndpoint: recipient)
        let local = MoriChatMessage(role: "user", content: "local-only synthetic", localOnly: true)
        let other = MoriChatMessage(role: "assistant", content: "wrong-recipient synthetic",
            recipientEndpoint: "https://another.invalid/chat")
        let payload = try MoriAIService.makeRequestBody(messages: [previous, local, other, exactMessage],
                                                        recipientEndpoint: recipient)
        let json = try JSONSerialization.jsonObject(with: payload) as? [String: Any]
        let messages = json?["messages"] as? [[String: String]]
        require(messages?.count == 2, "only correct recipient stays in outgoing body")
        require(messages?.first?["content"]?.utf16.count == MoriAIService.maximumMessageUnits,
                "historical emoji truncation is bounded and composed")
        require(messages?.last?["content"] == exactMessage.content, "latest message stays intact")
        require((messages?.first?.keys.count ?? 0) == 2, "no local provenance fields on wire")

        // New automatic routing requires fresh exact scope, independently
        // of an old manually selected online recipient. No network invoked.
        let canonical = "https://approved.invalid/chat"
        let wrong = "https://other.invalid/chat"
        func route(_ localAnswer: Bool, _ localOnly: Bool, _ endpoint: String,
                   _ oldConsent: String, _ autoConsent: String) -> MoriAutomaticRoutingPolicy.Route {
            MoriAutomaticRoutingPolicy.route(canAnswerLocally: localAnswer, localOnly: localOnly,
                configuredEndpoint: endpoint, consentedEndpoint: oldConsent, automaticConsentEndpoint: autoConsent)
        }
        require(route(true, false, canonical, canonical, canonical) == .local, "known local answer never needs online")
        require(route(false, true, canonical, canonical, canonical) == .local, "explicit device-only selection always wins")
        require(route(false, false, canonical, "", "") == .requestConsent(canonical), "no permission cannot send")
        require(route(false, false, canonical, canonical, "") == .requestConsent(canonical), "old manual permission is not automatic consent")
        require(route(false, false, canonical, canonical, wrong) == .requestConsent(canonical), "wrong automatic endpoint never sends")
        require(route(false, false, canonical, wrong, canonical) == .requestConsent(canonical), "old recipient mismatch never sends")
        require(route(false, false, "http://approved.invalid/chat", canonical, canonical) == .local, "invalid or insecure recipient remains local")
        require(route(false, false, canonical, canonical, canonical) == .online(canonical), "only both exact permissions permit escalation")
        require(!MoriAutomaticRoutingPolicy.permitsOnline(localOnly: false, recipient: canonical,
            configuredEndpoint: canonical, consentedEndpoint: canonical, automaticConsentEndpoint: ""), "old manual consent cannot replay a request")
        require(!MoriAutomaticRoutingPolicy.permitsOnline(localOnly: false, recipient: canonical,
            configuredEndpoint: wrong, consentedEndpoint: canonical, automaticConsentEndpoint: canonical), "changed recipient invalidates");
        require(!MoriAutomaticRoutingPolicy.permitsOnline(localOnly: true, recipient: canonical,
            configuredEndpoint: canonical, consentedEndpoint: canonical, automaticConsentEndpoint: canonical), "revocation/device-only invalidates");
        require(MoriAutomaticRoutingPolicy.permitsOnline(localOnly: false, recipient: canonical,
            configuredEndpoint: canonical, consentedEndpoint: canonical, automaticConsentEndpoint: canonical), "fresh matching scope permits")
        print("Host Mori automatic routing: actual Foundation local-first, old-manual consent, changed recipient, device-only/revocation and explicit automatic scope cases.")
        
        // Check the actual public async entry point with the task already
        // cancelled. The synthetic invalid host must never be contacted:
        // the cancellation check runs before URL normalization or any session.
        let cancelled = await Task {
            withUnsafeCurrentTask { $0?.cancel() }
            do {
                _ = try await MoriAIService.reply(endpoint: "", messages: [])
                return false
            } catch is CancellationError {
                return true
            } catch {
                return false
            }
        }.value
        require(cancelled, "pre-cancelled request stops before session creation")

        print("Host bounded Mori reply: \(count) synthetic byte/UTF-16, HTTP, privacy and cancellation cases; no network request or graphics runtime invoked.")
    }
}
