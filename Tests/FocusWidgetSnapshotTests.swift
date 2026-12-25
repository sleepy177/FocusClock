import XCTest
@testable import FocusClock

final class FocusWidgetSnapshotTests: XCTestCase {
    func testDisplayIntervalRequiresFutureDeadlineAndKeepsItsSampledLowerBound() {
        let end = Date(timeIntervalSinceReferenceDate: 123456)
        let before = end.addingTimeInterval(-0.001)
        let after = end.addingTimeInterval(0.001)
        XCTAssertEqual(FocusCountdownDisplayClock.interval(until: end, at: before), before...end)
        XCTAssertNil(FocusCountdownDisplayClock.interval(until: end, at: end))
        XCTAssertNil(FocusCountdownDisplayClock.interval(until: end, at: after))
        XCTAssertNil(FocusCountdownDisplayClock.interval(until: nil, at: before))
    }

    func testIdleSnapshotHasSafeInitialTimerState() {
        let snapshot = FocusWidgetSnapshot.idle

        XCTAssertEqual(snapshot.modeRaw, "countdown")
        XCTAssertFalse(snapshot.isRunning)
        XCTAssertFalse(snapshot.isPaused)
        XCTAssertNil(snapshot.endDate)
        XCTAssertNil(snapshot.startDate)
        XCTAssertGreaterThan(snapshot.totalSeconds, 0)
        XCTAssertEqual(snapshot.frozenSeconds, snapshot.totalSeconds)
    }

    func testSnapshotRoundTripsThroughSharedStoreEncodingFormat() throws {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let end = start.addingTimeInterval(25 * 60)
        let snapshot = FocusWidgetSnapshot(
            modeRaw: "countdown",
            title: "Deep work",
            colorHex: "7C9BCE",
            isRunning: true,
            isPaused: false,
            totalSeconds: 25 * 60,
            endDate: end,
            startDate: nil,
            frozenSeconds: 25 * 60,
            updatedAt: start
        )

        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(FocusWidgetSnapshot.self, from: data)

        XCTAssertEqual(decoded.modeRaw, snapshot.modeRaw)
        XCTAssertEqual(decoded.title, snapshot.title)
        XCTAssertEqual(decoded.colorHex, snapshot.colorHex)
        XCTAssertEqual(decoded.isRunning, snapshot.isRunning)
        XCTAssertEqual(decoded.isPaused, snapshot.isPaused)
        XCTAssertEqual(decoded.totalSeconds, snapshot.totalSeconds)
        XCTAssertEqual(decoded.endDate, snapshot.endDate)
        XCTAssertEqual(decoded.startDate, snapshot.startDate)
        XCTAssertEqual(decoded.frozenSeconds, snapshot.frozenSeconds)
        XCTAssertEqual(decoded.updatedAt, snapshot.updatedAt)
        XCTAssertNil(decoded.taskID)
        XCTAssertNil(decoded.languageRaw)
    }


    func testSnapshotLocalizationUsesSavedAppLanguage() {
        var snapshot = FocusWidgetSnapshot.idle
        snapshot.languageRaw = "ja"
        XCTAssertEqual(snapshot.localized("中文", "English", "한국어", "日本語", "Русский"), "日本語")

        snapshot.languageRaw = "ru"
        XCTAssertEqual(snapshot.localized("中文", "English", "한국어", "日本語", "Русский"), "Русский")
    }

    func testSnapshotPreservesSelectedTaskID() throws {
        let taskID = UUID()
        var snapshot = FocusWidgetSnapshot.idle
        snapshot.taskID = taskID
        snapshot.languageRaw = "ja"

        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(FocusWidgetSnapshot.self, from: data)

        XCTAssertEqual(decoded.taskID, taskID)
        XCTAssertEqual(decoded.languageRaw, "ja")
    }

    func testTodayFocusDurationSurvivesSnapshotEncoding() throws {
        var snapshot = FocusWidgetSnapshot.idle
        snapshot.todayFocusSeconds = 5_400
        snapshot.isFocusSession = true

        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(FocusWidgetSnapshot.self, from: data)

        XCTAssertEqual(decoded.todayFocusSeconds, 5_400)
        XCTAssertEqual(decoded.isFocusSession, true)
    }

