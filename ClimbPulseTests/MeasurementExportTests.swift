//
//  MeasurementExportTests.swift
//  ClimbPulseTests
//

import XCTest
@testable import ClimbPulse

@MainActor
final class MeasurementExportTests: XCTestCase {
    func testOneRowPerMeasurementTheOldestFirst() {
        let activity = Activity(start: ClimbPulse.Measurement.sampleDay, duration: 75.04, height: 14.3, effort: 7, bodyMass: 70)
        let device = ClimbPulse.Measurement.sample(62).deviceModel
        let export = MeasurementExport(measurements: [
            .sample(128, .after, minute: 3, quality: .noisy, activity: activity),
            .sample(62, .before)
        ])
        XCTAssertEqual(export.csv.components(separatedBy: "\r\n"), [
            "recorded_at,label,bpm,signal_quality,duration_s,sample_rate_hz,activity_duration_s,height_climbed_m,climbing_power_w,effort_0_10,body_mass_kg,note,device",
            "2024-12-24T00:26:40Z,Before exercise,62,Good,30.0,30.0,,,,,,,\(device)",
            "2024-12-24T00:29:40Z,After exercise,128,Noisy,30.0,30.0,75.0,14.3,130.8,7,70.0,,\(device)",
            ""
        ])
    }

    func testTextThatWouldBreakTheTable() {
        func note(_ text: String) -> String {
            let csv = MeasurementExport(measurements: [.sample(62, note: text)]).csv
            let device = ClimbPulse.Measurement.sample(62).deviceModel
            return csv.components(separatedBy: "Good,30.0,30.0,,,,,,")[1].components(separatedBy: ",\(device)")[0]
        }
        XCTAssertEqual(note("Gym"), "Gym")
        XCTAssertEqual(note("Gym, 45 min"), #""Gym, 45 min""#)
        XCTAssertEqual(note(#"The "old" stairs"#), #""The ""old"" stairs""#)
        XCTAssertEqual(note("two\nlines"), "\"two\nlines\"")
        XCTAssertEqual(note("=1+1"), "'=1+1", "Not a formula")
        XCTAssertEqual(note("-5"), "-5", "A number")
    }
}
