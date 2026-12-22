//
//  RecordingLabelTests.swift
//  ClimbPulseTests
//

import XCTest
@testable import ClimbPulse

@MainActor
final class RecordingLabelTests: XCTestCase {
    func testALabelIsStoredAsPlainText() throws {
        let data = try JSONEncoder().encode([RecordingLabel.before, RecordingLabel(rawValue: "Climbing gym")])
        XCTAssertEqual(String(decoding: data, as: UTF8.self), #"["Before exercise","Climbing gym"]"#)
        XCTAssertEqual(try JSONDecoder().decode([RecordingLabel].self, from: data).first, .before)
    }

    func testTypedLabels() {
        XCTAssertNil(RecordingLabel(typed: "  \n"))
        XCTAssertEqual(RecordingLabel(typed: " Climbing gym ")?.name, "Climbing gym")
        XCTAssertEqual(RecordingLabel(typed: "recovery"), .recovery)
    }

    func testTypedLabelsInUseAreOfferedAgainNewestFirst() {
        let gym = RecordingLabel(rawValue: "Climbing gym")
        let coffee = RecordingLabel(rawValue: "After coffee")
        let measurements = [
            ClimbPulse.Measurement.sample(80, coffee), .sample(70, .resting), .sample(90, gym), .sample(85, coffee), .sample(60)
        ]
        XCTAssertEqual(RecordingLabel.available(in: measurements), RecordingLabel.standard + [coffee, gym])
    }

    func testAfterIsSuggestedWhenABeforeWaits() {
        let now = ClimbPulse.Measurement.sampleDay.addingTimeInterval(20 * 60)
        func suggestion(_ measurements: ClimbPulse.Measurement...) -> RecordingLabel? {
            .suggested(after: measurements, now: now)
        }
        XCTAssertNil(suggestion())
        XCTAssertNil(suggestion(.sample(60, .resting, minute: 15)))
        XCTAssertEqual(suggestion(.sample(60, .before, minute: 15)), .after)
        XCTAssertEqual(suggestion(.sample(65, .resting, minute: 17), .sample(60, .before, minute: 15)), .after)
        XCTAssertNil(suggestion(.sample(120, .after, minute: 17), .sample(60, .before, minute: 15)), "It has its After")
        XCTAssertNil(suggestion(.sample(60, .before, minute: -350)), "Too long ago")
    }
}
