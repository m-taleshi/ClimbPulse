//
//  AccessibilityUITests.swift
//  ClimbPulseUITests
//
//  Apple's automatic audit on the main screens: every control has a name, the right trait, and
//  enough room for a finger. Its contrast and text-size checks are left out. They report the rows
//  that lie under the translucent tab bar, so look at those things on the screen. A test of our own
//  checks that bars and buttons follow a switch to dark mode.
//

import XCTest

final class AccessibilityUITests: UITestCase {

    func testTheTabs() throws {
        launch("-ClimbPulseSampleHistory")
        expect(app.staticTexts["Your heart rate rose by 67 BPM."])
        try audit()
        for tab in ["Compare", "History", "Profile"] {
            openTab(tab)
            try audit()
        }
    }

    func testATestAndItsEstimate() throws {
        launch("-ClimbPulseSampleHistory", "-profile_birthdate", Self.birthMonth)
        openTab("Compare")
        tap(app.buttons["Yesterday"].firstMatch)
        expect(app.buttons["How is this estimated?"])
        try audit()
        app.buttons["How is this estimated?"].tap()
        expect(app.staticTexts["How Hard It Was"])
        try audit()
    }

    func testTheGuidedTest() throws {
        launch(pulse: "62,134-112", speed: 6)
        tap(app.buttons["Before & After"])
        expect(app.buttons["Measure Before"])
        try audit()
        app.buttons["Measure Before"].tap()
        expect(app.staticTexts["Hold still. The signal looks good."])
        try audit()
        tap(app.buttons["Start"])
        expect(button(beginningWith: "I’m Done"))
        try audit()
        button(beginningWith: "I’m Done").tap()
        expect(app.buttons["Finish"])
        try audit()
    }

    /// The phone can switch at sunset, while the app is open.
    func testBarsAndButtonsFollowDarkMode() {
        let appearance = XCUIDevice.shared.appearance
        addTeardownBlock { XCUIDevice.shared.appearance = appearance }
        XCUIDevice.shared.appearance = .light
        launch()
        expect(app.buttons["Before & After"])
        expectColors(isDark: false)
        XCUIDevice.shared.appearance = .dark
        expectColors(isDark: true)
        XCUIDevice.shared.appearance = .light
        expectColors(isDark: false)
    }

    /// Bars are bright in light mode and dark in dark mode. The main button is the other way round.
    private func expectColors(isDark: Bool, line: UInt = #line) {
        let areRight = NSPredicate { [self] _, _ in
            (brightness(of: app.buttons["How It Works"]) < 0.5) == isDark
                && (brightness(of: app.tabBars.firstMatch) < 0.5) == isDark
                && (brightness(of: app.buttons["Before & After"]) > 0.5) == isDark
        }
        let result = XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: areRight, object: nil)], timeout: 8)
        XCTAssertEqual(result, .completed, "Wrong colors in \(isDark ? "dark" : "light") mode", line: line)
    }

    private func audit() throws {
        try app.performAccessibilityAudit(for: [.sufficientElementDescription, .hitRegion, .trait])
    }
}
