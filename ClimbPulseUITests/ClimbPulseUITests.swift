//
//  ClimbPulseUITests.swift
//  ClimbPulseUITests
//
//  Simulator interface checks. They do not show that camera PPG works on a device.
//

import XCTest

final class ClimbPulseUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testLaunchShowsRecordScreen() {
        let app = launch()
        XCTAssertTrue(app.staticTexts["ClimbPulse"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["Heart Rate Monitor"].exists)
        XCTAssertTrue(app.buttons["Start Measurement"].exists)
        XCTAssertTrue(app.staticTexts["Hold still for 30 seconds"].exists)
    }

    func testTabsShowEmptyHistoryAndProfile() {
        let app = launch()

        app.tabBars.buttons["History"].tap()
        XCTAssertTrue(app.staticTexts["No Measurements Yet"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Your heart rate measurements will appear here"].exists)

        app.tabBars.buttons["Profile"].tap()
        XCTAssertTrue(app.staticTexts["Basic Info"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Legal gender"].exists)

        app.tabBars.buttons["Record"].tap()
        XCTAssertTrue(app.buttons["Start Measurement"].waitForExistence(timeout: 5))
    }

    func testDarkAppearanceStillShowsTheRecordScreen() {
        let app = launch(extraArguments: ["-AppleInterfaceStyle", "Dark"])
        XCTAssertTrue(app.staticTexts["ClimbPulse"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["Start Measurement"].exists)
    }

    func testWithoutCameraAccessStartExplainsWhatToDo() {
        let app = launch()
        app.buttons["Start Measurement"].tap()
        answerCameraPrompt("Don’t Allow")

        XCTAssertTrue(app.staticTexts["Camera Access Is Off"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Open Settings"].exists)
        app.buttons["Close"].tap()
        XCTAssertTrue(app.buttons["Start Measurement"].waitForExistence(timeout: 5))
    }

    /// The simulator has no camera.
    func testWithoutACameraStartSaysSo() {
        let app = launch()
        app.buttons["Start Measurement"].tap()
        answerCameraPrompt("Allow")

        XCTAssertTrue(app.staticTexts["No Camera Found"].waitForExistence(timeout: 5))
        app.buttons["Close"].tap()
        XCTAssertTrue(app.buttons["Start Measurement"].waitForExistence(timeout: 5))
    }

    func testResultScreenShowsTheMeasurementAndASaveButton() {
        let app = launchWithResult()
        XCTAssertTrue(app.staticTexts["72"].exists)
        XCTAssertTrue(app.staticTexts["Signal Quality: Good"].exists)
        XCTAssertTrue(app.staticTexts["PPG Recording"].exists)
        XCTAssertTrue(app.buttons["Save Result"].isHittable, "Save must be visible without scrolling")
        XCTAssertFalse(app.buttons["Done"].exists)
    }

    func testSaveResultSavesAndReturnsToTheRecordScreen() {
        let app = launchWithResult()
        app.buttons["Save Result"].tap()

        XCTAssertTrue(app.staticTexts["Last Measurement"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Measurement Complete"].exists)
        app.tabBars.buttons["History"].tap()
        XCTAssertTrue(app.staticTexts["72"].waitForExistence(timeout: 5))
    }

    func testClearAllAsksFirst() {
        let app = launchWithResult()
        app.buttons["Save Result"].tap()
        app.tabBars.buttons["History"].tap()

        app.buttons["More"].tap()
        app.buttons["Clear All"].tap()
        let confirm = app.buttons["Delete All"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["72"].exists)
        confirm.tap()
        XCTAssertTrue(app.staticTexts["No Measurements Yet"].waitForExistence(timeout: 5))
    }

    func testDiscardAsksFirstAndSavesNothing() {
        let app = launchWithResult()
        app.buttons["Discard"].tap()
        let confirm = app.buttons["Discard Measurement"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()

        XCTAssertTrue(app.buttons["Start Measurement"].waitForExistence(timeout: 5))
        app.tabBars.buttons["History"].tap()
        XCTAssertTrue(app.staticTexts["No Measurements Yet"].waitForExistence(timeout: 5))
    }

    /// Opens the app on the result of a synthetic 72 BPM measurement.
    private func launchWithResult() -> XCUIApplication {
        let app = launch(extraArguments: ["-ClimbPulseShowFixtureResults"])
        XCTAssertTrue(app.staticTexts["Measurement Complete"].waitForExistence(timeout: 8))
        return app
    }

    private func launch(extraArguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.resetAuthorizationStatus(for: .camera)
        app.launchArguments = ["-ClimbPulseUITestIsolatedStorage"] + extraArguments
        app.launch()
        return app
    }

    private func answerCameraPrompt(_ answer: String) {
        let button = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons[answer]
        XCTAssertTrue(button.waitForExistence(timeout: 8), "The camera is asked for at the first recording")
        button.tap()
    }
}
