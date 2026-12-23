//
//  MeasurementTests.swift
//  ClimbPulseTests
//

import XCTest
@testable import ClimbPulse

@MainActor
final class MeasurementTests: XCTestCase {
    func testMeasurementRoundTripsThroughJSON() throws {
        let timestamp = Date(timeIntervalSince1970: 1_735_000_000)
        let measurement = ClimbPulse.Measurement(
            userId: "device-user",
            timestamp: timestamp,
            duration: 30,
            sampleRate: 30,
            bpm: 72,
            quality: .good,
            ppgData: [0.2, 0.8, 0.3]
        )

        let data = try XCTUnwrap(measurement.toJSON())
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(ClimbPulse.Measurement.self, from: data)

        XCTAssertEqual(decoded.id, measurement.id)
        XCTAssertEqual(decoded.userId, "device-user")
        XCTAssertEqual(decoded.duration, 30, accuracy: 0.001)
        XCTAssertEqual(decoded.sampleRate, 30, accuracy: 0.001)
        XCTAssertEqual(decoded.bpm, 72)
        XCTAssertEqual(decoded.quality, .good)
        XCTAssertEqual(decoded.ppgData, [0.2, 0.8, 0.3])
        XCTAssertEqual(decoded.timestamp.timeIntervalSince1970, timestamp.timeIntervalSince1970, accuracy: 1)
        XCTAssertFalse(decoded.deviceModel.isEmpty)
        XCTAssertFalse(decoded.formattedDate.isEmpty)
    }

    /// The file of version 1.0 knows no label, note, activity, or heart rate curve.
    func testAMeasurementFromVersionOneStillLoads() throws {
        let json = """
        {"id":"0B4F2E0C-5C0E-4C57-9D7B-0B7B1F6C1A11","userId":"u","deviceModel":"iPhone 14 Pro",\
        "timestamp":"2026-11-30T17:05:12Z","duration":30,"sampleRate":29.9,"bpm":57,"quality":"Good","ppgData":[0.1,0.2]}
        """
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let measurement = try decoder.decode(ClimbPulse.Measurement.self, from: Data(json.utf8))
        XCTAssertEqual(measurement.bpm, 57)
        XCTAssertNil(measurement.label)
        XCTAssertNil(measurement.note)
        XCTAssertNil(measurement.activity)
        XCTAssertNil(measurement.heartRates)
    }

    func testLabelNoteActivityAndCurveRoundTrip() throws {
        let activity = Activity(start: Date(timeIntervalSince1970: 1_735_000_000), duration: 72.5, height: 14.3, effort: 6, bodyMass: 70)
        let measurement = ClimbPulse.Measurement(
            userId: "u", timestamp: Date(timeIntervalSince1970: 1_735_000_100), duration: 30, sampleRate: 30,
            bpm: 128, quality: .good, ppgData: [], heartRates: [131.2, nil, 126.4],
            label: .after, note: "Windy", activity: activity
        )
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(ClimbPulse.Measurement.self, from: XCTUnwrap(measurement.toJSON()))
        XCTAssertEqual(decoded.heartRates, [131.2, nil, 126.4])
        XCTAssertEqual(decoded.label, .after)
        XCTAssertEqual(decoded.note, "Windy")
        XCTAssertEqual(decoded.activity, activity)
        XCTAssertEqual(decoded.start.timeIntervalSince1970, 1_735_000_070, accuracy: 0.001)
    }

    func testSignalQualityRawValues() {
        XCTAssertEqual(SignalQuality.good.rawValue, "Good")
        XCTAssertEqual(SignalQuality.noisy.rawValue, "Noisy")
    }
    
    /// A day less 10 seconds is not "24 hr, 0 min".
    func testTimesInWordsAreRoundedDown() {
        XCTAssertEqual((86_390.0).inWords, (86_340.0).inWords)
        XCTAssertEqual((71.6).inWords, (72.0).inWords, "Only parts of a second are rounded up")
    }
}
