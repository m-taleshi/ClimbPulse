//
//  HistoryUITests.swift
//  ClimbPulseUITests
//
//  Saved measurements: filter, change, and delete them. Uses synthetic sample data.
//

import XCTest

final class HistoryUITests: UITestCase {

    func testFilterAndChangeAMeasurement() {
        launch("-ClimbPulseSampleHistory")
        openTab("History")
        tap(app.buttons["Resting"])
        expect(element(containing: "in 2 measurements"))

        app.cells.containing(NSPredicate(format: "label CONTAINS 'After waking up'")).firstMatch.tap()
        tap(app.buttons["Own Label"])
        let name = app.textFields.firstMatch
        expect(name)
        name.typeText("Morning")
        app.buttons["Add"].tap()
        expect(app.buttons["Morning"])

        app.navigationBars.buttons.firstMatch.tap()
        tap(app.buttons["Morning"])
        expect(button(beginningWith: "Morning, "), "The new label is a filter, and in the list")
    }

    func testDeleteOneMeasurement() {
        launch("-ClimbPulseSampleHistory")
        openTab("History")
        let newest = app.cells.containing(NSPredicate(format: "label CONTAINS 'After waking up'")).firstMatch
        expect(newest)
        newest.swipeLeft()
        tap(app.buttons["Delete"])
        XCTAssertTrue(newest.waitForNonExistence(timeout: 5))
    }

    func testClearAllAsksFirst() {
        launch("-ClimbPulseSampleHistory")
        openTab("History")
        tap(app.buttons["More"])
        tap(app.buttons["Clear All"])
        expect(app.buttons["Delete All"])
        XCTAssertFalse(app.staticTexts["No Measurements Yet"].exists)
        app.buttons["Delete All"].tap()
        expect(app.staticTexts["No Measurements Yet"])
    }

    func testAFilterDoesNotHideWhatComesAfterClearAll() {
        app.launchArguments = [
            "-ClimbPulseSampleHistory", "-ClimbPulseSyntheticPulse", "62", "-ClimbPulseSyntheticSpeed", "12"
        ]
        app.launch()
        openTab("History")
        tap(app.buttons["After exercise"])
        tap(app.buttons["More"])
        tap(app.buttons["Clear All"])
        tap(app.buttons["Delete All"])
        expect(app.staticTexts["No Measurements Yet"])

        openTab("Measure")
        tap(app.buttons["Measure Once"])
        tap(app.buttons["Save Result"])
        openTab("History")
        expect(element(containing: "No label"))
    }
}
