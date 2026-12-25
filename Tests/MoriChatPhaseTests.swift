import XCTest
@testable import FocusClock

final class MoriChatPhaseTests: XCTestCase {
    func testChatEndpointIsHTTPSAndCannotCarryEmbeddedCredentials() throws {
        XCTAssertEqual(try MoriAIService.normalizedChatURL(endpoint: "https://example.com/").absoluteString,
                       "https://example.com/chat")
        XCTAssertEqual(try MoriAIService.normalizedChatURL(endpoint: "https://example.com/api/chat?unused=yes#frag").absoluteString,
                       "https://example.com/api/chat")
        XCTAssertThrowsError(try MoriAIService.normalizedChatURL(endpoint: "http://example.com"))
        XCTAssertThrowsError(try MoriAIService.normalizedChatURL(endpoint: "https://user:password@example.com"))
        XCTAssertThrowsError(try MoriAIService.normalizedChatURL(endpoint: "https://"))
    }

    func testChatRedirectDelegateDoesNotReplayConsentedMessage() throws {
        let source = try XCTUnwrap(URL(string: "https://example.com/chat"))
        let target = try XCTUnwrap(URL(string: "https://different.example/chat"))
        let session = URLSession(configuration: .ephemeral)
        defer { session.invalidateAndCancel() }
        var request = URLRequest(url: source)
        request.httpMethod = "POST"
        request.httpBody = Data("test fixture".utf8)
        let task = session.dataTask(with: request) // suspended; no network access
        defer { task.cancel() }
        let response = try XCTUnwrap(HTTPURLResponse(url: source, statusCode: 307,
                                                     httpVersion: "HTTP/1.1",
                                                     headerFields: ["Location": target.absoluteString]))
        request.url = target
        let completion = expectation(description: "Redirect rejected")
        MoriChatRedirectDelegate().urlSession(session, task: task, willPerformHTTPRedirection: response,
                                              newRequest: request) { redirected in
            XCTAssertNil(redirected)
            completion.fulfill()
        }
        wait(for: [completion], timeout: 1)
    }

    func testChatPhasesRemainIndependentNamedStates() {
        XCTAssertEqual(MoriChatPhase.idle.rawValue, "idle")
        XCTAssertEqual(MoriChatPhase.thinking.rawValue, "thinking")
        XCTAssertEqual(MoriChatPhase.responding.rawValue, "responding")
        XCTAssertEqual(MoriChatPhase.failed.rawValue, "failed")
        XCTAssertEqual(MoriChatPhase.cancelled.rawValue, "cancelled")
    }

    func testThinkingMotionProfileUsesEnergyBandWithoutChangingChatPhase() {
        let phase = MoriChatPhase.thinking
        let low = MoriThinkingMotionProfile.forBand(.low)
        let balanced = MoriThinkingMotionProfile.forBand(.balanced)
        let high = MoriThinkingMotionProfile.forBand(.high)

        XCTAssertEqual(phase, .thinking)
        XCTAssertLessThan(low.breathingFrequency, balanced.breathingFrequency)
        XCTAssertLessThan(balanced.breathingFrequency, high.breathingFrequency)
        XCTAssertLessThan(low.breathingAmplitude, balanced.breathingAmplitude)
        XCTAssertLessThan(balanced.breathingAmplitude, high.breathingAmplitude)
        XCTAssertLessThan(low.tiltFrequency, balanced.tiltFrequency)
        XCTAssertLessThan(balanced.tiltFrequency, high.tiltFrequency)
        XCTAssertLessThan(low.tiltAmplitudeDegrees, balanced.tiltAmplitudeDegrees)
        XCTAssertLessThan(balanced.tiltAmplitudeDegrees, high.tiltAmplitudeDegrees)
    }

