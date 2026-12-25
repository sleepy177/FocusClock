import Foundation
import XCTest
import UIKit

/// One owner-requested recording of the completed current product source.
/// Real controls, fresh synthetic local data, no injected chat phase,
/// service credentials, network success fixture or altered product code.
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
        let fm = FileManager.default
        var events: [String] = []
        func note(_ s: String) {
            events.append(s)
            print("TOUR: " + s); fflush(stdout)
            try? events.joined(separator: "\n").write(to: docs.appendingPathComponent("focusclock-owner-tour.steps"), atomically: true, encoding: .utf8)
        }
        defer { try? Data().write(to: docs.appendingPathComponent("focusclock-owner-tour.ended")) }
        func element(_ id: String) -> XCUIElement {
            let b = app.buttons[id].firstMatch
            if b.exists { return b }
            return app.descendants(matching: .any).matching(identifier: id).firstMatch
        }
        func ready(_ x: XCUIElement, _ time: TimeInterval = 3) -> Bool {
            XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true AND hittable == true"),
                object: x)], timeout: time) == .completed
        }
        @discardableResult func tap(_ id: String, _ time: TimeInterval = 5) -> Bool {
            let x = element(id)
            guard ready(x,time) else { note("not available: " + id); return false }
            x.tap(); note("tap " + id); Thread.sleep(forTimeInterval: 0.40)
            return true
        }
        /// Use only the actual accessibility element's real visible frame,
        /// never a guessed keyboard-relative screen ratio.
        func tapMeasuredButton(_ id: String, keyboard: XCUIElement? = nil) -> Bool {
            let button = app.buttons[id].firstMatch
            if ready(button,1.2) {
                note("actual AX " + id + " frame=" + NSStringFromCGRect(button.frame))
                button.tap()
                return true
            }
            guard button.exists else { note("AX absent: " + id); return false }
            let f = button.frame.intersection(app.frame)
            note("actual measured " + id + " frame=" + NSStringFromCGRect(f))
            guard !f.isNull, f.width >= 38, f.height >= 38 else { return false }
            if let keyboard, keyboard.exists, keyboard.frame.contains(CGPoint(x:f.midX,y:f.midY)) {
                note("button frame covered by actual keyboard: " + id)
                return false
            }
            app.coordinate(withNormalizedOffset: CGVector(dx:(f.midX-app.frame.minX)/app.frame.width,
                                                          dy:(f.midY-app.frame.minY)/app.frame.height)).tap()
            return true
        }

        XCTAssertTrue(ready(element("timer.primary"),45), "Real focus screen did not appear")
        try Data().write(to: docs.appendingPathComponent("focusclock-owner-tour.began"))
        let readyMarker = docs.appendingPathComponent("focusclock-owner-tour.recording")
        for _ in 0..<80 {
            if fm.fileExists(atPath: readyMarker.path) { break }
            Thread.sleep(forTimeInterval: 0.20)
        }
        XCTAssertTrue(fm.fileExists(atPath: readyMarker.path),"Recorder did not start before actual walkthrough")
        Thread.sleep(forTimeInterval: 1.5)
        note("actual focus page")

        // Main tabs are direct; no artificial timing or injected UI.
        _ = tap("dock.3",6)
        sleep(1)
        if tap("dock.4",6), ready(element("mori.insights.orb"),15) {
            sleep(1)
            if tap("mori.insights.orb",5) {
                let grip = element("mori.composer.handle")
                if ready(grip,15) {
                    note("actual intact avatar portal and health-only entry")
                    sleep(4)
                    grip.coordinate(withNormalizedOffset: CGVector(dx:0.5,dy:0.5))
                        .press(forDuration:0.60, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx:0.92,dy:0.64)))
                    note("physical drag toward right parked bar")
                    sleep(3)
                    _ = tap("mori.composer.docked",5)
                    sleep(2)
                } else { note("grip not verified") }

                let field = app.textViews["mori.composer"].firstMatch
                let kb = app.keyboards.firstMatch
                if ready(field,6) {
                    field.tap()
                    if kb.waitForExistence(timeout:6) {
                        for title in ["Continue","继续"] {
                            let onboarding = app.buttons[title].firstMatch
                            if onboarding.exists && onboarding.isHittable { onboarding.tap(); break }
                        }
                        field.typeText("Could you help me make a gentle ten-minute focus plan, with a short pause and a simple way to resume?")
                        note("real native editor typed a benign offline question; frame=" + NSStringFromCGRect(field.frame))
                        sleep(1)
                        if tapMeasuredButton("mori.keyboard.dismiss", keyboard:kb) {
                            Thread.sleep(forTimeInterval:0.9)
                            note("actual keyboard hidden: " + String(!kb.exists))
                        } else { note("dismiss icon actual AX/frame not usable") }

                        // Prefer the real UIKit return-key delegate path so
                        // a stale estimate of keyboard position cannot lose the send.
                        if !kb.exists && ready(field,4) {
                            field.tap()
                            _ = kb.waitForExistence(timeout:4)
                        }
                        let sent = element("mori.user.message")
                        let reply = element("mori.assistant.message")
                        if kb.exists {
                            field.typeText("\n")
                            note("issued actual native keyboard Return/Send")
                        } else {
                            _ = tapMeasuredButton("mori.send")
                            note("attempted actual measured composer send")
                        }
                        // The first send is not repeated if a real message or
                        // response appeared, even if AX temporarily hides the card.
                        Thread.sleep(forTimeInterval:1.0)
                        if !sent.exists && !reply.exists && field.exists,
                           let draft = field.value as? String, draft.contains("gentle ten-minute") {
                            note("draft still visibly retained; one real button fallback")
                            _ = tapMeasuredButton("mori.send",keyboard:kb)
                        }
                        note(sent.waitForExistence(timeout:7) ? "actual user message AX observed" : "user message AX not observed")
                        note(reply.waitForExistence(timeout:12) ? "actual offline reply AX observed" : "offline reply AX not observed")
                        note("keyboard after send hidden: " + String(!kb.exists))
                        sleep(2)
                    } else { note("native software keyboard did not appear") }
                } else { note("native editable field not hittable") }
                _ = tap("mori.close",8)
                sleep(2)
            }
        }
        // Show the previously owner-approved original task expansion
        // without committing any unnecessary task record.
        if tap("dock.3",6), tap("task.new",5) {
            sleep(2)
            _ = tap("task.editor.cancel",5)
            sleep(1)
        }
        _ = tap("dock.0",5)
        sleep(2)
        note("requested single latest Mori appearance walkthrough ended")
    }
}
