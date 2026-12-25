import XCTest

/// UI smoke test of the actual built app, not a scripted recreation of its artwork.
/// Uses a fresh simulator with no health permissions or personal data.
final class MoriVisualUITests: XCTestCase {
    // Keep a few fixed-state QA frames from the clean local simulator.
    // Never record the screen or capture any online conversation.
    @MainActor
    private func keepFrame(_ name: String) {
        let frame = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        frame.name = name
        frame.lifetime = .keepAlways
        add(frame)
    }

    /// Each visual segment has its own bounded test, so a blocked swipe
    /// cannot suppress the real screenshots of unrelated pages.
    @MainActor
    private func visualReviewApp(route: String? = nil) -> XCUIApplication {
        continueAfterFailure = false
        executionTimeAllowance = 180
        let app = XCUIApplication()
        app.launchArguments += ["-zilvzhong.v7.language", "zh-Hans", "-focusclock.mori.offline.v1", "YES",
                                "-focusclock.timer.hasConfiguredInitialDuration.v1", "YES", "-zilvzhong.v7.focusMinutes", "25"]
        if let route {
            app.launchEnvironment["FOCUSCLOCK_QA_STATIC_ROUTE"] = route
            app.launchArguments += ["-focusclock.qa.route", route]
        }
        app.launch()
        return app
    }
    @MainActor
    private func reviewControl(_ id: String, in app: XCUIApplication, timeout: TimeInterval = 12) -> XCUIElement {
        // The native UITabBar exposes buttons, and the editor exposes TextFields.
        // Narrow those heavy AX searches on slow hosted simulators, instead of
        // walking every descendent of the entire app for each predicate poll.
        let control: XCUIElement
        if id.hasPrefix("dock.") {
            control = app.buttons.matching(identifier: id).firstMatch
        } else if id == "mori.composer" {
            control = app.textViews.matching(identifier: id).firstMatch
        } else if id == "task.editor.title" || id == "task.editor.category" {
            control = app.textFields.matching(identifier: id).firstMatch
        } else if id == "mori.health.show" || id == "mori.close" || id == "mori.send" {
            control = app.buttons.matching(identifier: id).firstMatch
        } else {
            control = app.descendants(matching: .any).matching(identifier: id).firstMatch
        }
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true AND hittable == true"), object: control)
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: timeout), .completed, "Missing live control: \(id)")
        return control
    }

    @MainActor
    private func settledFrame(_ label: String) {
        sleep(1)
        keepFrame(label)
    }

    @MainActor
    func testVisual01MoriForReview() throws {
        let app = visualReviewApp()
        func waitForControl(_ id: String, timeout: TimeInterval = 12) -> XCUIElement {
            reviewControl(id, in: app, timeout: timeout)
        }
        func element(_ id: String) -> XCUIElement {
            app.descendants(matching: .any).matching(identifier: id).firstMatch
        }
        // Observe the real initial page before asking the Dock to navigate.
        // The first Intel-runner launch has taken over 80 seconds in CI.
        _ = waitForControl("timer.primary", timeout: 30)
        waitForControl("dock.4", timeout: 30).tap()
        let orb = waitForControl("mori.insights.orb")
        settledFrame("10-insights-and-idle-mori")
        orb.tap()
        let composer = waitForControl("mori.composer", timeout: 18)
        settledFrame("12-mori-health-composer")
        let sendTarget = element("mori.send")
        XCTAssertTrue(sendTarget.exists)
        XCTAssertGreaterThanOrEqual(sendTarget.frame.width, 43.5)
        XCTAssertGreaterThanOrEqual(sendTarget.frame.height, 43.5)
        composer.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 8))
        settledFrame("13-mori-keyboard")
        let detailOrb = element("mori.detail.orb")
        let firstHealthTitle = app.staticTexts["活动能量"]
        XCTAssertTrue(detailOrb.exists)
        XCTAssertTrue(firstHealthTitle.exists)
        XCTAssertGreaterThanOrEqual(firstHealthTitle.frame.minY, detailOrb.frame.maxY - 4,
                                    "Opening an empty composer must not put the first health title behind the orb.")
        // Show the actual draft while keeping this audit offline.
        composer.typeText("Focus QA")
        settledFrame("14-mori-draft")
        let closeControl = waitForControl("mori.close")
        XCTAssertGreaterThanOrEqual(closeControl.frame.width, 43.5)
        XCTAssertGreaterThanOrEqual(closeControl.frame.height, 43.5)
        closeControl.tap()
        let returnedOrb = element("mori.insights.orb")
        let returnReady = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true AND hittable == true"), object: returnedOrb)
        let returnResult = XCTWaiter.wait(for: [returnReady], timeout: 12)
        settledFrame("15-mori-return-before-assertion")
        XCTAssertEqual(returnResult, .completed, "Mori must return to the original interactive orb even when the keyboard was open.")
        XCTAssertFalse(element("mori.close").exists)
        XCTAssertFalse(app.keyboards.firstMatch.exists, "Closing Mori must release the software keyboard.")
        settledFrame("15-mori-return")
    }

    @MainActor
    func testVisual02FocusForReview() throws {
        let app = visualReviewApp()
        func waitForControl(_ id: String, timeout: TimeInterval = 12) -> XCUIElement {
            reviewControl(id, in: app, timeout: timeout)
        }
        let timer = waitForControl("timer.primary", timeout: 20)
        settledFrame("01-focus-idle")
        timer.tap()
        _ = waitForControl("timer.status")
        settledFrame("02-focus-running")
        timer.tap()
        settledFrame("03-focus-paused")
        // Exercise the real two-step end confirmation; never bypass it.
        let endControl = waitForControl("timer.end")
        endControl.tap()
        settledFrame("04a-focus-end-confirmation")
        endControl.tap()
        settledFrame("04b-focus-after-end")

    }

    @MainActor
    func testVisual03TasksForReview() throws {
        let app = visualReviewApp()
        func waitForControl(_ id: String, timeout: TimeInterval = 12) -> XCUIElement {
            reviewControl(id, in: app, timeout: timeout)
        }
        settledFrame("05-before-task-dock")
        waitForControl("dock.3").tap()
        let newTask = waitForControl("task.new")
        settledFrame("05-tasks-empty")
        newTask.tap()
        let taskTitle = waitForControl("task.editor.title")
        taskTitle.tap()
        taskTitle.typeText("Reading")
        settledFrame("06-task-editor-keyboard")
        waitForControl("task.editor.save").tap()
        _ = waitForControl("task.new")
        let row = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "swipe.card.task_")
        ).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        settledFrame("07-task-list")
        let y = (row.frame.midY - app.frame.minY) / app.frame.height
        let right = app.coordinate(withNormalizedOffset: CGVector(dx: 0.88, dy: y))
        let left = app.coordinate(withNormalizedOffset: CGVector(dx: 0.10, dy: y))
        right.press(forDuration: 0.12, thenDragTo: left)
        settledFrame("08-notification-rail")
        left.press(forDuration: 0.12, thenDragTo: right)

    }

    @MainActor
    func testVisual04SettingsInsightsForReview() throws {
        let app = visualReviewApp()
        func waitForControl(_ id: String, timeout: TimeInterval = 12) -> XCUIElement {
            reviewControl(id, in: app, timeout: timeout)
        }
        waitForControl("dock.5").tap()
        _ = waitForControl("settings.motto")
        settledFrame("09-settings")
        waitForControl("dock.4").tap()
        _ = waitForControl("mori.insights.orb")
        settledFrame("10a-insights")
        app.swipeUp()
        settledFrame("10b-insights-content-under-floating-chrome")
        app.swipeDown()
        settledFrame("10c-insights-scroll-return")
        let day = app.buttons["日"]
        if day.waitForExistence(timeout: 5) { day.tap() }
        let date = waitForControl("insights.day.detail")
        date.tap()
        let back = waitForControl("insights.detail.back")
        settledFrame("11-insights-day")
        back.tap()
        _ = waitForControl("mori.insights.orb")
    }

    /// Deliberate static fixtures use the actual native row renderer.
    /// These frames are not gesture acceptance; the swipe test below
    /// independently checks the real drag, reverse and confirmation.
    @MainActor
    func testVisual05NotificationFixtureForReview() throws {
        for route in ["tasks-mid", "tasks-open", "tasks-deep"] {
            let app = visualReviewApp(route: route)
            let row = app.descendants(matching: .any).matching(
                identifier: "swipe.card.task_DAB0999F-9D5A-4A70-83E9-8DAF6F152735").firstMatch
            let exists = row.waitForExistence(timeout: 25)
            settledFrame("fixture-\(route)-before-assertion")
            XCTAssertTrue(exists, "Expected the unsaved native notification fixture.")
            XCTAssertTrue(row.label.contains("Reading and reviewing tomorrow's plan"))
            XCTAssertLessThan(row.frame.width, app.frame.width - 75, "The fixture must render the expanded rail, not its resting card.")
            settledFrame("fixture-\(route)")
            app.terminate()
        }
    }

    @MainActor
    func testVisual06CalendarForReview() throws {
        let app = visualReviewApp(route: "insights-month")
        let month = app.buttons["月"]
        let exists = month.waitForExistence(timeout: 25)
        settledFrame("fixture-insights-month-before-assertion")
        XCTAssertTrue(exists && month.isSelected, "The actual calendar month route must be selected.")
        settledFrame("fixture-insights-month")
    }

    /// Entirely local: no backend reply, no health data or permission.
    /// Check focus handoff and date navigation with the actual app controls.
    @MainActor
    func testLocalMotionAcrossTabsAndFields() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-zilvzhong.v7.language", "zh-Hans", "-focusclock.mori.offline.v1", "YES",
                                "-focusclock.timer.hasConfiguredInitialDuration.v1", "YES", "-zilvzhong.v7.focusMinutes", "25"]
        app.launch()
        func element(_ id: String) -> XCUIElement {
            app.descendants(matching: .any).matching(identifier: id).firstMatch
        }
        _ = reviewControl("timer.primary", in: app, timeout: 20)
        reviewControl("dock.3", in: app).tap()
        let newTask = reviewControl("task.new", in: app)
        newTask.tap()
        let title = reviewControl("task.editor.title", in: app)
        title.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 8), "Task title must accept real keyboard input.")
        title.typeText("Motion QA")
        let titleWritten = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value CONTAINS %@", "Motion QA"), object: title)
        let titleResult = XCTWaiter.wait(for: [titleWritten], timeout: 25)
        keepFrame("task-title-real-input-before-assertion")
        XCTAssertEqual(titleResult, .completed, "Typed title must appear in its actual field.")
        XCTAssertTrue((title.value as? String)?.contains("Motion QA") == true)
        let category = reviewControl("task.editor.category", in: app)
        category.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 8))
        category.typeText("Reading")
        let categoryWritten = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value CONTAINS %@", "Reading"), object: category)
        let categoryResult = XCTWaiter.wait(for: [categoryWritten], timeout: 25)
        keepFrame("task-category-real-input-before-assertion")
        XCTAssertEqual(categoryResult, .completed)
        XCTAssertTrue((category.value as? String)?.contains("Reading") == true)
        keepFrame("task-category-focus")
        XCTAssertTrue((title.value as? String)?.contains("Motion QA") == true)
        reviewControl("task.editor.save", in: app, timeout: 25).tap()
        XCTAssertTrue(newTask.waitForExistence(timeout: 20))
        let savedRow = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@ AND label CONTAINS %@",
                        "swipe.card.task_", "Motion QA", "Reading")).firstMatch
        XCTAssertTrue(savedRow.waitForExistence(timeout: 25), "Both typed values must persist in the actual newly saved task.")
        reviewControl("dock.5", in: app, timeout: 25).tap()
        XCTAssertTrue(element("settings.motto").waitForExistence(timeout: 10))
        sleep(1)
        reviewControl("dock.4", in: app, timeout: 25).tap()
        let orb = element("mori.insights.orb")
        XCTAssertTrue(orb.waitForExistence(timeout: 12))
        let week = app.buttons["周"]
        XCTAssertTrue(week.waitForExistence(timeout: 8))
        week.tap()
        sleep(1)
        let day = app.buttons["日"]
        XCTAssertTrue(day.waitForExistence(timeout: 8))
        day.tap()
        let date = element("insights.day.detail")
        let dateReady = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: date)
        XCTAssertEqual(XCTWaiter.wait(for: [dateReady], timeout: 8), .completed)
        let startY = date.frame.midY
        date.tap()
        XCTAssertTrue(element("insights.detail.records").waitForExistence(timeout: 8))
        let back = element("insights.detail.back")
        XCTAssertTrue(back.waitForExistence(timeout: 8))
        let backReady = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: back)
        XCTAssertEqual(XCTWaiter.wait(for: [backReady], timeout: 8), .completed)
        keepFrame("insights-day")
        back.tap()
        let returned = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: date)
        XCTAssertEqual(XCTWaiter.wait(for: [returned], timeout: 8), .completed)
        XCTAssertEqual(date.frame.midY, startY, accuracy: 4, "Returning must preserve the source position.")
        // Reopen and validate the interactive edge preview returns to the
        // same live date, not a second copy of the underlying page.
        date.tap()
        XCTAssertTrue(back.waitForExistence(timeout: 8))
        let readyAgain = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: back)
        XCTAssertEqual(XCTWaiter.wait(for: [readyAgain], timeout: 8), .completed)
        let edge = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.52))
        let edgeReturnEndpoint = app.coordinate(withNormalizedOffset: CGVector(dx: 0.78, dy: 0.52))
        edge.press(forDuration: 0.10, thenDragTo: edgeReturnEndpoint)
        let swipeReturned = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: date)
        XCTAssertEqual(XCTWaiter.wait(for: [swipeReturned], timeout: 8), .completed)
        XCTAssertEqual(date.frame.midY, startY, accuracy: 4)
        // Close as soon as the control appears (before the travelling
        // renderer necessarily reaches its destination), then re-enter.
        orb.tap()
        let earlyClose = element("mori.close")
        XCTAssertTrue(earlyClose.waitForExistence(timeout: 8))
        XCTAssertTrue(earlyClose.isHittable)
        earlyClose.tap()
        let recovered = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: orb)
        XCTAssertEqual(XCTWaiter.wait(for: [recovered], timeout: 12), .completed)
        orb.tap()
        keepFrame("local-reopened-mori-before-hit-assertions")
        let composer = reviewControl("mori.composer", in: app, timeout: 25)
        XCTAssertTrue(composer.isHittable)
        let originalComposer = composer.frame
        XCTAssertGreaterThanOrEqual(originalComposer.height, 43.5, "Native editable surface itself must own the full touch target.")
        let healthButton = reviewControl("mori.health.show", in: app, timeout: 25)
        XCTAssertTrue(healthButton.isHittable)
        XCTAssertGreaterThanOrEqual(healthButton.frame.width, 43.5)
        XCTAssertGreaterThanOrEqual(healthButton.frame.height, 43.5)
        let originalHealthButton = healthButton.frame
        composer.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.5)).tap()
        let keyboard = app.keyboards.firstMatch
        XCTAssertTrue(keyboard.waitForExistence(timeout: 8))
        sleep(1)
        XCTAssertLessThanOrEqual(composer.frame.maxY, keyboard.frame.minY + 4,
                                 "Floating composer must remain above the software keyboard.")
        XCTAssertLessThan(composer.frame.midY, originalComposer.midY)
        XCTAssertEqual(healthButton.frame.midY, originalHealthButton.midY, accuracy: 4,
                       "The top chrome must not move with the keyboard.")
        composer.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)).tap()
        composer.typeText("I keep getting distracted")
        XCTAssertTrue((composer.value as? String)?.contains("I keep getting distracted") == true)
        sleep(1)
        let close = element("mori.close")
        XCTAssertTrue(close.isHittable)
        close.tap()
        XCTAssertTrue(orb.waitForExistence(timeout: 12))
        let orbReady = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: orb)
        XCTAssertEqual(XCTWaiter.wait(for: [orbReady], timeout: 12), .completed)
        orb.tap()
        XCTAssertTrue(composer.waitForExistence(timeout: 12))
        XCTAssertTrue((composer.value as? String)?.contains("I keep getting distracted") == true)
        let handle = element("mori.composer.handle")
        XCTAssertTrue(handle.waitForExistence(timeout: 8))
        handle.tap()
        sleep(1)
        XCTAssertFalse(composer.exists)
        handle.tap()
        XCTAssertTrue(composer.waitForExistence(timeout: 8))
        XCTAssertTrue((composer.value as? String)?.contains("I keep getting distracted") == true)
        // Actual Core ML inference from the bundled model, not a simulated reply.
        element("mori.send").tap()
        let reply = element("mori.assistant.message")
        XCTAssertTrue(reply.waitForExistence(timeout: 45))
        XCTAssertTrue(reply.label.contains("On-device suggestion"))
        XCTAssertTrue(reply.label.contains("15") || reply.label.contains("10"))
        let healthShortcut = element("mori.health.show")
        XCTAssertTrue(healthShortcut.waitForExistence(timeout: 8))
        let healthReady = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == true AND hittable == true"), object: healthShortcut)
        XCTAssertEqual(XCTWaiter.wait(for: [healthReady], timeout: 8), .completed)
        healthShortcut.tap()
        let healthGrant = element("mori.health.grant")
        XCTAssertTrue(healthGrant.waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["同意并发送"].exists, "Local messages must not request network consent.")
        close.tap()
        XCTAssertTrue(orb.waitForExistence(timeout: 12))

        // The orb exists during return but the source view is not yet
        // interactive. Wait for the actual Dock hit target, not existence.
        let timerTab = element("dock.0")
        let timerReady = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: timerTab)
        XCTAssertEqual(XCTWaiter.wait(for: [timerReady], timeout: 12), .completed)
        timerTab.tap()
        let primary = element("timer.primary")
        let status = element("timer.status")
        XCTAssertTrue(primary.waitForExistence(timeout: 12))
        func waitForStatus(_ value: String, file: StaticString = #filePath, line: UInt = #line) {
            let predicate = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", value), object: status)
            XCTAssertEqual(XCTWaiter.wait(for: [predicate], timeout: 8), .completed, "Expected timer status: \(value)", file: file, line: line)
        }
        primary.tap()
        waitForStatus("专注中")
        keepFrame("timer-running")
        sleep(1)
        primary.tap()
        waitForStatus("已暂停")
        sleep(1)
        primary.tap()
        waitForStatus("专注中")
        sleep(1)
        primary.tap()
        waitForStatus("已暂停")
        let end = element("timer.end")
        XCTAssertTrue(end.waitForExistence(timeout: 8))
        end.tap()
        // Slower taps must still confirm this session, without silently
        // reverting to the first tap after three seconds.
        sleep(4)
        XCTAssertEqual(end.label, "确认结束")
        end.tap()
        waitForStatus("准备专注")
        XCTAssertFalse(end.exists)
    }

    @MainActor
    func testOptionalRhythmSuggestion() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        // Synthetic local history establishes a comparable pattern before
        // the timer starts. No real user records or health data are supplied.
        let now = Date().timeIntervalSinceReferenceDate
        let fixtures: [[String: Any]] = [720, 840, 1500, 1500].enumerated().map { index, duration in
            ["id": UUID().uuidString, "title": "Focus QA", "mode": "countdown",
             "durationSeconds": duration, "colorHex": "#0A84FF",
             "completedAt": now - Double(index + 1) * 60, "plannedSeconds": 1500,
             "wasInterrupted": index < 2]
        }
        let history = try JSONSerialization.data(withJSONObject: fixtures)
        app.launchEnvironment["FOCUSCLOCK_UI_HISTORY_B64"] = history.base64EncodedString()
        app.launchArguments += ["-zilvzhong.v7.language", "zh-Hans", "-focusclock.mori.offline.v1", "YES",
                                "-focusclock.timer.hasConfiguredInitialDuration.v1", "YES", "-zilvzhong.v7.focusMinutes", "25"]
        app.launch()
        func element(_ id: String) -> XCUIElement {
            app.descendants(matching: .any).matching(identifier: id).firstMatch
        }
        let timer = element("dock.0")
        XCTAssertTrue(timer.waitForExistence(timeout: 15))
        XCTAssertTrue(element("timer.primary").waitForExistence(timeout: 8))
        let suggestion = element("timer.rhythm.suggestion")
        XCTAssertTrue(suggestion.waitForExistence(timeout: 8))
        XCTAssertTrue(suggestion.label.contains("10"))
        suggestion.tap()
        let digits = element("timer.digits")
        let changed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", "10:00"), object: digits)
        XCTAssertEqual(XCTWaiter.wait(for: [changed], timeout: 8), .completed)
        XCTAssertFalse(suggestion.exists)
        app.terminate()
    }

    @MainActor
    func testInsightsMoriKeyboardAndReturn() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-zilvzhong.v7.language", "zh-Hans", "-focusclock.mori.offline.v1", "NO",
                                "-focusclock.timer.hasConfiguredInitialDuration.v1", "YES", "-zilvzhong.v7.focusMinutes", "25"]
        app.launch()

        func element(_ id: String) -> XCUIElement {
            app.descendants(matching: .any).matching(identifier: id).firstMatch
        }
        _ = reviewControl("timer.primary", in: app, timeout: 30)
        let insights = reviewControl("dock.4", in: app, timeout: 25)
        insights.tap()
        let orb = reviewControl("mori.insights.orb", in: app)
        orb.tap()

        let close = element("mori.close")
        XCTAssertTrue(close.waitForExistence(timeout: 12))
        XCTAssertTrue(element("mori.health.grant").waitForExistence(timeout: 8))
        // The opening surface may exist before its actual hit targets settle.
        // Keep the real hittable requirement, not merely an existence check.
        // Capture before querying: an invalid AX activation point can throw
        // immediately, and otherwise suppress all diagnostic screenshots.
        keepFrame("online-composer-before-readiness-assertion")
        let composer = reviewControl("mori.composer", in: app, timeout: 25)
        XCTAssertTrue(composer.isHittable, "Actual online composer must be hittable after the particle reveal.")
        let restingFrame = composer.frame
        XCTAssertTrue(restingFrame.minY.isFinite && restingFrame.width > 40 && restingFrame.height >= 43.5)
        let healthButton = reviewControl("mori.health.show", in: app, timeout: 25)
        XCTAssertGreaterThanOrEqual(healthButton.frame.width, 43.5)
        XCTAssertGreaterThanOrEqual(healthButton.frame.height, 43.5)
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

        let handle = element("mori.composer.handle")
        XCTAssertTrue(handle.waitForExistence(timeout: 8))
        handle.tap()
        sleep(1)
        XCTAssertFalse(composer.exists, "The reading mode must free the composer layout area.")
        XCTAssertTrue(handle.isHittable)
        handle.tap()
        XCTAssertTrue(composer.waitForExistence(timeout: 8))
        XCTAssertTrue(composer.isHittable)

        XCTAssertTrue(close.isHittable)
        close.tap()
        XCTAssertTrue(orb.waitForExistence(timeout: 12))
        sleep(3)
        XCTAssertTrue(orb.isHittable)
        orb.tap()
        XCTAssertTrue(close.waitForExistence(timeout: 12))
        // Previous chat history must no longer hide health cards on re-entry.
        let health = element("mori.health.grant")
        XCTAssertTrue(health.waitForExistence(timeout: 8))
        XCTAssertTrue(health.isHittable)
        sleep(2)
        close.tap()
        sleep(3)
    }

    @MainActor
    func testTaskSwipeRevealsActionsAndRequiresConfirmation() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-zilvzhong.v7.language", "zh-Hans"]
        app.launch()
        func element(_ id: String) -> XCUIElement {
            app.descendants(matching: .any).matching(identifier: id).firstMatch
        }
        let dock = element("dock.3")
        XCTAssertTrue(dock.waitForExistence(timeout: 15))
        dock.tap()
        let newTask = element("task.new")
        XCTAssertTrue(newTask.waitForExistence(timeout: 8))
        newTask.tap()
        let title = element("task.editor.title")
        XCTAssertTrue(title.waitForExistence(timeout: 8))
        title.tap()
        title.typeText("Swipe QA long reading task")
        element("task.editor.save").tap()

        let candidate = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "swipe.card.task_")
        ).firstMatch
        XCTAssertTrue(candidate.waitForExistence(timeout: 10))
        let row = element(candidate.identifier)
        let originalCardFrame = row.frame
        XCTAssertTrue(row.label.contains("Swipe QA long reading task"))
        let rowKey = String(row.identifier.dropFirst("swipe.card.".count))
        let remove = element("swipe.delete." + rowKey)
        let edit = element("swipe.edit." + rowKey)
        let complete = element("swipe.complete." + rowKey)
        let y = row.frame.midY
        let upper = app.frame.minY
        let screenHeight = app.frame.height
        func drag(_ from: CGFloat, _ to: CGFloat) {
            let a = app.coordinate(withNormalizedOffset: CGVector(dx: from, dy: (y - upper) / screenHeight))
            let b = app.coordinate(withNormalizedOffset: CGVector(dx: to, dy: (y - upper) / screenHeight))
            a.press(forDuration: 0.08, thenDragTo: b)
        }
        drag(0.88, 0.10)
        XCTAssertTrue(remove.waitForExistence(timeout: 8))
        let railReady = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: remove)
        XCTAssertEqual(XCTWaiter.wait(for: [railReady], timeout: 8), .completed)
        keepFrame("notification-actions-before-assertions")
        XCTAssertTrue(edit.isHittable)
        XCTAssertTrue(complete.isHittable)
        XCTAssertGreaterThanOrEqual(row.frame.width, 96, "Keep the trailing duration visible.")
        XCTAssertEqual(row.frame.minX, originalCardFrame.minX, accuracy: 2, "Only the accessible viewport stays anchored.")
        XCTAssertEqual(row.frame.height, originalCardFrame.height, accuracy: 3, "Rigid translation must not reflow the rail.")
        XCTAssertTrue(row.label.contains("Swipe QA long reading task"), "Full title stays accessible when the leading text moves offscreen.")
        XCTAssertEqual(remove.frame.height, row.frame.height, accuracy: 4)
        XCTAssertEqual(edit.frame.height, row.frame.height, accuracy: 4)
        XCTAssertEqual(complete.frame.height, row.frame.height, accuracy: 4)
        for action in [complete, edit, remove] {
            XCTAssertEqual(action.frame.midY, row.frame.midY, accuracy: 3)
            XCTAssertGreaterThanOrEqual(action.frame.width, 43)
        }
        XCTAssertLessThan(row.frame.maxX, originalCardFrame.maxX - 100)
        XCTAssertEqual(remove.frame.maxX, originalCardFrame.maxX, accuracy: 2)
        let restingDeleteWidth = remove.frame.width
        XCTAssertLessThan(row.frame.maxX, complete.frame.minX)
        XCTAssertLessThan(complete.frame.maxX, edit.frame.minX)
        XCTAssertLessThan(edit.frame.maxX, remove.frame.minX)
        keepFrame("notification-actions")
        XCTAssertTrue(dock.isHittable)
        // Reverse the rail rather than invoking full-swipe completion.
        drag(0.12, 0.88)
        sleep(1)
        XCTAssertFalse(remove.exists)
        XCTAssertTrue(row.exists)
        XCTAssertEqual(row.frame.width, originalCardFrame.width, accuracy: 3, "Return to the original card width.")
        XCTAssertEqual(row.frame.minX, originalCardFrame.minX, accuracy: 2)
        drag(0.88, 0.10)
        XCTAssertTrue(remove.waitForExistence(timeout: 8))
        remove.tap()
        XCTAssertTrue(row.exists, "The first tap must only confirm deletion.")
        let confirmation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", "确认删除"), object: remove)
        XCTAssertEqual(XCTWaiter.wait(for: [confirmation], timeout: 8), .completed)
        // Deliberately exceed the old 3-second auto-reset window.
        sleep(4)
        XCTAssertEqual(remove.label, "确认删除")
        XCTAssertFalse(complete.exists)
        XCTAssertFalse(edit.exists)
        XCTAssertGreaterThan(remove.frame.width, restingDeleteWidth * 2)
        XCTAssertEqual(remove.frame.maxX, originalCardFrame.maxX, accuracy: 2)
        XCTAssertEqual(remove.frame.height, originalCardFrame.height, accuracy: 3)
        keepFrame("notification-delete-confirm")
        // The user scrubs back across the widened Clear area. Closing must
        // discard the armed state even if the drag began on the button.
        let insideConfirmation = (remove.frame.minX + 16 - app.frame.minX) / app.frame.width
        drag(insideConfirmation, 0.94)
        let hidden = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: remove)
        XCTAssertEqual(XCTWaiter.wait(for: [hidden], timeout: 10), .completed)
        XCTAssertTrue(row.exists)
        XCTAssertEqual(row.frame.width, originalCardFrame.width, accuracy: 3)
        drag(0.88, 0.10)
        XCTAssertTrue(remove.waitForExistence(timeout: 10))
        XCTAssertEqual(remove.label, "删除")
        XCTAssertTrue(complete.isHittable)
        XCTAssertTrue(edit.isHittable)
        XCTAssertEqual(remove.frame.width, restingDeleteWidth, accuracy: 2)
        keepFrame("notification-after-cancel")
        remove.tap()
        let rearmed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@ AND hittable == true", "确认删除"), object: remove)
        XCTAssertEqual(XCTWaiter.wait(for: [rearmed], timeout: 10), .completed)
        XCTAssertTrue(row.exists)
        remove.tap()
        let deleted = NSPredicate(format: "exists == false")
        expectation(for: deleted, evaluatedWith: row)
        waitForExpectations(timeout: 8)
    }
}
