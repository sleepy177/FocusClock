import XCTest
@testable import FocusClock

final class FocusWidgetSnapshotTests: XCTestCase {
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

    func testWidgetCommandIsConsumedExactlyOnce() {
        FocusWidgetSharedStore.postCommand("sync")

        XCTAssertEqual(FocusWidgetSharedStore.consumeCommand(), "sync")
        XCTAssertNil(FocusWidgetSharedStore.consumeCommand())
    }

    func testWidgetActionsDoNotOpenTheApp() {
        XCTAssertFalse(StartFocusWidgetIntent.openAppWhenRun)
        XCTAssertFalse(ToggleFocusWidgetIntent.openAppWhenRun)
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
}