    func testLegacySnapshotWithoutNewWidgetFieldsStillDecodes() throws {
        let legacy: [String: Any] = [
            "modeRaw": "countdown",
            "title": "Focus",
            "colorHex": "7C9BCE",
            "isRunning": true,
            "isPaused": false,
            "totalSeconds": 1500,
            "endDate": Date().addingTimeInterval(1500).timeIntervalSinceReferenceDate,
            "frozenSeconds": 1500,
            "updatedAt": Date().timeIntervalSinceReferenceDate
        ]
        let data = try JSONSerialization.data(withJSONObject: legacy)
        let decoded = try JSONDecoder().decode(FocusWidgetSnapshot.self, from: data)

        XCTAssertTrue(decoded.isRunning)
        XCTAssertNil(decoded.todayFocusSeconds)
        XCTAssertNil(decoded.isFocusSession)
    }

    func testSharedTimerValuesUseAbsoluteDates() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        var countdown = FocusWidgetSnapshot.idle
        countdown.start(at: now)
        XCTAssertEqual(countdown.remainingSeconds(at: now.addingTimeInterval(125)), 1_375)

        var stopwatch = FocusWidgetSnapshot.idle
        stopwatch.modeRaw = "stopwatch"
        stopwatch.start(at: now)
        XCTAssertEqual(stopwatch.elapsedSeconds(at: now.addingTimeInterval(125)), 125)
    }

    func testWidgetCountdownStartUsesAbsoluteEndDate() {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        var snapshot = FocusWidgetSnapshot.idle
        snapshot.totalSeconds = 1_500
        snapshot.start(at: start)

        XCTAssertTrue(snapshot.isRunning)
        XCTAssertFalse(snapshot.isPaused)
        XCTAssertEqual(snapshot.endDate, start.addingTimeInterval(1_500))
        XCTAssertNil(snapshot.startDate)
        XCTAssertEqual(snapshot.frozenSeconds, 1_500)
    }

    func testWidgetStopwatchStartsFromZeroLikeTheApp() {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        var snapshot = FocusWidgetSnapshot.idle
        snapshot.modeRaw = "stopwatch"
        snapshot.totalSeconds = 1_500
        snapshot.start(at: start)

        XCTAssertTrue(snapshot.isRunning)
        XCTAssertEqual(snapshot.startDate, start)
        XCTAssertNil(snapshot.endDate)
        XCTAssertEqual(snapshot.frozenSeconds, 0)
    }

    func testWidgetCountdownPauseAndResumePreserveRemainingTime() {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        var snapshot = FocusWidgetSnapshot.idle
        snapshot.totalSeconds = 1_500
        snapshot.start(at: start)

        XCTAssertTrue(snapshot.toggle(at: start.addingTimeInterval(400)))
        XCTAssertTrue(snapshot.isPaused)
        XCTAssertEqual(snapshot.frozenSeconds, 1_100)
        XCTAssertNil(snapshot.endDate)

        XCTAssertTrue(snapshot.toggle(at: start.addingTimeInterval(500)))
        XCTAssertTrue(snapshot.isRunning)
        XCTAssertEqual(snapshot.endDate, start.addingTimeInterval(1_600))
        XCTAssertEqual(snapshot.frozenSeconds, 1_100)
    }

    func testExpiredWidgetCountdownRequestsAppReconciliation() {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        var snapshot = FocusWidgetSnapshot.idle
        snapshot.totalSeconds = 60
        snapshot.start(at: start)

        XCTAssertFalse(snapshot.toggle(at: start.addingTimeInterval(61)))
        XCTAssertTrue(snapshot.isRunning)
        XCTAssertEqual(snapshot.endDate, start.addingTimeInterval(60))
    }

    func testTodayFocusDurationUsesTheSameAbsoluteClock() {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        var snapshot = FocusWidgetSnapshot.idle
        snapshot.modeRaw = "stopwatch"
        snapshot.todayFocusSeconds = 300
        snapshot.updatedAt = start
        snapshot.start(at: start)

        XCTAssertEqual(snapshot.todayFocusDuration(at: start.addingTimeInterval(300)), 600)
        XCTAssertEqual(snapshot.todayFocusDuration(at: start.addingTimeInterval(900)), 1_200)
    }

    func testBreakSessionIsNotAddedToTodayFocusTotal() {
        var snapshot = FocusWidgetSnapshot.idle
        snapshot.todayFocusSeconds = 900
        snapshot.updatedAt = Date(timeIntervalSince1970: 1_800_000_000)
        snapshot.isRunning = true
        snapshot.isFocusSession = false
        snapshot.modeRaw = "stopwatch"
        snapshot.startDate = Date(timeIntervalSince1970: 1_800_000_000)

        XCTAssertEqual(snapshot.todayFocusDuration(at: Date(timeIntervalSince1970: 1_800_000_300)), 900)
    }

    func testWidgetCommandIsConsumedExactlyOnce() {
        FocusWidgetSharedStore.postCommand("sync")

        XCTAssertEqual(FocusWidgetSharedStore.consumeCommand(), "sync")
        XCTAssertNil(FocusWidgetSharedStore.consumeCommand())
    }

    @MainActor
    func testWidgetIntentsOperateOnActualPersistedSession() async throws {
        let original = FocusWidgetSharedStore.load()
        FocusWidgetSharedStore.clearPendingCompletions()
        _ = FocusWidgetSharedStore.consumeCommand()
        FocusWidgetSharedStore.save(.idle)
        defer {
            FocusWidgetSharedStore.clearPendingCompletions()
            _ = FocusWidgetSharedStore.consumeCommand()
            FocusWidgetSharedStore.save(original)
        }

        _ = try await StartFocusWidgetIntent().perform()
        let started = FocusWidgetSharedStore.load()
        XCTAssertTrue(started.isRunning)
        XCTAssertNotNil(started.endDate)
        XCTAssertNotNil(started.sessionID)
        // The app-hosted timer may already drain this command while the intent
        // awaits ActivityKit. Validate its content if it is still pending;
        // the isolated consume-exactly-once test checks the queue contract.
        if let command = FocusWidgetSharedStore.consumeCommand() {
            XCTAssertEqual(command, "sync")
        }

        _ = try await ToggleFocusWidgetIntent().perform()
        let paused = FocusWidgetSharedStore.load()
        XCTAssertTrue(paused.isPaused)
        XCTAssertEqual(paused.sessionID, started.sessionID)

        _ = try await ToggleFocusWidgetIntent().perform()
        let resumed = FocusWidgetSharedStore.load()
        XCTAssertTrue(resumed.isRunning)
        XCTAssertEqual(resumed.sessionID, started.sessionID)
        _ = try await EndFocusWidgetIntent().perform()
        let ended = FocusWidgetSharedStore.load()
        XCTAssertFalse(ended.isRunning)
        XCTAssertFalse(ended.isPaused)
        XCTAssertNil(ended.endDate)
        XCTAssertNil(ended.startDate)
        // A completion can likewise be acknowledged by the app during the
        // ActivityKit await. If still queued, verify the exact logical ID.
        // Independent queue tests verify durability and acknowledgement.
        let pending = FocusWidgetSharedStore.loadPendingCompletions()
        if !pending.isEmpty {
            XCTAssertEqual(pending.first?.id, started.sessionID)
        }
    }

    // Completion events remain durable until their history IDs are saved,
    // and partial acknowledgement never removes later widget actions.
    func testPendingWidgetCompletionsRemainQueuedUntilAcknowledged() {
        FocusWidgetSharedStore.clearPendingCompletions()
        defer { FocusWidgetSharedStore.clearPendingCompletions() }

        let start = Date(timeIntervalSince1970: 1_800_000_000)
        var naturallyCompleted = FocusWidgetSnapshot.idle
        naturallyCompleted.title = "Morning focus"
        naturallyCompleted.totalSeconds = 60
        naturallyCompleted.start(at: start)
        let natural = naturallyCompleted.finish(at: start.addingTimeInterval(61))

        var manuallyEnded = FocusWidgetSnapshot.idle
        manuallyEnded.title = "Afternoon focus"
        manuallyEnded.totalSeconds = 1_500
        manuallyEnded.start(at: start)
        let interrupted = manuallyEnded.finish(at: start.addingTimeInterval(300))

        let first = FocusWidgetPendingCompletion(snapshot: naturallyCompleted, completedNaturally: natural)
        let second = FocusWidgetPendingCompletion(snapshot: manuallyEnded, completedNaturally: interrupted)
        FocusWidgetSharedStore.enqueuePendingCompletion(first)
        FocusWidgetSharedStore.enqueuePendingCompletion(second)

        let pending = FocusWidgetSharedStore.loadPendingCompletions()
        XCTAssertEqual(pending.map(\.id), [first.id, second.id])
        XCTAssertEqual(pending[0].snapshot.title, "Morning focus")
        XCTAssertTrue(pending[0].completedNaturally)
        XCTAssertEqual(pending[0].snapshot.frozenSeconds, 0)
        XCTAssertEqual(pending[1].snapshot.title, "Afternoon focus")
        XCTAssertFalse(pending[1].completedNaturally)
        XCTAssertEqual(pending[1].snapshot.frozenSeconds, 1_200)

        // Reading alone must not consume events. Add another event after the
        // first read to simulate a later widget action before acknowledgement.
        var laterSnapshot = FocusWidgetSnapshot.idle
        laterSnapshot.title = "Later focus"
        laterSnapshot.totalSeconds = 1_500
        laterSnapshot.start(at: start.addingTimeInterval(600))
        let laterNatural = laterSnapshot.finish(at: start.addingTimeInterval(720))
        let later = FocusWidgetPendingCompletion(snapshot: laterSnapshot, completedNaturally: laterNatural)
        FocusWidgetSharedStore.enqueuePendingCompletion(later)
        XCTAssertEqual(FocusWidgetSharedStore.loadPendingCompletions().map(\.id), [first.id, second.id, later.id])

        // Acknowledge only persisted records; the second and newly enqueued
        // third event must remain available for the next reconciliation pass.
        FocusWidgetSharedStore.acknowledgePendingCompletions([first.id])
        XCTAssertEqual(FocusWidgetSharedStore.loadPendingCompletions().map(\.id), [second.id, later.id])
        FocusWidgetSharedStore.acknowledgePendingCompletions([second.id, later.id])
        XCTAssertTrue(FocusWidgetSharedStore.loadPendingCompletions().isEmpty)
    }

    // Migration must preserve old finish events in independently keyed storage,
    // while the CI guard checks the queue key in its actual source file.
    func testLegacyWidgetCompletionArrayMigratesToIndependentKeys() throws {
        FocusWidgetSharedStore.clearPendingCompletions()
        defer { FocusWidgetSharedStore.clearPendingCompletions() }

        let defaults = try XCTUnwrap(FocusWidgetSharedStore.storageDefaults)
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        var snapshot = FocusWidgetSnapshot.idle
        snapshot.title = "Legacy queue"
        snapshot.totalSeconds = 60
        snapshot.start(at: start)
        let completed = snapshot.finish(at: start.addingTimeInterval(61))
        let event = FocusWidgetPendingCompletion(snapshot: snapshot, completedNaturally: completed)
        let data = try JSONEncoder().encode([event])
        defaults.set(data, forKey: FocusWidgetSharedStore.pendingCompletionsKey)

        let migrated = FocusWidgetSharedStore.loadPendingCompletions()
        XCTAssertEqual(migrated.map(\.id), [event.id])
        XCTAssertNil(defaults.data(forKey: FocusWidgetSharedStore.pendingCompletionsKey))
        XCTAssertNotNil(defaults.data(forKey: FocusWidgetSharedStore.pendingCompletionKeyPrefix + event.id.uuidString))

        FocusWidgetSharedStore.acknowledgePendingCompletions([event.id])
        XCTAssertTrue(FocusWidgetSharedStore.loadPendingCompletions().isEmpty)
    }

    func testWidgetFinishFreezesInterruptedCountdown() {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        var snapshot = FocusWidgetSnapshot.idle
        snapshot.totalSeconds = 1_500
        snapshot.start(at: start)

        let completedNaturally = snapshot.finish(at: start.addingTimeInterval(300))

        XCTAssertFalse(completedNaturally)
        XCTAssertFalse(snapshot.isRunning)
        XCTAssertFalse(snapshot.isPaused)
        XCTAssertEqual(snapshot.frozenSeconds, 1_200)
        XCTAssertNil(snapshot.endDate)
        XCTAssertNil(snapshot.startDate)
    }

    func testWidgetFinishRecognizesNaturallyExpiredCountdown() {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        var snapshot = FocusWidgetSnapshot.idle
        snapshot.totalSeconds = 60
        snapshot.start(at: start)

        XCTAssertTrue(snapshot.finish(at: start.addingTimeInterval(61)))
        XCTAssertEqual(snapshot.frozenSeconds, 0)
        XCTAssertFalse(snapshot.isRunning)
    }

    func testExpiredWidgetCountdownCanBeReconciledBeforeNextSessionStarts() {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        var snapshot = FocusWidgetSnapshot.idle
        snapshot.totalSeconds = 60
        snapshot.start(at: start)

        let expiredAt = start.addingTimeInterval(61)
        XCTAssertEqual(snapshot.remainingSeconds(at: expiredAt), 0)
        XCTAssertTrue(snapshot.finish(at: expiredAt))
        XCTAssertFalse(snapshot.isRunning)
        XCTAssertFalse(snapshot.isPaused)
        XCTAssertNil(snapshot.endDate)

        let nextStart = expiredAt.addingTimeInterval(1)
        snapshot.start(at: nextStart)
        XCTAssertTrue(snapshot.isRunning)
        XCTAssertEqual(snapshot.endDate, nextStart.addingTimeInterval(60))
        XCTAssertEqual(snapshot.frozenSeconds, 60)
    }

    func testExpiredCountdownReconciledAfterMidnightKeepsOriginalCompletionDay() throws {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let start = today.addingTimeInterval(-120)
        let deadline = today.addingTimeInterval(-60)
        let reconciledAt = today.addingTimeInterval(60)
        var snapshot = FocusWidgetSnapshot.idle
        snapshot.updatedAt = start
        snapshot.todayFocusSeconds = 300
        snapshot.totalSeconds = 60
        snapshot.start(at: start)
        XCTAssertEqual(snapshot.endDate, deadline)
        XCTAssertEqual(snapshot.todayFocusDuration(at: reconciledAt), 0)

        XCTAssertTrue(snapshot.finish(at: reconciledAt))
        XCTAssertEqual(snapshot.sessionCompletedAt, deadline)
        XCTAssertEqual(snapshot.updatedAt, reconciledAt)
        XCTAssertEqual(snapshot.todayFocusDuration(at: reconciledAt), 0)

        let event = FocusWidgetPendingCompletion(snapshot: snapshot, completedNaturally: true)
        let encoded = try JSONEncoder().encode(event)
        let decoded = try JSONDecoder().decode(FocusWidgetPendingCompletion.self, from: encoded)
        XCTAssertEqual(decoded.snapshot.sessionCompletedAt, deadline)

        let nextStart = reconciledAt.addingTimeInterval(1)
        snapshot.start(at: nextStart)
        XCTAssertNil(snapshot.sessionCompletedAt)
        XCTAssertTrue(snapshot.isRunning)
        XCTAssertEqual(snapshot.todayFocusDuration(at: nextStart), 0)
    }

    func testQueuedEndRecoversUnpublishedIdleWithoutStoppingNewSession() throws {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        var active = FocusWidgetSnapshot.idle
        active.totalSeconds = 120
        active.restoreAfterFocusSeconds = 600
        active.start(at: start)
        var final = active
        XCTAssertFalse(final.finish(at: start.addingTimeInterval(40)))
        let event = FocusWidgetPendingCompletion(snapshot: final, completedNaturally: false)
        let recovered = try XCTUnwrap(active.recoveringQueuedFinish(event))
        XCTAssertFalse(recovered.isRunning)
        XCTAssertFalse(recovered.isPaused)
        XCTAssertNil(recovered.endDate)
        XCTAssertEqual(recovered.totalSeconds, 600)
        XCTAssertEqual(recovered.todayFocusSeconds, 40)
        XCTAssertEqual(recovered.sessionCompletedAt, start.addingTimeInterval(40))
        XCTAssertEqual(recovered.sessionID, active.sessionID)

        var next = recovered
        next.start(at: start.addingTimeInterval(50))
        XCTAssertNil(next.recoveringQueuedFinish(event))
        XCTAssertNil(recovered.recoveringQueuedFinish(event))
    }

    func testSharedStoreReadsQueuedEndBeforeIdlePublicationAndKeepsTheEvent() throws {
        guard FocusWidgetSharedStore.storageDefaults != nil else {
            throw XCTSkip("Shared storage unavailable")
        }
        let previous = FocusWidgetSharedStore.load()
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        var active = FocusWidgetSnapshot.idle
        active.totalSeconds = 120
        active.start(at: now)
        var completed = active
        XCTAssertFalse(completed.finish(at: now.addingTimeInterval(60)))
        let event = FocusWidgetPendingCompletion(snapshot: completed, completedNaturally: false)
        defer {
            FocusWidgetSharedStore.save(previous)
            FocusWidgetSharedStore.acknowledgePendingCompletions([event.id])
        }

        // Stop between the widget intent's journal and idle snapshot writes.
        FocusWidgetSharedStore.save(active)
        FocusWidgetSharedStore.enqueuePendingCompletion(event)
        let recovered = FocusWidgetSharedStore.load()
        XCTAssertFalse(recovered.isRunning)
        XCTAssertEqual(recovered.sessionID, event.id)
        XCTAssertTrue(FocusWidgetSharedStore.loadPendingCompletions().contains { $0.id == event.id })
        var next = recovered
        next.start(at: now.addingTimeInterval(61))
        FocusWidgetSharedStore.save(next)
        XCTAssertTrue(FocusWidgetSharedStore.load().isRunning)
        XCTAssertEqual(FocusWidgetSharedStore.load().sessionID, next.sessionID)
    }

    func testAlreadyRecordedLogicalSessionIsNotResurrectedAfterRestart() throws {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        var active = FocusWidgetSnapshot.idle
        active.totalSeconds = 120
        active.restoreAfterFocusSeconds = 600
        active.start(at: start)
        let id = try XCTUnwrap(active.sessionID)
        let actualEnd = start.addingTimeInterval(45)
        let recoveryTime = start.addingTimeInterval(300)
        let idle = try XCTUnwrap(active.recoveringRecordedFinish(recordID: id,
            completedAt: actualEnd, todaySeconds: 73, at: recoveryTime))
        XCTAssertFalse(idle.isRunning)
        XCTAssertFalse(idle.isPaused)
        XCTAssertNil(idle.endDate)
        XCTAssertEqual(idle.sessionCompletedAt, actualEnd)
        XCTAssertEqual(idle.updatedAt, recoveryTime)
        XCTAssertEqual(idle.todayFocusSeconds, 73)
        XCTAssertEqual(idle.frozenSeconds, 600)
        XCTAssertNil(active.recoveringRecordedFinish(recordID: UUID(),
            completedAt: actualEnd, todaySeconds: 73, at: recoveryTime))
    }

    func testLogicalSessionIdentitySurvivesPauseResumeAndDuplicateFinish() throws {
        FocusWidgetSharedStore.clearPendingCompletions()
        defer { FocusWidgetSharedStore.clearPendingCompletions() }
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        var snapshot = FocusWidgetSnapshot.idle
        snapshot.totalSeconds = 120
        snapshot.start(at: start)
        let id = try XCTUnwrap(snapshot.sessionID)
        XCTAssertTrue(snapshot.toggle(at: start.addingTimeInterval(10)))
        XCTAssertTrue(snapshot.toggle(at: start.addingTimeInterval(20)))
        XCTAssertEqual(snapshot.sessionID, id)
        var anotherSurface = try JSONDecoder().decode(
            FocusWidgetSnapshot.self, from: JSONEncoder().encode(snapshot)
        )
        let natural = snapshot.finish(at: start.addingTimeInterval(140))
        let duplicateNatural = anotherSurface.finish(at: start.addingTimeInterval(141))
        let first = FocusWidgetPendingCompletion(snapshot: snapshot, completedNaturally: natural)
        let duplicate = FocusWidgetPendingCompletion(snapshot: anotherSurface, completedNaturally: duplicateNatural)
        XCTAssertEqual(first.id, id)
        XCTAssertEqual(duplicate.id, id)
        FocusWidgetSharedStore.enqueuePendingCompletion(first)
        FocusWidgetSharedStore.enqueuePendingCompletion(duplicate)
        XCTAssertEqual(FocusWidgetSharedStore.loadPendingCompletions().map(\.id), [id])

        snapshot.start(at: start.addingTimeInterval(150))
        XCTAssertNotEqual(snapshot.sessionID, id)
    }

    func testWidgetFinishFreezesStopwatchElapsedTime() {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        var snapshot = FocusWidgetSnapshot.idle
        snapshot.modeRaw = "stopwatch"
        snapshot.start(at: start)

        XCTAssertFalse(snapshot.finish(at: start.addingTimeInterval(125)))
        XCTAssertEqual(snapshot.frozenSeconds, 125)
        XCTAssertEqual(snapshot.sessionCompletedAt, start.addingTimeInterval(125))
        XCTAssertFalse(snapshot.isRunning)
        XCTAssertNil(snapshot.startDate)
    }

    func testWidgetActionsDoNotOpenTheApp() {
        XCTAssertFalse(StartFocusWidgetIntent.openAppWhenRun)
        XCTAssertFalse(ToggleFocusWidgetIntent.openAppWhenRun)
        XCTAssertFalse(EndFocusWidgetIntent.openAppWhenRun)
    }

    func testPausedStopwatchSnapshotPreservesFrozenElapsedTime() throws {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let snapshot = FocusWidgetSnapshot(
            modeRaw: "stopwatch",
            title: "Reading",
            colorHex: "7C9BCE",
            isRunning: false,
            isPaused: true,
            totalSeconds: 0,
            endDate: nil,
            startDate: nil,
            frozenSeconds: 937,
            updatedAt: start
        )

        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(FocusWidgetSnapshot.self, from: data)

        XCTAssertTrue(decoded.isPaused)
        XCTAssertFalse(decoded.isRunning)
        XCTAssertEqual(decoded.modeRaw, "stopwatch")
        XCTAssertEqual(decoded.frozenSeconds, 937)
    }
    func testWidgetFinishUpdatesTodayTotalBeforeTheAppOpens() {
        let start = Calendar.current.startOfDay(for: Date()).addingTimeInterval(12 * 3600)
        var snapshot = FocusWidgetSnapshot.idle
        snapshot.updatedAt = start
        snapshot.todayFocusSeconds = 300
        snapshot.modeRaw = "stopwatch"
        snapshot.start(at: start)
        XCTAssertFalse(snapshot.finish(at: start.addingTimeInterval(120)))
        XCTAssertEqual(snapshot.todayFocusDuration(at: start.addingTimeInterval(120)), 420)
        snapshot.start(at: start.addingTimeInterval(180))
        XCTAssertEqual(snapshot.todayFocusDuration(at: start.addingTimeInterval(240)), 480)
    }

    func testWidgetTodayTotalDoesNotCarryYesterdayIntoNewSession() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let yesterday = today.addingTimeInterval(-60)
        var snapshot = FocusWidgetSnapshot.idle
        snapshot.updatedAt = yesterday
        snapshot.todayFocusSeconds = 900
        XCTAssertEqual(snapshot.todayFocusDuration(at: today), 0)
        snapshot.start(at: today)
        XCTAssertEqual(snapshot.todayFocusDuration(at: today.addingTimeInterval(60)), 60)
    }
    func testOneTimeFocusRestoresUsualWidgetPlanWithoutChangingCompletionEvent() throws {
        let now = Date(timeIntervalSinceReferenceDate: 800_000_000)
        var snapshot = FocusWidgetSnapshot.idle
        snapshot.totalSeconds = 600
        snapshot.restoreAfterFocusSeconds = 1500
        snapshot.start(at: now)
        let sessionID = try XCTUnwrap(snapshot.sessionID)
        // Round-trip while running to verify the temporary plan is durable.
        snapshot = try JSONDecoder().decode(FocusWidgetSnapshot.self, from: JSONEncoder().encode(snapshot))
        XCTAssertEqual(snapshot.restoreAfterFocusSeconds, 1500)
        XCTAssertTrue(snapshot.finish(at: now.addingTimeInterval(601)))
        let event = FocusWidgetPendingCompletion(snapshot: snapshot, completedNaturally: true)
        let idle = snapshot.idleAfterOneTimeFocus()
        XCTAssertEqual(event.id, sessionID)
        XCTAssertEqual(event.snapshot.totalSeconds, 600)
        XCTAssertEqual(event.snapshot.frozenSeconds, 0)
        XCTAssertEqual(idle.totalSeconds, 1500)
        XCTAssertEqual(idle.frozenSeconds, 1500)
        XCTAssertEqual(idle.sessionID, sessionID)
        XCTAssertEqual(idle.sessionCompletedAt, snapshot.sessionCompletedAt)
        XCTAssertNil(idle.restoreAfterFocusSeconds)
        XCTAssertEqual(idle.todayFocusSeconds, snapshot.todayFocusSeconds)
        var next = idle
        next.start(at: now.addingTimeInterval(620))
        XCTAssertEqual(next.totalSeconds, 1500)
        XCTAssertNotEqual(next.sessionID, sessionID)
    }


    func testTodayClockUsesAbsoluteDatesAndCapsCountdownAtDeadline() {
        let now = Calendar.current.startOfDay(for: Date()).addingTimeInterval(9 * 3600)
        var snapshot = FocusWidgetSnapshot.idle
        snapshot.updatedAt = now
        snapshot.todayFocusSeconds = 300
        snapshot.totalSeconds = 600
        snapshot.start(at: now)
        let later = now.addingTimeInterval(120)
        let clock = snapshot.todayClock(at: later)
        XCTAssertEqual(clock, .countdown(start: now.addingTimeInterval(-300), end: now.addingTimeInterval(600)))
        XCTAssertFalse(snapshot.hasExpiredCountdown(at: later))
        XCTAssertTrue(snapshot.hasExpiredCountdown(at: now.addingTimeInterval(600)))
        XCTAssertEqual(snapshot.todayClock(at: now.addingTimeInterval(601)), .fixed(900))
        XCTAssertTrue(snapshot.toggle(at: later))
        XCTAssertEqual(snapshot.todayClock(at: later.addingTimeInterval(120)), .fixed(420))
    }

    func testTodayClockKeepsRestSessionsStaticAndReanchorsStopwatch() {
        let now = Calendar.current.startOfDay(for: Date()).addingTimeInterval(11 * 3600)
        var snapshot = FocusWidgetSnapshot.idle
        snapshot.updatedAt = now
        snapshot.todayFocusSeconds = 90
        snapshot.modeRaw = "stopwatch"
        snapshot.start(at: now)
        let later = now.addingTimeInterval(30)
        XCTAssertEqual(snapshot.todayClock(at: later), .stopwatch(start: now.addingTimeInterval(-90)))
        snapshot.isFocusSession = false
        XCTAssertEqual(snapshot.todayClock(at: later), .fixed(90))
    }

    func testExpiredPauseIntentFinishesInsteadOfLeavingZeroRunning() async throws {
        let original = FocusWidgetSharedStore.load()
        FocusWidgetSharedStore.clearPendingCompletions()
        _ = FocusWidgetSharedStore.consumeCommand()
        defer {
            FocusWidgetSharedStore.clearPendingCompletions()
            _ = FocusWidgetSharedStore.consumeCommand()
            FocusWidgetSharedStore.save(original)
        }
        let now = Date()
        var expired = FocusWidgetSnapshot.idle
        expired.totalSeconds = 60
        expired.start(at: now.addingTimeInterval(-90))
        let identity = try XCTUnwrap(expired.sessionID)
        FocusWidgetSharedStore.save(expired)
        _ = try await ToggleFocusWidgetIntent().perform()
        let settled = FocusWidgetSharedStore.load()
        XCTAssertFalse(settled.isRunning)
        XCTAssertFalse(settled.isPaused)
        XCTAssertNil(settled.endDate)
        // The host may consume the event while the intent awaits ActivityKit.
        if let pending = FocusWidgetSharedStore.loadPendingCompletions().first {
            XCTAssertEqual(pending.id, identity)
            XCTAssertTrue(pending.completedNaturally)
            XCTAssertEqual(pending.snapshot.frozenSeconds, 0)
        }
    }

}
