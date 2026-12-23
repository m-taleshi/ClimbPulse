//
//  ActivityTestUITests.swift
//  ClimbPulseUITests
//
//  The guided test, with a computed pulse: Before, an activity, and After.
//

import XCTest

final class ActivityTestUITests: UITestCase {

    func testAWholeTest() {
        launch(pulse: "62,134-112")
        measureBefore()
        tap(app.buttons["Start"])
        tap(button(beginningWith: "I’m Done"))

        expect(app.staticTexts["Before and After are saved"])
        XCTAssertTrue(element("Before, 62 beats per minute. After, 121 beats per minute").exists)
        rateTheEffort()
        scrollTheEffortBehindTheTitle()
        app.buttons["Finish"].tap()

        expect(app.staticTexts["Your heart rate rose by 59 BPM."])
        openTab("Compare")
        expect(app.staticTexts["Your test"], "The only test is open at once")
        expect(element(containing: "+59 BPM"))
        expect(element(containing: "9 of 10"), "The effort was saved")
    }

    func testCancellingGoesOneStepBackAndTheTestCanGoOn() {
        launch(pulse: "62,134-112", speed: 6)
        tap(app.buttons["Before & After"])
        tap(app.buttons["Measure Before"])
        tap(app.buttons["Cancel"])
        expect(app.buttons["Measure Before"])
        app.buttons["Close"].tap()

        measureBefore()
        tap(app.buttons["Start"])
        tap(app.buttons["Stop the Clock"])
        expect(app.buttons["Start"], "The Before is kept")
        app.buttons["Close"].tap()

        tap(app.buttons["Continue Test"])
        expect(app.staticTexts["Before is saved"])
        XCTAssertEqual(element("Heart rate").value as? String, "121 beats per minute", "The second recording")
    }

    func testTheBeforeStaysWhenMeasuringItAgainIsCancelled() {
        launch(pulse: "62,134-112", speed: 6)
        measureBefore()
        tap(app.buttons["Measure Before Again"])
        tap(app.buttons["Cancel"])
        expect(app.staticTexts["Before is saved"])
        app.buttons["Close"].tap()
        openTab("History")
        expect(element(containing: "Before exercise"))
    }

    /// A full phone, for example. The page must not say that the test is saved, and nothing is lost.
    func testATestThatCannotBeSavedAtFirst() throws {
        launch(pulse: "62,134-112")
        measureBefore()
        try setStorage(writable: false)
        addTeardownBlock { @MainActor in try? self.setStorage(writable: true) }
        tap(app.buttons["Start"])
        tap(button(beginningWith: "I’m Done"))
        tap(app.alerts["Could Not Save"].buttons["Try Again"])
        tap(app.alerts["Could Not Save"].buttons["Continue Without Saving"])
        expect(app.staticTexts["This test is not saved yet"])

        app.buttons["Finish"].tap()
        expect(app.alerts["Could Not Save"], "It tries again before it closes")
        try setStorage(writable: true)
        app.alerts["Could Not Save"].buttons["Try Again"].tap()
        expect(app.staticTexts["Your heart rate rose by 59 BPM."])
    }

    /// Two single measurements belong together by their labels, with the time between them.
    func testSeparateMeasurementsBecomeATest() {
        launch(pulse: "62,134-112")
        tap(app.buttons["Measure Once"])
        tap(app.buttons["Before exercise"])
        tap(app.buttons["Save as Before exercise"])
        tap(app.buttons["Measure Once"])
        expect(app.buttons["Save as After exercise"], "The label is suggested")
        expect(element(containing: "59 BPM more than your Before of 62 BPM"))
        app.buttons["Save as After exercise"].tap()
        expect(app.staticTexts["Your heart rate rose by 59 BPM."])
    }

    private func measureBefore() {
        tap(app.buttons["Before & After"])
        tap(app.buttons["Measure Before"])
        expect(app.staticTexts["Before is saved"])
    }

    /// Dark steps behind the bar must not change the color of its title.
    private func scrollTheEffortBehindTheTitle() {
        let title = app.navigationBars.staticTexts["Your Test"]
        XCTAssertGreaterThan(contrast(of: title), 0.5)
        element("Effort").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(
            forDuration: 0.05, thenDragTo: title.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)),
            withVelocity: .slow, thenHoldForDuration: 0.5
        )
        XCTAssertTrue(element("Effort").frame.intersects(title.frame), "The steps are not behind the title")
        XCTAssertGreaterThan(contrast(of: title), 0.5, "The title cannot be read")
        XCTAssertEqual(element("Effort").value as? String, "9 of 10, very hard")
    }

    /// Scrolling over the steps must not rate. A tap and a slide do.
    private func rateTheEffort() {
        let effort = element("Effort")
        app.swipeUp(velocity: .slow)
        XCTAssertEqual(effort.value as? String, "Not rated")
        let hard = effort.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.3))
        hard.tap()
        XCTAssertEqual(effort.value as? String, "6 of 10, hard")
        hard.press(forDuration: 0.05, thenDragTo: effort.coordinate(withNormalizedOffset: CGVector(dx: 0.86, dy: 0.35)))
        XCTAssertEqual(effort.value as? String, "9 of 10, very hard")
    }
}
