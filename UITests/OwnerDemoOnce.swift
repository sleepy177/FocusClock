import Foundation
import XCTest

/// User-requested, offline walkthrough. Never included in the app target.
final class OwnerDemoOnce: XCTestCase {
    @MainActor
    func testWalkthrough() throws {
        executionTimeAllowance = 360
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-zilvzhong.v7.language", "zh-Hans", "-focusclock.mori.offline.v1", "YES",
            "-focusclock.timer.hasConfiguredInitialDuration.v1", "YES", "-zilvzhong.v7.focusMinutes", "25"]
        app.launch()
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        var visited: [String] = []
        func target(_ id: String) -> XCUIElement {
            if id == "mori.composer" { return app.textViews[id].firstMatch }
            if id == "task.editor.title" { return app.textFields[id].firstMatch }
            return app.descendants(matching: .any).matching(identifier: id).firstMatch
        }
        func ready(_ item: XCUIElement, _ timeout: TimeInterval = 3) -> Bool {
            item.waitForExistence(timeout: timeout) && item.isHittable
        }
        @discardableResult func tap(_ id: String) -> Bool {
            let item = target(id)
            guard ready(item) else { visited.append("unavailable: " + id); return false }
            print("TOUR step " + id, terminator: "\n"); fflush(stdout)
            item.tap()
            visited.append("tap: " + id)
            Thread.sleep(forTimeInterval: 1.0)
            return true
        }
        XCTAssertTrue(ready(target("timer.primary"), 35), "No real timer; do not record blank OS footage.")
        try Data().write(to: docs.appendingPathComponent("focusclock-owner-tour.began"))
        // Give the host a moment to attach the recorder before the first tap.
        sleep(5)
        if tap("dock.4") {
            let day = app.buttons["日"].firstMatch
            if ready(day,1) { day.tap() }
            if tap("insights.day.detail") { _ = tap("insights.detail.back") }
            if tap("mori.insights.orb") {
                sleep(2)
                let grip = target("mori.composer.handle")
                if ready(grip) {
                    grip.coordinate(withNormalizedOffset: CGVector(dx:0.5,dy:0.5))
                        .press(forDuration:0.60,thenDragTo:app.coordinate(withNormalizedOffset:CGVector(dx:0.93,dy:0.66)))
                    sleep(1)
                    _ = tap("mori.composer.docked")
                }
                let field = target("mori.composer")
                if ready(field) {
                    field.tap()
                    if app.keyboards.firstMatch.waitForExistence(timeout:3) {
                        field.typeText("How can I focus for ten minutes?")
                        if tap("mori.send") {
                            let reply = target("mori.assistant.message")
                            visited.append(reply.waitForExistence(timeout:12) ? "offline reply appeared" : "offline reply not observed")
                            sleep(2)
                        }
                    }
                }
                _ = tap("mori.close")
            }
        }
        if target("mori.close").exists { _ = tap("mori.close") }
        sleep(2)
        try visited.joined(separator:"\n").write(to:docs.appendingPathComponent("focusclock-owner-tour.steps"),atomically:true,encoding:.utf8)
        try Data().write(to: docs.appendingPathComponent("focusclock-owner-tour.ended"))
    }
}
