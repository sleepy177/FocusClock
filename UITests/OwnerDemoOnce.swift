import Foundation
import XCTest

/// Exactly one owner-requested recording of already-delivered #781.
/// No real user data, fixture injection, network reply, or altered app source.
final class OwnerDemoOnce: XCTestCase {
    @MainActor
    func testWalkthrough() throws {
        executionTimeAllowance = 360
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-zilvzhong.v7.language", "zh-Hans",
            "-focusclock.mori.offline.v1", "YES",
            "-focusclock.timer.hasConfiguredInitialDuration.v1", "YES",
            "-zilvzhong.v7.focusMinutes", "25"]
        app.launch()
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        var events: [String] = []
        func note(_ s: String) {
            events.append(s); print("TOUR: " + s); fflush(stdout)
            try? events.joined(separator: "\n").write(to: docs.appendingPathComponent("focusclock-owner-tour.steps"), atomically: true, encoding: .utf8)
        }
        defer { try? Data().write(to: docs.appendingPathComponent("focusclock-owner-tour.ended")) }
        func element(_ id: String) -> XCUIElement {
            if id.hasPrefix("dock.") || id.hasPrefix("mori.appearance.") || id == "mori.composer.handle" ||
                id == "mori.composer.docked" || id == "mori.close" || id == "mori.keyboard.dismiss" || id == "mori.send" {
                let b = app.buttons[id].firstMatch
                if b.exists { return b }
            }
            return app.descendants(matching: .any).matching(identifier: id).firstMatch
        }
        func ready(_ x: XCUIElement, _ time: TimeInterval = 5) -> Bool {
            XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true AND hittable == true"),
                object: x)], timeout: time) == .completed
        }
        @discardableResult func tap(_ id: String, _ time: TimeInterval = 5) -> Bool {
            let x = element(id)
            guard ready(x,time) else { note("not available: " + id); return false }
            x.tap(); note("tap " + id); Thread.sleep(forTimeInterval: 0.65)
            return true
        }
        func touch(x: CGFloat, y: CGFloat) {
            app.coordinate(withNormalizedOffset: CGVector(dx:x,dy:y)).tap()
        }
        func scrollTo(_ id: String) -> Bool {
            for _ in 0..<7 {
                if ready(element(id),1) { return true }
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.76))
                    .press(forDuration: 0.08, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.25)))
                Thread.sleep(forTimeInterval: 0.6)
            }
            return ready(element(id),3)
        }
        func keyboardToolbarY(_ kb: XCUIElement) -> CGFloat {
            let f = kb.frame
            if kb.exists && f.height > 40 {
                return max(0.25, min(0.85, (f.minY - app.frame.minY - 32) / app.frame.height))
            }
            return 0.57
        }

        XCTAssertTrue(ready(element("timer.primary"),40), "Real focus screen did not appear")
        try Data().write(to: docs.appendingPathComponent("focusclock-owner-tour.began"))
        sleep(3)

        // Demonstrate the actual local color setting and real live preview.
        if tap("dock.5",10), scrollTo("mori.appearance.swatch.mint") {
            note("actual appearance settings reached")
            sleep(1)
            _ = tap("mori.appearance.swatch.iris",4)
            sleep(2)
            _ = tap("mori.appearance.swatch.peach",4)
            sleep(2)
            _ = tap("mori.appearance.reset",4)
            sleep(2)
            _ = tap("mori.appearance.swatch.mint",4)
            sleep(2)
        } else { note("appearance controls not verified") }

        if tap("dock.4",10), ready(element("mori.insights.orb"),20) {
            sleep(2)
            if tap("mori.insights.orb",6) {
                let grip = element("mori.composer.handle")
                if ready(grip,15) {
                    // Full sweep on the actual idle outline, then actual
                    // vertical park and one sweep on that same capsule.
                    sleep(5)
                    grip.coordinate(withNormalizedOffset: CGVector(dx:0.5,dy:0.5))
                        .press(forDuration:0.60, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx:0.93,dy:0.64)))
                    note("actual long-press drag toward right edge")
                    sleep(5)
                    _ = tap("mori.composer.docked",8)
                    sleep(3)
                } else { note("grip not verified") }

                let field = app.textViews["mori.composer"].firstMatch
                var editorTapped = false
                if ready(field,5) { field.tap(); editorTapped = true }
                else if field.exists {
                    let f = field.frame.intersection(app.frame)
                    if !f.isNull && f.width >= 44 && f.height >= 30 {
                        touch(x:(f.midX-app.frame.minX)/app.frame.width, y:(f.midY-app.frame.minY)/app.frame.height)
                        editorTapped = true
                    }
                }
                let kb = app.keyboards.firstMatch
                if editorTapped && kb.waitForExistence(timeout: 5) {
                    for title in ["Continue","继续"] {
                        let onboarding = app.buttons[title].firstMatch
                        if onboarding.exists && onboarding.isHittable { onboarding.tap(); break }
                    }
                    field.typeText("How can I focus for ten minutes?")
                    note("real native keyboard and benign offline draft")
                    sleep(1)
                    let dismiss = app.buttons["mori.keyboard.dismiss"].firstMatch
                    if ready(dismiss,1) { dismiss.tap(); note("keyboard dismiss AX tap") }
                    else { touch(x:0.73,y:keyboardToolbarY(kb)); note("visible keyboard icon coordinate tap") }
                    sleep(2)
                    let hidden = !kb.exists
                    note("keyboard hidden: " + String(hidden))
                    let send = app.buttons["mori.send"].firstMatch
                    if ready(send,1) { send.tap(); note("actual send AX tap") }
                    else {
                        // The #776 actual capture demonstrated these same
                        // real visible composer positions. No text is injected.
                        touch(x: hidden ? 0.88 : 0.865, y: hidden ? 0.906 : keyboardToolbarY(kb))
                        note("visible send icon coordinate tap")
                    }
                    sleep(2)
                    let sent = element("mori.user.message")
                    note(sent.waitForExistence(timeout:8) ? "actual user message AX observed" : "user message AX not observed")
                    let reply = element("mori.assistant.message")
                    note(reply.waitForExistence(timeout:15) ? "actual offline reply AX observed" : "offline reply AX not observed")
                    sleep(2)
                } else { note("native keyboard input not verified") }
                _ = tap("mori.close",8)
                sleep(2)
            }
        }
        // Short actual core page context; no other auto test or capture.
        _ = tap("dock.3",7)
        sleep(1)
        _ = tap("dock.0",7)
        sleep(1)
        note("requested single appearance walkthrough ended")
    }
}
