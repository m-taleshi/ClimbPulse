//
//  AccessibilityUITests.swift
//  ClimbPulseUITests
//
//  Apple's automatic audit on the main screens: every control has a name, the right trait, and
//  enough room for a finger. Its contrast and text-size checks are left out. They report the rows
//  that lie under the translucent tab bar, so look at those things on the screen.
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

    private func audit() throws {
        try app.performAccessibilityAudit(for: [.sufficientElementDescription, .hitRegion, .trait])
    }
}
