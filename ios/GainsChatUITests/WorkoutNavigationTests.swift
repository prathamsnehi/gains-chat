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
    func testNextSetLogsWithoutLeavingTheSurface() {
        let app = XCUIApplication()
        app.launchArguments = ["--workout-ui-test"]
        app.launch()

        let lastSet = app.descendants(matching: .any)["lastSetLine"]
        let mark = app.descendants(matching: .any)["progressMark"]
        let trend = app.descendants(matching: .any)["sessionTrend"]
        XCTAssertTrue(lastSet.waitForExistence(timeout: 10))
        XCTAssertTrue(mark.exists)
        XCTAssertTrue(trend.exists)

        let before = lastSet.label
        app.buttons["Increase weight"].tap()
        app.descendants(matching: .any)["logNextSet"].tap()
        XCTAssertNotEqual(lastSet.label, before)
        XCTAssertTrue(mark.exists)
        XCTAssertTrue(trend.exists)
        XCTAssertTrue(app.descendants(matching: .any)["logNextSet"].exists)
        XCTAssertTrue(app.staticTexts["Sample session"].exists)
    }

    @MainActor
    func testAskStaysOnTheSurfaceAndDraftSurvivesTheSidebar() {
        let app = XCUIApplication()
        app.launchArguments = ["--workout-ui-test"]
        app.launch()
        let draft = app.descendants(matching: .any)["surfaceAsk"]
        XCTAssertTrue(draft.waitForExistence(timeout: 10))
        draft.tap()
        draft.typeText("draft to keep")
        let menu = app.buttons["Open navigation"]
        menu.tap()
        XCTAssertTrue(app.buttons["sidebar.chat"].isSelected)
        app.buttons["Close navigation"].tap()
        XCTAssertTrue(menu.waitForExistence(timeout: 5))
        menu.tap()
        app.buttons["sidebar.logs"].tap()
        XCTAssertTrue(app.searchFields["Search exercises"].waitForExistence(timeout: 5))
        menu.tap()
        XCTAssertTrue(app.buttons["sidebar.logs"].isSelected)
        app.buttons["sidebar.settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].exists)
        menu.tap()
        app.buttons["sidebar.chat"].tap()
        XCTAssertEqual(draft.value as? String, "draft to keep")
        app.descendants(matching: .any)["surfaceSend"].tap()
        XCTAssertTrue(app.staticTexts["draft to keep"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["logNextSet"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["progressMark"].exists)
    }
}
