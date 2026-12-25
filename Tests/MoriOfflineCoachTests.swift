import XCTest
@testable import FocusClock

final class MoriOfflineCoachTests: XCTestCase {
    func testWordPiecePreservesBoundariesAndPads() {
        let tokenizer = MoriWordPiece(vocab: ["[CLS]": 101, "[SEP]": 102, "[UNK]": 100,
            "[PAD]": 0, "hello": 9, "focus": 10, "##ing": 11, "专": 12, "注": 13, "!": 14])
        let encoded = tokenizer.encode("Héllo focusing 专注!")
        XCTAssertEqual(Array(encoded.ids.prefix(8)), [101, 9, 10, 11, 12, 13, 14, 102])
        XCTAssertEqual(encoded.ids.count, 96)
        XCTAssertEqual(encoded.mask.reduce(0, +), 8)
        XCTAssertEqual(encoded.ids.last, 0)
    }

    func testLocalMessagesPersistAndNeverEnterCloudRequest() throws {
        let recipient = "https://example.com/chat"
        let other = "https://other.example/chat"
        let localUser = MoriChatMessage(role: "user", content: "private local question", localOnly: true)
        let localReply = MoriChatMessage(role: "assistant", content: "private local reply", localOnly: true)
        let decoded = try JSONDecoder().decode(MoriChatMessage.self, from: JSONEncoder().encode(localUser))
        XCTAssertTrue(decoded.localOnly)
        XCTAssertEqual(decoded.id, localUser.id)
        let legacy = try JSONDecoder().decode(MoriChatMessage.self, from: Data(#"{"role":"user","content":"legacy"}"#.utf8))
        XCTAssertFalse(legacy.localOnly)
        XCTAssertNil(legacy.recipientEndpoint)
        XCTAssertThrowsError(try MoriAIService.makeRequestBody(messages: [localUser], recipientEndpoint: recipient))
        let data = try MoriAIService.makeRequestBody(messages: [legacy, localUser, localReply,
            .init(role: "user", content: "other recipient", recipientEndpoint: other),
            .init(role: "assistant", content: "same recipient", recipientEndpoint: recipient),
            .init(role: "user", content: "cloud question", recipientEndpoint: recipient)], recipientEndpoint: recipient)
        let json = try XCTUnwrap(String(data: data, encoding: .utf8))
        XCTAssertFalse(json.contains("private local"))
        XCTAssertFalse(json.contains("legacy"))
        XCTAssertFalse(json.contains("other recipient"))
        XCTAssertTrue(json.contains("same recipient"))
        XCTAssertTrue(json.contains("cloud question"))
        XCTAssertFalse(json.contains("recipientEndpoint"))
        XCTAssertFalse(json.contains("localOnly"))
        XCTAssertThrowsError(try MoriAIService.makeRequestBody(messages: [
            .init(role: "user", content: "wrong service", recipientEndpoint: other)
        ], recipientEndpoint: recipient))
    }

    func testContextUsesRecordsWithoutHealthAndAdaptsNextSession() {
        let empty = MoriOfflineContext(sessionCount: 0, totalMinutes: 0, interruptions: 0, pendingTasks: 3)
        let interrupted = MoriOfflineContext(sessionCount: 6, totalMinutes: 100, interruptions: 4, pendingTasks: 3)
        let steady = MoriOfflineContext(sessionCount: 6, totalMinutes: 180, interruptions: 0, pendingTasks: 3)
        XCTAssertEqual(empty.nextMinutes, 15)
        XCTAssertEqual(interrupted.nextMinutes, 10)
        XCTAssertEqual(steady.nextMinutes, 30)
        XCTAssertTrue(MoriOfflineCoach.advice(.review, context: interrupted, chinese: true).contains("100"))
        XCTAssertTrue(MoriOfflineCoach.advice(.outside, context: empty, chinese: false).contains("not send it online"))
    }

    func testOneTimeRhythmSuggestionRequiresComparableRecentEvidence() {
        let now = Date(timeIntervalSinceReferenceDate: 800_000_000)
        let task = UUID()
        func record(_ seconds: Int, interrupted: Bool?, age: TimeInterval = 0,
                    plan: Int = 1500, mode: ClockMode = .countdown, taskID: UUID? = nil) -> SessionRecord {
            SessionRecord(title: "fixture", mode: mode, durationSeconds: seconds,
                          colorHex: "#0A84FF", completedAt: now.addingTimeInterval(-age),
                          plannedSeconds: plan, wasInterrupted: interrupted, taskID: taskID)
        }
        let recent = [
            record(720, interrupted: true, taskID: task),
            record(840, interrupted: true, age: 60, taskID: task),
            record(1500, interrupted: false, age: 120, taskID: task),
            record(1500, interrupted: false, age: 180, taskID: task)
        ]
        func suggestion(_ records: [SessionRecord], plan: Int = 1500, taskID: UUID? = nil) -> Int? {
            FocusRhythmSuggestion.shorterMinutes(records: records, plannedSeconds: plan,
                                                taskID: taskID, now: now)
        }
        XCTAssertEqual(suggestion(recent), 10)
        XCTAssertEqual(suggestion(recent, taskID: task), 10)
        XCTAssertNil(suggestion(recent, taskID: UUID()))
        XCTAssertNil(suggestion(Array(recent.prefix(3))))
        XCTAssertNil(suggestion(recent, plan: 600))
        XCTAssertNil(suggestion(recent, plan: 3600))
        let irrelevant = [record(100, interrupted: true, age: 8 * 86400),
                          record(5, interrupted: true),
                          record(720, interrupted: nil),
                          record(720, interrupted: true, mode: .stopwatch),
                          record(720, interrupted: true, age: -1),
                          record(1450, interrupted: true)]
        XCTAssertNil(suggestion(irrelevant))
        XCTAssertNil(suggestion(Array(recent.suffix(2)) + [
            record(1450, interrupted: true), record(1490, interrupted: true)]))
        XCTAssertNil(suggestion(Array(repeating: record(1500, interrupted: false), count: 4)))
    }

    func testLocalCapabilityQuestionsDoNotRepeatUnrelatedAdvice() {
        XCTAssertTrue(MoriOfflineCoach.directReply("你是什么模型？", chinese: true)?.contains("BGE") == true)
        XCTAssertTrue(MoriOfflineCoach.directReply("Who are you?", chinese: false)?.contains("not a general generative model") == true)
        XCTAssertNotNil(MoriOfflineCoach.directReply("我最近心情不太好", chinese: true))
        XCTAssertNil(MoriOfflineCoach.directReply("我总是分心", chinese: true))
        XCTAssertNil(MoriOfflineCoach.directReply("What's the weather today?", chinese: false))
    }

    func testLocalCapabilityQuestionsAllowNaturalWhitespaceAndExplainBoundaries() {
        XCTAssertTrue(MoriOfflineCoach.directReply("  你是什么 AI 模型？  ", chinese: true)?.contains("BGE") == true)
        XCTAssertTrue(MoriOfflineCoach.directReply("Can   you go online?", chinese: false)?.contains("will not switch automatically") == true)
        XCTAssertTrue(MoriOfflineCoach.directReply("你能看我的健康数据吗？", chinese: true)?.contains("不需要读取健康原始数据") == true)
        XCTAssertTrue(MoriOfflineCoach.directReply("Do you remember me?", chinese: false)?.contains("cannot maintain general conversational memory") == true)
        XCTAssertNil(MoriOfflineCoach.directReply("帮我安排任务", chinese: true))
        XCTAssertNil(MoriOfflineCoach.directReply("Will it rain tomorrow?", chinese: false))
    }

    #if DEBUG
    func testBothNativeEncodersMatchSourceTokenizerAndEmbedding() async throws {
        struct Calibration: Decodable {
            let text: String
            let ids: [Int32]
            let mask: [Int32]
            let embedding: [Float]
        }
        let coach = MoriOfflineCoach()
        for language in ["zh", "en"] {
            let calibrationURL = try XCTUnwrap(Bundle.main.url(
                forResource: "\(language)-calibration", withExtension: "json", subdirectory: "CoachAssets"))
            let assetsURL = try XCTUnwrap(Bundle.main.url(
                forResource: language, withExtension: "json", subdirectory: "CoachAssets"))
            let fixture = try JSONDecoder().decode(Calibration.self, from: Data(contentsOf: calibrationURL))
            let assets = try JSONDecoder().decode(MoriOfflineCoach.Assets.self, from: Data(contentsOf: assetsURL))
            let encoded = MoriWordPiece(vocab: assets.vocab).encode(fixture.text)
            XCTAssertEqual(encoded.ids, fixture.ids, "\(language) tokenizer IDs differ from source")
            XCTAssertEqual(encoded.mask, fixture.mask, "\(language) mask differs from source")
            let actual = try await coach.calibrationEmbedding(fixture.text, language: language)
            XCTAssertEqual(actual.count, fixture.embedding.count)
            let cosine = zip(actual, fixture.embedding).reduce(Float(0)) { $0 + $1.0 * $1.1 }
            XCTAssertGreaterThan(cosine, 0.98, "\(language) Core ML / source embedding cosine: \(cosine)")
        }
    }
    #endif

    // These actually load and run both packaged models, including in CI.
    func testBothBundledEncodersInferKnownIntent() async throws {
        let coach = MoriOfflineCoach()
        let chinese = try await coach.classify("我总是分心", language: "zh")
        XCTAssertEqual(chinese, .distraction)
        let english = try await coach.classify("I keep getting distracted", language: "en")
        XCTAssertEqual(english, .distraction)
        let unsupported = try await coach.classify("What's the weather today?", language: "en")
        XCTAssertEqual(unsupported, .outside)
    }
}
