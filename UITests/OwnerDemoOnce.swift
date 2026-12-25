import Foundation
import XCTest

/// Owner-requested single demonstration of the unmodified #776 app.
/// Only clean synthetic local user interactions; no online requests.
final class OwnerDemoOnce: XCTestCase {
    @MainActor
    func testWalkthrough() throws {
        executionTimeAllowance = 480
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-zilvzhong.v7.language", "zh-Hans", "-focusclock.mori.offline.v1", "YES",
            "-focusclock.timer.hasConfiguredInitialDuration.v1", "YES", "-zilvzhong.v7.focusMinutes", "25"]
        app.launch()

        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        var visited: [String] = []
        func note(_ s: String) {
            visited.append(s)
            print("TOUR: " + s, terminator: "\n"); fflush(stdout)
            try? visited.joined(separator: "\n").write(to: docs.appendingPathComponent("focusclock-owner-tour.steps"), atomically: true, encoding: .utf8)
        }
        defer { try? Data().write(to: docs.appendingPathComponent("focusclock-owner-tour.ended")) }
        func target(_ id: String) -> XCUIElement {
            if id == "mori.composer" { return app.textViews[id].firstMatch }
            if id == "task.editor.title" { return app.textFields[id].firstMatch }
            if id.hasPrefix("dock.") || id.hasPrefix("timer.") || id.hasPrefix("swipe.delete.") ||
                id.hasPrefix("swipe.cancel.") || id == "mori.send" || id == "mori.close" ||
                id == "mori.composer.docked" || id == "mori.keyboard.dismiss" || id == "insights.detail.back" {
                let b = app.buttons[id].firstMatch
                if b.exists { return b }
            }
            return app.descendants(matching: .any).matching(identifier: id).firstMatch
        }
        func ready(_ x: XCUIElement, _ timeout: TimeInterval = 5) -> Bool {
            let predicate = NSPredicate(format: "exists == true AND hittable == true")
            return XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: x)], timeout: timeout) == .completed
        }
        @discardableResult func tap(_ id: String, timeout: TimeInterval = 5) -> Bool {
            let x = target(id)
            guard ready(x, timeout) else { note("unavailable: " + id); return false }
            x.tap()
            note("tap: " + id)
            Thread.sleep(forTimeInterval: 0.75)
            return true
        }
        func row(_ prefix: String) -> XCUIElement {
            app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix)).firstMatch
        }
        func drag(_ from: CGFloat, _ to: CGFloat, row: XCUIElement) {
            let y = max(0.06, min(0.94, (row.frame.midY - app.frame.minY) / max(1, app.frame.height)))
            app.coordinate(withNormalizedOffset: CGVector(dx: from, dy: y))
                .press(forDuration: 0.12, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: to, dy: y)))
            Thread.sleep(forTimeInterval: 0.8)
        }
        func rail(_ card: XCUIElement, kind: String) {
            guard ready(card, 5) else { note("missing " + kind + " row"); return }
            let key = String(card.identifier.dropFirst("swipe.card.".count))
            drag(0.88, 0.47, row: card)
            let remove = target("swipe.delete." + key)
            note(kind + " rail delete visible: " + String(ready(remove, 3)))
            Thread.sleep(forTimeInterval: 0.8)
            drag(0.15, 0.88, row: card)
            drag(0.92, 0.045, row: card)
            let cancel = target("swipe.cancel." + key)
            if ready(cancel, 2) {
                note(kind + " deep confirmation visible")
                cancel.tap()
            } else if ready(remove, 2) {
                remove.tap()
                note(kind + " explicit confirmation")
                if ready(cancel, 2) { cancel.tap() }
            }
            Thread.sleep(forTimeInterval: 0.6)
            if card.exists { drag(0.12, 0.9, row: card) }
        }
        func hideTutorial() {
            for title in ["Continue", "继续"] {
                let b = app.buttons[title].firstMatch
                if b.exists && b.isHittable { b.tap(); note("dismiss initial keyboard tutorial"); break }
            }
        }
        func tapEditor(_ item: XCUIElement) -> Bool {
            if ready(item, 8) { item.tap(); return true }
            guard item.exists else { return false }
            let f = item.frame.intersection(app.frame)
            guard !f.isNull, f.width >= 44, f.height >= 30 else { return false }
            // Coordinate fallback is an actual touch inside the visible
            // native editor, not an injected text value or custom state.
            app.coordinate(withNormalizedOffset: CGVector(dx: (f.midX - app.frame.minX) / app.frame.width,
                dy: (f.midY - app.frame.minY) / app.frame.height)).tap()
            return true
        }
        func dateDetailBack() -> Bool {
            if tap("insights.detail.back", timeout: 12) { return true }
            return false
        }

        XCTAssertTrue(ready(target("timer.primary"), 40), "No actual focus screen")
        try Data().write(to: docs.appendingPathComponent("focusclock-owner-tour.began"))
        sleep(4)

        // Create an actual local history record, not a test fixture.
        if tap("timer.primary") {
            sleep(12)
            _ = tap("timer.primary")
            _ = tap("timer.primary")
            if tap("timer.end") { _ = tap("timer.end") }
        }
        if tap("dock.4", timeout: 12) {
            if tap("insights.day.detail", timeout: 15) {
                let rec = row("swipe.card.rec_")
                rail(rec, kind: "history")
                _ = dateDetailBack()
            }
            // The owner most recently asked for the actual Mori design,
            // so record that before spending time on the remaining tabs.
            if tap("mori.insights.orb", timeout: 35) {
                let grip = target("mori.composer.handle")
                if ready(grip, 20) {
                    sleep(2)
                    grip.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                        .press(forDuration: 0.60, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.66)))
                    note("Mori actual long press drag")
                    sleep(2)
                    _ = tap("mori.composer.docked", timeout: 8)
                }
                let field = target("mori.composer")
                if tapEditor(field) {
                    let keyboard = app.keyboards.firstMatch
                    if keyboard.waitForExistence(timeout: 5) {
                        hideTutorial()
                        field.typeText("How can I focus for ten minutes?")
                        note("Mori real keyboard and typed local draft")
                        _ = tap("mori.keyboard.dismiss", timeout: 4)
                        if tap("mori.send", timeout: 8) {
                            let sent = target("mori.user.message")
                            if sent.waitForExistence(timeout: 10) { note("Mori real local send observed") }
                            let reply = target("mori.assistant.message")
                            note(reply.waitForExistence(timeout: 25) ? "offline reply observed" : "offline reply not observed")
                            sleep(2)
                        }
                    } else { note("Mori keyboard not observed") }
                } else { note("Mori editor unavailable after return") }
                _ = tap("mori.close", timeout: 8)
            }
            // Use the date labels emitted by the real week/month controls.
            let locale = Locale(identifier: "zh_Hans")
            let today = Date()
            if ready(app.buttons["周"].firstMatch, 6) {
                app.buttons["周"].tap(); note("week selected")
                let label = today.formatted(.dateTime.weekday(.wide).month().day().locale(locale))
                let week = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", label)).firstMatch
                if !ready(week, 3) { app.swipeUp() }
                if ready(week, 6) { week.tap(); note("real week date tapped"); _ = dateDetailBack() }
            }
            if ready(app.buttons["月"].firstMatch, 6) {
                app.buttons["月"].tap(); note("month selected")
                let label = today.formatted(.dateTime.year().month(.wide).day().weekday(.wide).locale(locale))
                let month = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", label)).firstMatch
                if !ready(month, 3) { app.swipeUp() }
                if ready(month, 6) { month.tap(); note("real month date tapped"); _ = dateDetailBack() }
            }
        }
        if tap("dock.3", timeout: 12), tap("task.new", timeout: 12) {
            let field = target("task.editor.title")
            if tapEditor(field) {
                _ = app.keyboards.firstMatch.waitForExistence(timeout: 4)
                hideTutorial()
                field.typeText("Reading")
                _ = tap("task.editor.save", timeout: 8)
            }
            rail(row("swipe.card.task_"), kind: "task")
        }
        _ = tap("dock.5", timeout: 12)
        _ = tap("dock.0", timeout: 12)
        sleep(1)
        note("walkthrough ended")
    }
}
