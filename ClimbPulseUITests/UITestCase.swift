//
//  UITestCase.swift
//  ClimbPulseUITests
//
//  Simulator interface checks. They do not show that camera PPG works on a device.
//

import XCTest

/// What the UI tests share. Every launch starts with an empty store in a temporary directory.
@MainActor
class UITestCase: XCTestCase {
    let app = XCUIApplication()

    /// June 1988, as a value for `-profile_birthdate`. It counts for one launch and is not saved.
    static let birthMonth = "<real>581126400</real>"

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func launch(_ arguments: String...) {
        app.launchArguments = ["-ClimbPulseUITestIsolatedStorage"] + arguments
        app.launch()
    }

    /// Starts with a computed pulse instead of the camera.
    /// - Parameter pulse: The heart rate of each recording, as in SyntheticCamera.swift.
    func launch(pulse: String, speed: Int = 12) {
        launch("-ClimbPulseSyntheticPulse", pulse, "-ClimbPulseSyntheticSpeed", "\(speed)")
    }

    /// Makes saving fail, or work again. Simulator apps are folders next to each other, so the test
    /// can reach the temporary directory of the app.
    func setStorage(writable: Bool) throws {
        let containers = URL(fileURLWithPath: NSHomeDirectory()).deletingLastPathComponent()
        let folders = try FileManager.default.contentsOfDirectory(at: containers, includingPropertiesForKeys: nil)
            .map { $0.appendingPathComponent("tmp/ClimbPulseUITests") }
            .filter { FileManager.default.fileExists(atPath: $0.path) }
        XCTAssertFalse(folders.isEmpty, "The app has no temporary storage")
        for folder in folders {
            try FileManager.default.setAttributes([.posixPermissions: writable ? 0o755 : 0o555], ofItemAtPath: folder.path)
        }
    }

    func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: 10), "\(element) is not there", file: file, line: line)
        element.tap()
    }

    func expect(_ element: XCUIElement, _ message: String = "", file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: 10), "\(element) is not there. \(message)", file: file, line: line)
    }

    func openTab(_ name: String) {
        tap(app.tabBars.buttons[name])
    }

    /// A button whose title begins with this text.
    func button(beginningWith text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", text)).firstMatch
    }

    /// Any element with this accessibility label.
    func element(_ label: String) -> XCUIElement {
        app.descendants(matching: .any)[label].firstMatch
    }

    /// Any element whose accessibility label contains this text, such as a name with its value.
    func element(containing text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }
}
