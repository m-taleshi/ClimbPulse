//
//  MeasurementUITests.swift
//  ClimbPulseUITests
//
//  A single measurement: recording, result, saving, and what happens without a camera.
//

import XCTest

final class MeasurementUITests: UITestCase {

    func testTheFirstLaunchExplainsTheApp() {
        launch()
        expect(app.buttons["Before & After"])
        XCTAssertTrue(app.buttons["Measure Once"].isHittable)
        XCTAssertTrue(app.staticTexts["Take your pulse.\nGet moving.\nTake it again."].exists)
        tap(app.buttons["How It Works"])
        expect(app.staticTexts["What it cannot do"])
        XCTAssertTrue(app.staticTexts["The original app"].exists)
        tap(app.buttons["Close"])

        openTab("Compare")
        expect(app.staticTexts["No Tests Yet"])
        openTab("History")
        expect(app.staticTexts["No Measurements Yet"])
        openTab("Profile")
        expect(app.staticTexts["Legal gender"])
    }

    func testTheResultIsSavedInOneTap() {
        launch("-ClimbPulseShowFixtureResults")
        expect(element("Heart rate"))
        XCTAssertEqual(element("Heart rate").value as? String, "72 beats per minute")
        XCTAssertTrue(app.buttons["Save Result"].isHittable, "Save must be visible without scrolling")
        XCTAssertFalse(app.buttons["Done"].exists)

        app.buttons["Resting"].tap()
        tap(app.buttons["Save as Resting"])
        expect(app.staticTexts["Last Measurement"], "Saving also closes the result")
        openTab("History")
        expect(button(beginningWith: "Resting"))
    }

    func testDiscardAsksFirstAndSavesNothing() {
        launch("-ClimbPulseShowFixtureResults")
        tap(app.buttons["Discard"])
        tap(app.buttons["Discard Measurement"])
        expect(app.buttons["Measure Once"])
        openTab("History")
        expect(app.staticTexts["No Measurements Yet"])
    }

    func testARecordingCanBeCancelledOrFinishedEarly() {
        launch(pulse: "75", speed: 5)
        tap(app.buttons["Measure Once"])
        expect(app.staticTexts["Hold still. The signal looks good."])
        app.buttons["Cancel"].tap()
        expect(app.buttons["Measure Once"])
        XCTAssertFalse(app.staticTexts["Last Measurement"].exists, "A cancelled recording is not saved")

        app.buttons["Measure Once"].tap()
        let finish = app.buttons["Finish Now"]
        expect(finish, "Ten seconds are enough")
        XCTAssertTrue(finish.wait(for: \.isEnabled, toEqual: true, timeout: 10))
        finish.tap()
        expect(app.buttons["Save Result"])
        XCTAssertEqual(element("Heart rate").value as? String, "75 beats per minute")
    }

    func testARecordingCanTakeLonger() {
        launch(pulse: "95-150", speed: 20)
        let length = app.buttons["Recording length"]
        expect(length)
        XCTAssertEqual(length.value as? String, "30 seconds")
        length.tap()
        tap(app.buttons["Record 3 minutes"])
        expect(app.buttons.matching(NSPredicate(format: "label == 'Recording length' AND value == '3 minutes'")).firstMatch)

        tap(app.buttons["Measure Once"])
        expect(element(containing: "2 minutes"), "The countdown begins at three minutes")
        XCTAssertTrue(app.buttons["Save Result"].waitForExistence(timeout: 30))
        let pulse = element("Recorded pulse, 180 seconds")
        for _ in 0..<8 where !pulse.exists { app.swipeUp() }
        XCTAssertTrue(pulse.exists, "The result shows all three minutes")
    }

    func testWithoutCameraAccessItExplainsWhatToDo() {
        launchAndAnswerCameraPrompt("Don’t Allow")
        expect(app.staticTexts["Camera Access Is Off"])
        XCTAssertTrue(app.buttons["Open Settings"].exists)
        app.buttons["Close"].tap()
        expect(app.buttons["Measure Once"])
    }

    /// The simulator has no camera.
    func testWithoutACameraItSaysSo() {
        launchAndAnswerCameraPrompt("Allow")
        expect(app.staticTexts["No Camera Found"])
        app.buttons["Close"].tap()
        expect(app.buttons["Measure Once"])
    }

    private func launchAndAnswerCameraPrompt(_ answer: String) {
        app.resetAuthorizationStatus(for: .camera)
        launch()
        tap(app.buttons["Measure Once"])
        let button = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons[answer]
        expect(button, "The camera is asked for at the first recording")
        button.tap()
    }
}
