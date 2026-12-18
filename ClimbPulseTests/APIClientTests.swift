//
//  APIClientTests.swift
//  ClimbPulseTests
//
//  Checks request construction only. These tests do not call the stub upload,
//  because that path sleeps and reports success without contacting a server.
//

import XCTest
@testable import ClimbPulse

@MainActor
final class APIClientTests: XCTestCase {
    func testUploadRequestTargetsThePlaceholderAndEncodesTheMeasurement() throws {
        let measurement = ClimbPulse.Measurement(
            userId: "api-test",
            timestamp: Date(timeIntervalSince1970: 1_735_100_000),
            duration: 30,
            sampleRate: 30,
            bpm: 64,
            quality: .good,
            ppgData: [0.4, 0.6]
        )

        let request = try APIClient.shared.makeUploadRequest(for: measurement)

        XCTAssertEqual(request.url?.absoluteString, "https://api.climbpulse.example.com/v1/measurements")
        XCTAssertEqual(request.url?.host, "api.climbpulse.example.com")
        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "application/json")

        let body = try XCTUnwrap(request.httpBody)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(ClimbPulse.Measurement.self, from: body)
        XCTAssertEqual(decoded.id, measurement.id)
        XCTAssertEqual(decoded.bpm, 64)
        XCTAssertEqual(decoded.ppgData, [0.4, 0.6])
    }

    func testPlaceholderHostIsNotALocalOrAppleEndpoint() throws {
        let measurement = ClimbPulse.Measurement(
            userId: "api-test",
            duration: 30,
            sampleRate: 30,
            bpm: 64,
            quality: .noisy,
            ppgData: []
        )
        let host = try XCTUnwrap(APIClient.shared.makeUploadRequest(for: measurement).url?.host)
        XCTAssertFalse(host.contains("localhost"))
        XCTAssertFalse(host.contains("apple.com"))
        XCTAssertTrue(host.hasSuffix("example.com"))
    }
}
