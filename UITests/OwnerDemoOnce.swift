import Foundation
import XCTest

/// The one narrowly authorized continuation of the owner's requested #776
/// recording. No app-source changes or invented reply/timing.
final class OwnerDemoOnce: XCTestCase {
    @MainActor
    func testWalkthrough() throws {
        executionTimeAllowance = 240
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-zilvzhong.v7.language", "zh-Hans", "-focusclock.mori.offline.v1", "YES",
            "-focusclock.timer.hasConfiguredInitialDuration.v1", "YES", "-zilvzhong.v7.focusMinutes", "25"]
        app.launch()
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        var events: [String] = []
        func note(_ message: String) {
            events.append(message)
            print("TOUR: " + message); fflush(stdout)
            try? events.joined(separator: "\n").write(to: docs.appendingPathComponent("focusclock-owner-tour.steps"),
                atomically: true, encoding: .utf8)
        }
        defer { try? Data().write(to: docs.appendingPathComponent("focusclock-owner-tour.ended")) }
        func target(_ id: String) -> XCUIElement {
            app.descendants(matching: .any).matching(identifier: id).firstMatch
        }
        func ready(_ element: XCUIElement, timeout: TimeInterval = 6) -> Bool {
            XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true AND hittable == true"),
                object: element)], timeout: timeout) == .completed
        }
        @discardableResult func tap(_ id: String, timeout: TimeInterval = 8) -> Bool {
            let item = target(id)
            guard ready(item, timeout: timeout) else { note("unavailable " + id); return false }
            item.tap(); note("tapped " + id)
            return true
        }
        func touch(x: CGFloat, y: CGFloat) {
            app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)).tap()
        }
        // Both coordinates below are grounded in the preceding real #776
        // capture, 108 seconds/83.5 seconds (not guessed app state).
        func visibleKeyboardToolbarY(_ keyboard: XCUIElement) -> CGFloat {
            let frame = keyboard.frame
            if keyboard.exists, frame.height > 40 {
                return max(0.25, min(0.85, (frame.minY - app.frame.minY - 32) / app.frame.height))
            }
            return 0.57
        }
        XCTAssertTrue(tap("dock.4", timeout: 35))
        XCTAssertTrue(ready(target("mori.insights.orb"), timeout: 35))
        try Data().write(to: docs.appendingPathComponent("focusclock-owner-tour.began"))
        sleep(3)
        XCTAssertTrue(tap("mori.insights.orb"))
        // Let the genuine normal transition settle, no fake waiting state.
        XCTAssertTrue(ready(target("mori.composer.handle"), timeout: 20))
        sleep(2)
        let field = app.textViews["mori.composer"].firstMatch
        if ready(field, timeout: 8) {
            field.tap()
        } else if field.exists {
            let f = field.frame.intersection(app.frame)
            XCTAssertFalse(f.isNull)
            XCTAssertGreaterThanOrEqual(f.width, 44)
            touch(x: (f.midX - app.frame.minX) / app.frame.width,
                y: (f.midY - app.frame.minY) / app.frame.height)
        } else {
            note("editor not available"); return
        }
        let keyboard = app.keyboards.firstMatch
        guard keyboard.waitForExistence(timeout: 5) else { note("keyboard not visible"); return }
        for title in ["Continue", "继续"] {
            let onboarding = app.buttons[title].firstMatch
            if onboarding.exists && onboarding.isHittable { onboarding.tap(); break }
        }
        field.typeText("How can I focus for ten minutes?")
        note("real native keyboard and clean offline draft typed")
        sleep(1)
        // The observed blue composer shows a keyboard icon at x .73 and
        // arrow button at x .865. Use actual touch even if AX is mis-grouped.
        let keyIcon = app.buttons["mori.keyboard.dismiss"].firstMatch
        if ready(keyIcon, timeout: 1) {
            keyIcon.tap(); note("actual keyboard dismiss AX button")
        } else {
            touch(x: 0.73, y: visibleKeyboardToolbarY(keyboard))
            note("actual keyboard dismiss icon coordinate")
        }
        sleep(2)
        let hidden = !keyboard.exists
        note("keyboard hidden: " + String(hidden))
        let send = app.buttons["mori.send"].firstMatch
        if ready(send, timeout: 1) {
            send.tap(); note("actual send AX button tap")
        } else {
            touch(x: hidden ? 0.88 : 0.865, y: hidden ? 0.906 : visibleKeyboardToolbarY(keyboard))
            note("actual visible send icon coordinate")
        }
        // Observe, never synthesize or artificially prolong a reply.
        sleep(2)
        let sent = target("mori.user.message")
        note(sent.waitForExistence(timeout: 8) ? "local user message observed" : "local user message AX not observed")
        let reply = target("mori.assistant.message")
        note(reply.waitForExistence(timeout: 15) ? "real offline reply observed" : "real offline reply AX not observed")
        sleep(2)
        _ = tap("mori.close", timeout: 5)
        sleep(2)
        note("short continuation finished")
    }
}
