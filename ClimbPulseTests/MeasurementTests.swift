//
//  MeasurementTests.swift
//  ClimbPulseTests
//

import XCTest
@testable import ClimbPulse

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

    func testSignalQualityRawValues() {
        XCTAssertEqual(SignalQuality.good.rawValue, "Good")
        XCTAssertEqual(SignalQuality.noisy.rawValue, "Noisy")
    }

    func testPPGSampleRetainsTimestampAndValue() {
        let sample = PPGSample(timestamp: 1.25, value: 140)
        XCTAssertEqual(sample.timestamp, 1.25, accuracy: 0.0001)
        XCTAssertEqual(sample.value, 140, accuracy: 0.0001)

        let data = try? JSONEncoder().encode(sample)
        let decoded = data.flatMap { try? JSONDecoder().decode(PPGSample.self, from: $0) }
        XCTAssertEqual(decoded?.id, sample.id)
        XCTAssertEqual(decoded?.timestamp ?? -1, 1.25, accuracy: 0.0001)
        XCTAssertEqual(decoded?.value ?? -1, 140, accuracy: 0.0001)
    }
}
