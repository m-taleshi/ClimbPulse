//
//  CompareUITests.swift
//  ClimbPulseUITests
//
//  How hard an activity was, and any two measurements side by side. Uses synthetic sample data.
//

import XCTest

final class CompareUITests: UITestCase {

    func testHowHardATestWas() {
        launch("-ClimbPulseSampleHistory", "-profile_birthdate", Self.birthMonth)
        openTheNewestTest()
        expect(element(containing: "Moderate to vigorous"))
        XCTAssertTrue(element("Heart rate from beat to beat").exists)
        XCTAssertTrue(app.buttons["Share Report"].exists)

        tap(app.buttons["How is this estimated?"])
        expect(app.staticTexts["How Hard It Was"])
        XCTAssertTrue(element(containing: "Moderate, 40").isSelected)
        XCTAssertTrue(element(containing: "Vigorous, 60").isSelected)
        XCTAssertFalse(element(containing: "Very light, Under 30").isSelected)
        app.buttons["Close"].tap()
        expect(app.buttons["How is this estimated?"])
    }

    func testWithoutABirthMonthItShowsTheChangeAndAsks() {
        launch("-ClimbPulseSampleHistory")
        openTheNewestTest()
        expect(element(containing: "+67 BPM"))
        XCTAssertFalse(app.buttons["How is this estimated?"].exists)
        tap(button(beginningWith: "Add your birth month"))
        expect(app.staticTexts["Birth Month & Year"])
        app.buttons["Cancel"].tap()
        expect(button(beginningWith: "Add your birth month"))
    }

    func testCompareAnyTwoMeasurements() {
        launch("-ClimbPulseSampleHistory")
        openTab("Compare")
        expect(app.staticTexts["Your 6 tests"])
        let choose = app.buttons["Compare Any Two"]
        while !choose.isHittable { app.swipeUp() }
        choose.tap()
        XCTAssertFalse(app.buttons["Choose Two"].isEnabled)
        app.cells.element(boundBy: 0).tap()
        app.cells.element(boundBy: 2).tap()
        // The tab behind the sheet has the same name.
        app.buttons.matching(identifier: "Compare").allElementsBoundByIndex.last?.tap()
        expect(element(containing: "From Before to Resting"))
        expect(element(containing: "from the end of the first recording to the start of the second"))
    }

    private func openTheNewestTest() {
        openTab("Compare")
        tap(app.buttons["Yesterday"].firstMatch)
    }
}
