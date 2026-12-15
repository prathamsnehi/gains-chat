import XCTest

final class WorkoutNavigationTests: XCTestCase {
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
        XCTAssertTrue(editor.waitForNonExistence(timeout: 5))
        XCTAssertTrue(card.buttons["Undo"].wait(for: \.isHittable, toEqual: true, timeout: 5))
        card.buttons["Undo"].tap()
        XCTAssertTrue(app.staticTexts["Change undone."].firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(card.exists)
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
        XCTAssertTrue(app.staticTexts["Estimated 1RM"].waitForExistence(timeout: 5))
        let exerciseBar = app.navigationBars["Barbell Bench Press"]
        exerciseBar.buttons["Edit"].tap()
        XCTAssertTrue(exerciseBar.buttons["Done"].exists)
        exerciseBar.buttons["Done"].tap()
        menu.tap()
        XCTAssertTrue(app.buttons["sidebar.logs"].isSelected)
        app.buttons["sidebar.settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].exists)
        menu.tap()
        app.buttons["sidebar.chat"].tap()
        XCTAssertEqual(draft.value as? String, "draft to keep")
        menu.tap()
        app.buttons["sidebar.logs"].tap()
        XCTAssertTrue(app.staticTexts["Estimated 1RM"].waitForExistence(timeout: 5))
        exerciseBar.buttons["Log"].tap()
        XCTAssertTrue(app.searchFields["Search exercises"].waitForExistence(timeout: 5))
        menu.tap()
        app.buttons["sidebar.chat"].tap()
        XCTAssertTrue(app.staticTexts["bp 155 5"].firstMatch.exists)
    }
}
