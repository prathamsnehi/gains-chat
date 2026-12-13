import XCTest

final class WorkoutNavigationTests: XCTestCase {
    @MainActor
    func testShortTurnsStackUntilTheTranscriptFills() {
        let app = XCUIApplication()
        app.launchArguments = ["--workout-ui-test"]
        app.launch()

        let draft = app.descendants(matching: .any).matching(identifier: "chatDraft").firstMatch
        XCTAssertTrue(draft.waitForExistence(timeout: 10))
        let run = String(UUID().uuidString.prefix(6))
        var previous: XCUIElement?
        var previousY: CGFloat = 0
        var stacked = false
        var lifted = false
        for index in 1...7 {
            // Local clarification gives a consistently short reply without network access.
            let prompt = "Squat 2 sets \(run) \(index)"
            draft.tap()
            draft.typeText(prompt)
            app.buttons["Send"].tap()

            let bubble = app.staticTexts[prompt]
            XCTAssertTrue(bubble.waitForExistence(timeout: 5))
            let y = bubble.frame.minY
            let top = app.navigationBars["Chat"].frame.maxY + 16 + 11
            XCTAssertLessThan(bubble.frame.maxY, draft.frame.minY)
            if let previous {
                if y > previousY {
                    XCTAssertEqual(previous.frame.minY, previousY, accuracy: 3)
                    XCTAssertTrue(previous.isHittable)
                    stacked = true
                } else {
                    XCTAssertEqual(y, top, accuracy: 3)
                    lifted = true
                }
            }
            if stacked && lifted { break }
            previous = bubble
            previousY = y
        }
        XCTAssertTrue(stacked, "Short messages should keep the previous exchange visible.")
        XCTAssertTrue(lifted, "A full transcript should move the new prompt to the top.")
    }

