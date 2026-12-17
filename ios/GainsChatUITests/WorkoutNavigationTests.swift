import XCTest

final class WorkoutNavigationTests: XCTestCase {
    @MainActor
    func testRelaunchShowsBottomOfLatestReply() {
        let app = XCUIApplication()
        let suffix = String((0..<6).map { _ in "abcdefghijk".randomElement()! })
        let exercise = "row " + suffix
        launch(app, sets: [100, 110, 120].map { (exercise, $0, 5) })

        let draft = app.descendants(matching: .any)["chatDraft"].firstMatch
        XCTAssertTrue(draft.waitForExistence(timeout: 10))
        for weight in [100, 110, 120] {
            draft.tap()
            draft.typeText("\(exercise) \(weight) 5")
            app.buttons["Send"].tap()
            XCTAssertTrue(loggedSet(in: app, exerciseSuffix: suffix, load: "\(weight) lb × 5").waitForExistence(timeout: 5))
        }
        XCTAssertTrue(app.staticTexts[exercise + " 120 5"].waitForExistence(timeout: 5))

        app.terminate()
        app.launch()

        let reply = loggedSet(in: app, exerciseSuffix: suffix, load: "120 lb × 5")
        XCTAssertTrue(reply.waitForExistence(timeout: 5))
        func assertAtEnd() {
            XCTAssertTrue(reply.buttons["Undo"].wait(for: \.isHittable, toEqual: true, timeout: 3))
            let gap = draft.frame.minY - reply.frame.maxY
            XCTAssertGreaterThanOrEqual(gap, 0, "The reply should end above the composer.")
            XCTAssertLessThan(gap, 50, "A full transcript should stop at its last reply.")
        }
        assertAtEnd()
        let transcript = app.scrollViews["chatTranscript"]
        transcript.swipeDown()
        XCTAssertGreaterThan(reply.frame.maxY, draft.frame.minY)
        draft.tap()
        assertAtEnd()
        transcript.swipeUp(velocity: .fast)
        assertAtEnd()
    }

    @MainActor
    func testShortTurnsStackUntilTheTranscriptFills() {
        let app = XCUIApplication()
        app.launchArguments = ["--workout-ui-test"]
        app.launchEnvironment["GAINS_UI_TEST_STORE"] = "GainsChatUITest-\(UUID().uuidString)"
        app.launch()

        let draft = app.descendants(matching: .any).matching(identifier: "chatDraft").firstMatch
        XCTAssertTrue(draft.waitForExistence(timeout: 10))
        let run = String(UUID().uuidString.prefix(6))
        var previous: XCUIElement?
        var previousY: CGFloat = 0
        var stacked = false
        var scrolled = false
        for index in 1...7 {
            // The test agent returns a consistently short clarification.
            let prompt = "Squat 2 sets \(run) \(index)"
            draft.tap()
            draft.typeText(prompt)
            app.buttons["Send"].tap()

            let bubble = app.staticTexts[prompt]
            XCTAssertTrue(bubble.waitForExistence(timeout: 5))
            let y = bubble.frame.minY
            let top = app.navigationBars["Chat"].frame.maxY
            XCTAssertLessThan(bubble.frame.maxY, draft.frame.minY)
            if let previous {
                XCTAssertGreaterThanOrEqual(y, top)
                if abs(previous.frame.minY - previousY) < 3 {
                    XCTAssertGreaterThan(y, previousY)
                    XCTAssertTrue(previous.isHittable)
                    stacked = true
                } else {
                    XCTAssertLessThan(previous.frame.minY, previousY)
                    XCTAssertLessThan(draft.frame.minY - bubble.frame.maxY, 125,
                                      "Short replies should not leave a screen of empty space.")
                    scrolled = true
                }
            }
            if stacked && scrolled { break }
            previous = bubble
            previousY = y
        }
        XCTAssertTrue(stacked, "Short messages should keep the previous exchange visible.")
        XCTAssertTrue(scrolled, "A full transcript should scroll to show the latest exchange.")
    }

    @MainActor
    func testTappingTranscriptDismissesKeyboardAndKeepsDraft() throws {
        let app = XCUIApplication()
        launch(app, sets: [])
        let draft = app.descendants(matching: .any)["chatDraft"].firstMatch
        XCTAssertTrue(draft.waitForExistence(timeout: 10))
        draft.tap()
        draft.typeText("unsent set")
        let keyboard = app.keyboards.firstMatch
        try XCTSkipUnless(keyboard.waitForExistence(timeout: 3), "Requires the software keyboard")
        app.staticTexts["Log a top set"].tap()
        XCTAssertTrue(keyboard.waitForNonExistence(timeout: 5))
        XCTAssertEqual(draft.value as? String, "unsent set")
        draft.tap()
        XCTAssertTrue(keyboard.waitForExistence(timeout: 5))
    }

