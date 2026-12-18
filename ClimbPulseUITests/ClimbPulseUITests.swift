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
        dismissSystemCameraPromptIfNeeded(allow: true)
        XCTAssertTrue(app.staticTexts["ClimbPulse"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["Heart Rate Monitor"].exists)
        XCTAssertTrue(app.buttons["Start Measurement"].exists)
        XCTAssertTrue(app.staticTexts["Hold still for 30 seconds"].exists)
    }

    func testTabsShowEmptyHistoryAndProfile() {
        let app = launch()
        dismissSystemCameraPromptIfNeeded(allow: true)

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
        dismissSystemCameraPromptIfNeeded(allow: true)
        XCTAssertTrue(app.staticTexts["ClimbPulse"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["Start Measurement"].exists)
    }

    func testDeniedCameraShowsTheInAppAlert() {
        let app = XCUIApplication()
        app.resetAuthorizationStatus(for: .camera)
        app.launchArguments = ["-ClimbPulseUITestIsolatedStorage"]
        app.launch()

        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let dontAllow = springboard.buttons["Don’t Allow"]
        let dontAllowPlain = springboard.buttons["Don't Allow"]
        if dontAllow.waitForExistence(timeout: 6) {
            dontAllow.tap()
        } else if dontAllowPlain.waitForExistence(timeout: 2) {
            dontAllowPlain.tap()
        }

        // The in-app alert is shown on the next launch, when the status is already denied.
        app.terminate()
        app.launch()

        let alert = app.alerts["Camera Access Required"]
        XCTAssertTrue(alert.waitForExistence(timeout: 8))
        alert.buttons["OK"].tap()
    }

    func testFixtureResultsScreenShowsTheSyntheticMeasurement() {
        let app = XCUIApplication()
        app.launchArguments = ["-ClimbPulseShowFixtureResults", "-ClimbPulseUITestIsolatedStorage"]
        app.launch()

        XCTAssertTrue(app.staticTexts["Measurement Complete"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["72"].exists)
        XCTAssertTrue(app.staticTexts["Signal Quality: Good"].exists)
        XCTAssertTrue(app.staticTexts["PPG Recording"].exists)
        XCTAssertTrue(app.buttons["Done"].exists)
    }

    private func launch(extraArguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.resetAuthorizationStatus(for: .camera)
        app.launchArguments = ["-ClimbPulseUITestIsolatedStorage"] + extraArguments
        app.launch()
        return app
    }

    private func dismissSystemCameraPromptIfNeeded(allow: Bool) {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let title = allow ? "Allow" : "Don’t Allow"
        let button = springboard.buttons[title]
        if button.waitForExistence(timeout: 4) {
            button.tap()
        }
    }
}