    @MainActor
    func testSidebarDragAndTapOutside() {
        let app = XCUIApplication()
        app.launchArguments = ["--workout-ui-test"]
        app.launch()

        let menu = app.buttons["Open navigation"]
        let close = app.buttons["Close navigation"]
        XCTAssertTrue(menu.waitForExistence(timeout: 10))
        XCTAssertFalse(close.exists)

        let edge = app.coordinate(withNormalizedOffset: CGVector(dx: 0.04, dy: 0.48))
        let shortReveal = app.coordinate(withNormalizedOffset: CGVector(dx: 0.21, dy: 0.48))
        let longReveal = app.coordinate(withNormalizedOffset: CGVector(dx: 0.69, dy: 0.48))
        let vertical = app.coordinate(withNormalizedOffset: CGVector(dx: 0.04, dy: 0.70))

        edge.press(forDuration: 0.05, thenDragTo: vertical, withVelocity: .slow, thenHoldForDuration: 0.15)
        XCTAssertFalse(close.exists)
        edge.press(forDuration: 0.05, thenDragTo: shortReveal, withVelocity: .slow, thenHoldForDuration: 0.15)
        XCTAssertFalse(close.exists)
        edge.press(forDuration: 0.05, thenDragTo: longReveal, withVelocity: .slow, thenHoldForDuration: 0.15)
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        XCTAssertFalse(menu.isHittable)

        longReveal.press(forDuration: 0.05, thenDragTo: edge, withVelocity: .slow, thenHoldForDuration: 0.15)
        XCTAssertTrue(menu.waitForExistence(timeout: 5))
        XCTAssertFalse(close.exists)

        menu.tap()
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.96, dy: 0.48)).tap()
        XCTAssertTrue(menu.waitForExistence(timeout: 5))
        XCTAssertFalse(close.exists)
    }

    @MainActor
    func testNewLoggedSetCardSupportsEditAndUndo() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--workout-ui-test"]
        app.launch()

        let draft = app.descendants(matching: .any).matching(identifier: "chatDraft").firstMatch
        XCTAssertTrue(draft.waitForExistence(timeout: 10))
        draft.tap()
        draft.typeText("bp 155 5")
        app.buttons["Send"].tap()

        let cards = app.otherElements.matching(NSPredicate(format: "identifier BEGINSWITH %@", "loggedSetCard."))
        let latest = try XCTUnwrap(cards.allElementsBoundByIndex.last)
        let card = app.otherElements[latest.identifier]
        card.buttons["Edit"].tap()
        let editor = app.navigationBars["Edit set"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        editor.buttons["Cancel"].tap()
        card.buttons["Undo"].tap()
        XCTAssertTrue(app.staticTexts["Change undone."].firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(card.exists)
    }

    @MainActor
    func testCombinedCardAndSentMessageCopyMenu() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--workout-ui-test"]
        app.launch()
        let draft = app.descendants(matching: .any).matching(identifier: "chatDraft").firstMatch
        XCTAssertTrue(draft.waitForExistence(timeout: 10))
        let exercise = "row " + String((0..<6).map { _ in "abcdefghijk".randomElement()! })
        let first = exercise + " 100 6"
        draft.tap()
        draft.typeText(first)
        app.buttons["Send"].tap()
        let baseline = app.descendants(matching: .any)["firstSetBaseline"].firstMatch
        XCTAssertTrue(baseline.waitForExistence(timeout: 5))
        app.staticTexts[first].firstMatch.press(forDuration: 1)
        let copy = app.buttons["Copy"].firstMatch
        XCTAssertTrue(copy.waitForExistence(timeout: 5))
        copy.tap()

        draft.tap()
        draft.typeText(exercise + " 120 5")
        app.buttons["Send"].tap()
        let chart = app.descendants(matching: .any)["sessionOutline"].firstMatch
        XCTAssertTrue(chart.waitForExistence(timeout: 5))
        let cards = app.otherElements.matching(NSPredicate(format: "identifier BEGINSWITH %@", "loggedSetCard."))
        let card = try XCTUnwrap(cards.allElementsBoundByIndex.last)
        XCTAssertTrue(card.staticTexts["currentMax"].label.contains("140 lb"))
        XCTAssertTrue(card.staticTexts["lastSetLine"].label.contains("100 lb"))
        XCTAssertTrue(card.descendants(matching: .any)["sessionOutline"].exists)
        XCTAssertTrue(card.buttons["Edit"].exists)
        XCTAssertTrue(card.buttons["Undo"].exists)
    }

    @MainActor
    func testLoggedSetIsReachableFromLog() {
        let app = XCUIApplication()
        app.launchArguments = ["--workout-ui-test"]
        app.launch()
        let draft = app.descendants(matching: .any).matching(identifier: "chatDraft").firstMatch
        XCTAssertTrue(draft.waitForExistence(timeout: 10))
        draft.tap()
        draft.typeText("bp 155 5")
        app.buttons["Send"].tap()
        XCTAssertFalse(app.tabBars.firstMatch.exists)
        draft.tap()
        draft.typeText("draft to keep")
        let menu = app.buttons["Open navigation"]
        menu.tap()
        XCTAssertTrue(app.buttons["sidebar.chat"].isSelected)
        app.buttons["Close navigation"].tap()
        XCTAssertTrue(menu.waitForExistence(timeout: 5))
        menu.tap()
        app.buttons["sidebar.logs"].tap()
        let bench = app.buttons.containing(NSPredicate(format: "label CONTAINS[c] %@", "Barbell Bench Press")).firstMatch
        XCTAssertTrue(bench.waitForExistence(timeout: 5))
        bench.tap()
        let history = app.staticTexts["History"]
        XCTAssertTrue(history.waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Estimated 1RM"].exists)
        let exerciseBar = app.navigationBars["Barbell Bench Press"]
        exerciseBar.buttons["Edit"].tap()
        XCTAssertTrue(exerciseBar.buttons["Done"].exists)
        exerciseBar.buttons["Done"].tap()
        app.buttons["View Progress"].tap()
        XCTAssertTrue(app.staticTexts["Estimated 1RM"].waitForExistence(timeout: 5))
        XCTAssertTrue(exerciseBar.exists)
        XCTAssertFalse(history.exists)
        XCTAssertTrue(app.buttons["3M"].isSelected)
        app.buttons["1M"].tap()
        exerciseBar.buttons["Progress"].tap()
        XCTAssertTrue(app.navigationBars["Progress"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Last 5 sessions"].exists)
        XCTAssertFalse(app.buttons["1M"].exists)
        XCTAssertTrue(bench.waitForExistence(timeout: 5))
        bench.tap()
        XCTAssertTrue(exerciseBar.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["1M"].isSelected)
        menu.tap()
        XCTAssertTrue(app.buttons["sidebar.progress"].isSelected)
        app.buttons["sidebar.logs"].tap()
        XCTAssertTrue(history.waitForExistence(timeout: 5))
        menu.tap()
        XCTAssertTrue(app.buttons["sidebar.logs"].isSelected)
        app.buttons["sidebar.settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].exists)
        menu.tap()
        app.buttons["sidebar.chat"].tap()
        XCTAssertEqual(draft.value as? String, "draft to keep")
        menu.tap()
        app.buttons["sidebar.progress"].tap()
        XCTAssertTrue(exerciseBar.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["1M"].isSelected)
        menu.tap()
        app.buttons["sidebar.logs"].tap()
        XCTAssertTrue(history.waitForExistence(timeout: 5))
        exerciseBar.buttons["Log"].tap()
        XCTAssertTrue(app.searchFields["Search exercises"].waitForExistence(timeout: 5))
        menu.tap()
        app.buttons["sidebar.chat"].tap()
        XCTAssertTrue(app.staticTexts["bp 155 5"].firstMatch.exists)
    }
}