    @MainActor
    func testSidebarDragAndTapOutside() {
        let app = XCUIApplication()
        app.launchArguments = ["--workout-ui-test"]
        app.launchEnvironment["GAINS_UI_TEST_STORE"] = "GainsChatUITest-\(UUID().uuidString)"
        app.launch()

        let menu = app.buttons["Open navigation"]
        let close = app.buttons["Close navigation"]
        XCTAssertTrue(menu.waitForExistence(timeout: 10))
        XCTAssertFalse(close.exists)
        let menuCenterY = menu.frame.midY

        let edge = app.coordinate(withNormalizedOffset: CGVector(dx: 0.04, dy: 0.48))
        let shortReveal = app.coordinate(withNormalizedOffset: CGVector(dx: 0.21, dy: 0.48))
        let longReveal = app.coordinate(withNormalizedOffset: CGVector(dx: 0.69, dy: 0.48))
        let vertical = app.coordinate(withNormalizedOffset: CGVector(dx: 0.04, dy: 0.70))

        edge.press(forDuration: 0.05, thenDragTo: vertical, withVelocity: .slow, thenHoldForDuration: 0.15)
        XCTAssertFalse(close.exists)
        edge.press(forDuration: 0.05, thenDragTo: shortReveal, withVelocity: .slow, thenHoldForDuration: 0.15)
        XCTAssertFalse(close.exists)
        edge.press(forDuration: 0.05, thenDragTo: longReveal, withVelocity: .slow, thenHoldForDuration: 0.15)
        guard close.waitForExistence(timeout: 5) else { return XCTFail("Expected the toolbar close button") }
        XCTAssertFalse(menu.isHittable)
        XCTAssertTrue(close.isHittable)
        XCTAssertEqual(close.frame.midY, menuCenterY, accuracy: 3)
        XCTAssertGreaterThan(close.frame.midX, app.frame.midX)
        XCTAssertEqual(app.buttons.matching(identifier: "Close navigation").count, 1)

        longReveal.press(forDuration: 0.05, thenDragTo: edge, withVelocity: .slow, thenHoldForDuration: 0.15)
        XCTAssertTrue(menu.waitForExistence(timeout: 5))
        XCTAssertFalse(close.exists)

        menu.tap()
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        close.tap()
        XCTAssertTrue(menu.waitForExistence(timeout: 5))
        XCTAssertFalse(close.exists)

        menu.tap()
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.96, dy: 0.48)).tap()
        XCTAssertTrue(menu.waitForExistence(timeout: 5))
        XCTAssertFalse(close.exists)
    }

    @MainActor
    func testNewLoggedSetCardSupportsEditAndUndo() {
        let app = XCUIApplication()
        let suffix = String((0..<6).map { _ in "abcdefghijk".randomElement()! })
        launch(app, sets: [("row " + suffix, 155, 5)])

        let draft = app.descendants(matching: .any).matching(identifier: "chatDraft").firstMatch
        XCTAssertTrue(draft.waitForExistence(timeout: 10))
        draft.tap()
        draft.typeText("row \(suffix) 155 5")
        app.buttons["Send"].tap()
        let card = loggedSet(in: app, exerciseSuffix: suffix, load: "155 lb × 5")
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Log set"].exists)
        card.buttons["Edit"].tap()
        let editor = app.navigationBars["Edit set"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        editor.buttons["Cancel"].tap()
        XCTAssertTrue(editor.waitForNonExistence(timeout: 5))
        XCTAssertTrue(card.buttons["Undo"].wait(for: \.isHittable, toEqual: true, timeout: 5))
        card.buttons["Undo"].tap()
        let confirmation = app.alerts["Remove this entry?"]
        XCTAssertTrue(confirmation.waitForExistence(timeout: 5))
        confirmation.buttons["Cancel"].tap()
        XCTAssertTrue(card.exists)
        card.buttons["Undo"].tap()
        XCTAssertTrue(confirmation.waitForExistence(timeout: 5))
        confirmation.buttons["Remove Entry"].tap()
        XCTAssertTrue(app.staticTexts["Change undone."].firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(card.exists)
    }

    @MainActor
    func testRemovalConfirmationUsesCardFooter() throws {
        let app = XCUIApplication()
        let suffix = String((0..<6).map { _ in "abcdefghijk".randomElement()! })
        let exercise = "row " + suffix
        let removals = ["Remove the last set": ["exercise": exercise, "count": 1],
                        "Remove both sets": ["exercise": exercise, "count": 2]]
        app.launchEnvironment["GAINS_UI_TEST_REMOVALS"] = String(
            decoding: try JSONSerialization.data(withJSONObject: removals), as: UTF8.self
        )
        launch(app, sets: [(exercise, 150, 6), (exercise, 155, 5)])

        let draft = app.descendants(matching: .any)["chatDraft"].firstMatch
        XCTAssertTrue(draft.waitForExistence(timeout: 10))
        for (weight, reps) in [(150, 6), (155, 5)] {
            draft.tap()
            draft.typeText("\(exercise) \(weight) \(reps)")
            app.buttons["Send"].tap()
            XCTAssertTrue(loggedSet(in: app, exerciseSuffix: suffix, load: "\(weight) lb × \(reps)").waitForExistence(timeout: 5))
        }

        for (prompt, title) in [("Remove the last set", "Remove set"), ("Remove both sets", "Remove 2 sets")] {
            draft.tap()
            draft.typeText(prompt)
            app.buttons["Send"].tap()

            let remove = app.buttons[title]
            let cancel = app.buttons["Cancel"]
            XCTAssertTrue(remove.waitForExistence(timeout: 5))
            // The two-set preview can extend below the visible chat when the keyboard is open.
            if !remove.isHittable {
                let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.44))
                let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.24))
                start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
            }
            XCTAssertTrue(cancel.wait(for: \.isHittable, toEqual: true, timeout: 5))
            XCTAssertTrue(remove.wait(for: \.isHittable, toEqual: true, timeout: 5))
            XCTAssertEqual(cancel.frame.midY, remove.frame.midY, accuracy: 1)
            XCTAssertLessThan(cancel.frame.maxX, remove.frame.minX)
            XCTAssertGreaterThanOrEqual(cancel.frame.height, 44)
            XCTAssertGreaterThanOrEqual(remove.frame.height, 44)

            if title == "Remove set" {
                cancel.tap()
                XCTAssertTrue(app.staticTexts["Change cancelled."].waitForExistence(timeout: 5))
            } else {
                remove.tap()
                XCTAssertTrue(app.staticTexts["2 top sets removed."].waitForExistence(timeout: 5))
            }
        }
    }

    @MainActor
    func testCombinedCardAndSentMessageCopyMenu() {
        let app = XCUIApplication()
        let suffix = String((0..<6).map { _ in "abcdefghijk".randomElement()! })
        let exercise = "row " + suffix
        launch(app, sets: [(exercise, 100, 6), (exercise, 120, 5)])
        let draft = app.descendants(matching: .any).matching(identifier: "chatDraft").firstMatch
        XCTAssertTrue(draft.waitForExistence(timeout: 10))
        let first = exercise + " 100 6"
        draft.tap()
        draft.typeText(first)
        app.buttons["Send"].tap()
        let firstCard = loggedSet(in: app, exerciseSuffix: suffix, load: "100 lb × 6")
        let baseline = firstCard.descendants(matching: .any)["firstSetBaseline"].firstMatch
        XCTAssertTrue(baseline.waitForExistence(timeout: 5))
        app.staticTexts[first].firstMatch.press(forDuration: 1)
        let copy = app.buttons["Copy"].firstMatch
        XCTAssertTrue(copy.waitForExistence(timeout: 5))
        copy.tap()

        draft.tap()
        draft.typeText(exercise + " 120 5")
        app.buttons["Send"].tap()
        let card = loggedSet(in: app, exerciseSuffix: suffix, load: "120 lb × 5")
        let chart = card.descendants(matching: .any)["sessionOutline"].firstMatch
        XCTAssertTrue(chart.waitForExistence(timeout: 5))
        XCTAssertTrue(card.staticTexts["currentMax"].label.contains("140 lb"))
        XCTAssertTrue(card.staticTexts["lastSetLine"].label.contains("100 lb"))
        XCTAssertTrue(card.descendants(matching: .any)["sessionOutline"].exists)
        XCTAssertTrue(card.buttons["Edit"].exists)
        XCTAssertTrue(card.buttons["Undo"].exists)
    }

    @MainActor
    func testLoggedSetIsReachableFromLog() throws {
        // The sidebar keeps other navigation stacks alive, including matching exercise rows.
        func visible(_ query: XCUIElementQuery) throws -> XCUIElement {
            XCTAssertTrue(query.firstMatch.waitForExistence(timeout: 5))
            return try XCTUnwrap(query.allElementsBoundByIndex.first(where: { $0.isHittable }))
        }

        let app = XCUIApplication()
        let exercise = "Barbell Bench Press " + String(UUID().uuidString.prefix(6))
        launch(app, sets: [(exercise, 155, 5)], prompt: "bp 155 5")
        let draft = app.descendants(matching: .any).matching(identifier: "chatDraft").firstMatch
        XCTAssertTrue(draft.waitForExistence(timeout: 10))
        draft.tap()
        draft.typeText("bp 155 5")
        app.buttons["Send"].tap()
        XCTAssertTrue(loggedSet(in: app, exerciseSuffix: exercise, load: "155 lb × 5").waitForExistence(timeout: 5))
        XCTAssertFalse(app.tabBars.firstMatch.exists)
        draft.tap()
        draft.typeText("draft to keep")
        let menu = app.buttons.matching(identifier: "Open navigation")
        try visible(menu).tap()
        XCTAssertTrue(app.buttons["sidebar.chat"].isSelected)
        app.buttons["Close navigation"].tap()
        XCTAssertTrue(menu.firstMatch.waitForExistence(timeout: 5))
        try visible(menu).tap()
        app.buttons["sidebar.logs"].tap()
        let bench = app.buttons.containing(NSPredicate(format: "label CONTAINS[c] %@", exercise))
        try visible(bench).tap()
        let history = app.staticTexts["History"]
        XCTAssertTrue(history.waitForExistence(timeout: 5))
        XCTAssertTrue(history.isHittable)
        let question = app.descendants(matching: .any)["askAboutLift"].firstMatch
        question.tap()
        question.typeText("unsent question")
        let keyboard = app.keyboards.firstMatch
        let softwareKeyboard = keyboard.exists
        history.tap()
        if softwareKeyboard { XCTAssertTrue(keyboard.waitForNonExistence(timeout: 5)) }
        XCTAssertEqual(question.value as? String, "unsent question")
        let estimate = app.staticTexts["Estimated 1RM"].firstMatch
        XCTAssertFalse(estimate.exists && estimate.isHittable)
        let exerciseBar = app.navigationBars.matching(identifier: exercise)
        exerciseBar.buttons["Edit"].tap()
        XCTAssertTrue(exerciseBar.buttons["Done"].exists)
        exerciseBar.buttons["Done"].tap()
        app.buttons["View Progress"].tap()
        XCTAssertTrue(estimate.waitForExistence(timeout: 5))
        XCTAssertTrue(estimate.isHittable)
        XCTAssertTrue(exerciseBar.firstMatch.exists)
        XCTAssertFalse(history.exists && history.isHittable)
        XCTAssertTrue(app.buttons["3M"].isSelected)
        app.buttons["1M"].tap()
        try visible(exerciseBar.buttons.matching(identifier: "Progress")).tap()
        XCTAssertTrue(app.navigationBars["Progress"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Last 5 sessions"].exists)
        XCTAssertFalse(app.buttons["1M"].exists)
        try visible(bench).tap()
        XCTAssertTrue(exerciseBar.firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["1M"].isSelected)
        try visible(menu).tap()
        XCTAssertTrue(app.buttons["sidebar.progress"].isSelected)
        app.buttons["sidebar.logs"].tap()
        XCTAssertTrue(history.waitForExistence(timeout: 5))
        XCTAssertTrue(history.isHittable)
        try visible(menu).tap()
        XCTAssertTrue(app.buttons["sidebar.logs"].isSelected)
        app.buttons["sidebar.settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].exists)
        try visible(menu).tap()
        app.buttons["sidebar.chat"].tap()
        XCTAssertEqual(draft.value as? String, "draft to keep")
        try visible(menu).tap()
        app.buttons["sidebar.progress"].tap()
        XCTAssertTrue(exerciseBar.firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["1M"].isSelected)
        try visible(menu).tap()
        app.buttons["sidebar.logs"].tap()
        XCTAssertTrue(history.waitForExistence(timeout: 5))
        XCTAssertTrue(history.isHittable)
        try visible(exerciseBar.buttons.matching(identifier: "Log")).tap()
        XCTAssertTrue(app.searchFields["Search exercises"].waitForExistence(timeout: 5))
        try visible(menu).tap()
        app.buttons["sidebar.chat"].tap()
        XCTAssertTrue(app.staticTexts["bp 155 5"].firstMatch.exists)
    }

    @MainActor
    private func launch(_ app: XCUIApplication, sets: [(String, Int, Int)], prompt: String? = nil) {
        var fixtures: [String: [String: Any]] = [:]
        for (exercise, weight, reps) in sets {
            fixtures[prompt ?? "\(exercise) \(weight) \(reps)"] = ["exercise": exercise, "weight": weight, "reps": reps]
        }
        app.launchArguments = ["--workout-ui-test"]
        app.launchEnvironment["GAINS_UI_TEST_STORE"] = "GainsChatUITest-\(UUID().uuidString)"
        app.launchEnvironment["GAINS_UI_TEST_SETS"] = String(decoding: try! JSONSerialization.data(withJSONObject: fixtures), as: UTF8.self)
        app.launch()
    }

    @MainActor
    private func loggedSet(in app: XCUIApplication, exerciseSuffix: String, load: String) -> XCUIElement {
        app.otherElements.matching(NSPredicate(format: "identifier BEGINSWITH %@", "loggedSetCard."))
            .containing(NSPredicate(format: "label CONTAINS[c] %@", exerciseSuffix))
            .containing(.staticText, identifier: load)
            .firstMatch
    }
}