    func testLatestEnergyBandCanBeResolvedIndependentlyAfterThinking() {
        let latestBand: MoriEnergyBand = .high
        let profile = MoriThinkingMotionProfile.forBand(latestBand)

        XCTAssertEqual(profile, MoriThinkingMotionProfile.forBand(.high))
        XCTAssertNotEqual(profile, MoriThinkingMotionProfile.forBand(.low))
        XCTAssertEqual(MoriChatPhase.cancelled.rawValue, "cancelled")
    }
    func testLongPriorReplyDoesNotBlockNextQuestion() throws {
        let recipient = "https://example.com/chat"
        let messages = [
            MoriChatMessage(role: "assistant", content: String(repeating: "测", count: 3_000), recipientEndpoint: recipient),
            MoriChatMessage(role: "user", content: "继续", recipientEndpoint: recipient)
        ]
        let body = try MoriAIService.makeRequestBody(messages: messages, recipientEndpoint: recipient)
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        let sent = try XCTUnwrap(object["messages"] as? [[String: String]])
        XCTAssertEqual(sent.last?["content"], "继续")
        XCTAssertEqual(sent.first?["content"]?.utf16.count, 2_000)
    }

    func testChineseHistoryRespectsWorkerByteLimit() throws {
        let recipient = "https://example.com/chat"
        let old = (0..<19).map { _ in MoriChatMessage(role: "assistant", content: String(repeating: "测", count: 2_000), recipientEndpoint: recipient) }
        let body = try MoriAIService.makeRequestBody(messages: old + [MoriChatMessage(role: "user", content: "继续", recipientEndpoint: recipient)], recipientEndpoint: recipient)
        XCTAssertLessThanOrEqual(body.count, 20_000)
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        let sent = try XCTUnwrap(object["messages"] as? [[String: String]])
        XCTAssertEqual(sent.last?["content"], "继续")
        XCTAssertLessThanOrEqual(sent.compactMap { $0["content"] }.reduce(0) { $0 + $1.utf16.count }, 10_000)
    }

    func testUTF16LimitRejectsOversizedEmojiWithoutTruncatingCurrentMessage() {
        XCTAssertTrue(MoriAIService.canSend(String(repeating: "😀", count: 1_000)))
        let tooLong = String(repeating: "😀", count: 1_001)
        XCTAssertFalse(MoriAIService.canSend(tooLong))
        let recipient = "https://example.com/chat"
        XCTAssertThrowsError(try MoriAIService.makeRequestBody(messages: [
            MoriChatMessage(role: "user", content: tooLong, recipientEndpoint: recipient)
        ], recipientEndpoint: recipient))
    }
    func testMetalExpansionAdvancesAcrossTimeAndReturnsWithoutJumping() {
        var motion = MoriExpansionMotion(initial: 0, now: 10)
        motion.retarget(1, at: 10)
        XCTAssertEqual(motion.value(at: 10), 0, accuracy: 0.0001)
        let midpoint = motion.value(at: 10.46)
        XCTAssertEqual(midpoint, 0.5, accuracy: 0.0001)
        XCTAssertEqual(motion.value(at: 11), 1, accuracy: 0.0001)
        motion.retarget(0, at: 10.46)
        XCTAssertEqual(motion.value(at: 10.46), midpoint, accuracy: 0.0001)
        XCTAssertEqual(motion.value(at: 12), 0, accuracy: 0.0001)
    }

    func testMetalExpansionUsesTheAuthoredWaveDurationInBothDirections() {
        let duration = MoriWaveDesign.duration
        let returnDuration = duration / MoriWaveDesign.style.returnSpeed
        var motion = MoriExpansionMotion(initial: 0, now: 10)
        motion.retarget(1, at: 10, transitionDuration: duration)
        XCTAssertEqual(motion.value(at: 10 + duration * 0.5), 0.5, accuracy: 0.0001)
        XCTAssertLessThan(motion.value(at: 10 + duration * 0.75), 1)
        XCTAssertEqual(motion.value(at: 10 + duration), 1, accuracy: 0.0001)

        let closeStart = 10 + duration
        motion.retarget(0, at: closeStart, transitionDuration: returnDuration)
        XCTAssertEqual(motion.value(at: closeStart + returnDuration * 0.5), 0.5, accuracy: 0.0001)
        XCTAssertEqual(motion.value(at: closeStart + returnDuration), 0, accuracy: 0.0001)
    }

    func testMetalExpansionHonorsReducedMotion() {
        var motion = MoriExpansionMotion()
        motion.retarget(1, at: 1, reduceMotion: true)
        XCTAssertEqual(motion.value(at: 1), 1, accuracy: 0.0001)
    }
}
