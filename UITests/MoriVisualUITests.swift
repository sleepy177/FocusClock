import XCTest

/// UI smoke test of the actual built app, not a scripted recreation of its artwork.
/// Uses a fresh simulator with no health permissions or personal data.
final class MoriVisualUITests: XCTestCase {
    @MainActor
    func testInsightsMoriKeyboardAndReturn() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-zilvzhong.v7.language", "zh-Hans"]
        app.launch()

        func element(_ id: String) -> XCUIElement {
            app.descendants(matching: .any).matching(identifier: id).firstMatch
        }
        let insights = element("dock.4")
        XCTAssertTrue(insights.waitForExistence(timeout: 15))
        insights.tap()
        let orb = element("mori.insights.orb")
        XCTAssertTrue(orb.waitForExistence(timeout: 12))
        sleep(2)
        orb.tap()

        let close = element("mori.close")
        XCTAssertTrue(close.waitForExistence(timeout: 12))
        sleep(2)
        let composer = element("mori.composer")
        XCTAssertTrue(composer.waitForExistence(timeout: 8))
        XCTAssertTrue(composer.isHittable)
        let restingFrame = composer.frame
        composer.tap()
        composer.typeText("Hello Mori. How can I focus for ten minutes?")
        let keyboard = app.keyboards.firstMatch
        XCTAssertTrue(keyboard.waitForExistence(timeout: 8), "Software keyboard must appear in the actual app.")
        XCTAssertLessThanOrEqual(composer.frame.maxY, keyboard.frame.minY + 4, "Composer must remain above the keyboard.")
        XCTAssertLessThan(composer.frame.midY, restingFrame.midY)
        sleep(2)

        let send = element("mori.send")
        XCTAssertTrue(send.waitForExistence(timeout: 5))
        XCTAssertTrue(send.isEnabled)
        send.tap()
        let allow = app.buttons["同意并发送"]
        XCTAssertTrue(allow.waitForExistence(timeout: 8), "Fresh app must explain AI data use before sending.")
        // The simulator uses the production chat path with only this harmless
        // synthetic message. No personal health/history values are supplied.
        allow.tap()
        let message = element("mori.user.message")
        XCTAssertTrue(message.waitForExistence(timeout: 10))
        // Give the full card stack/suction and thinking transition time to play.
        let reply = element("mori.assistant.message")
        XCTAssertTrue(reply.waitForExistence(timeout: 50), "Mori should return an actual assistant response.")
        sleep(2)

        XCTAssertTrue(close.isHittable)
        close.tap()
        XCTAssertTrue(orb.waitForExistence(timeout: 12))
        sleep(3)
        XCTAssertTrue(orb.isHittable)
        orb.tap()
        XCTAssertTrue(close.waitForExistence(timeout: 12))
        sleep(2)
        close.tap()
        sleep(3)
    }
}
