//
//  ReportTests.swift
//  ClimbPulseTests
//
//  The PDF behind the share button. Drawing it needs UIKit, so these run in the simulator only.
//

#if os(iOS)
import PDFKit
import XCTest
@testable import ClimbPulse

@MainActor
final class ReportTests: XCTestCase {
    private typealias Sample = ClimbPulse.Measurement
    
    func testAMeasurementIsOnePageWithItsHeartRateAndWholePulse() throws {
        let text = try textOfTheOnlyPage(Report(measurement(bpm: 64, label: .resting, seconds: 30)))
        for part in ["ClimbPulse", "Resting", "64", "20 s", "not a medical device"] {
            XCTAssertTrue(text.contains(part), "\(part) is missing in: \(text)")
        }
    }
    
    /// Five minutes are 30 rows of pulse. A page cannot scroll, so they have to fit.
    func testALongMeasurementIsStillOnePage() throws {
        let text = try textOfTheOnlyPage(Report(measurement(bpm: 61, label: .before, seconds: 300)))
        for part in ["290 s", "not a medical device"] {
            XCTAssertTrue(text.contains(part), "\(part) is missing in: \(text)")
        }
    }
    
    func testATestIsOnePageWithBothMeasurementsAndHowHardItWas() throws {
        let test = Comparison(
            measurement(bpm: 61, label: .before, seconds: 30), measurement(bpm: 128, label: .after, seconds: 30, minutesLater: 4)
        )
        var report = Report(test)
        report.intensity = "Moderate to vigorous"
        let text = try textOfTheOnlyPage(report)
        for part in ["Before", "After", "61", "128", "Moderate to vigorous", "From beat to beat", "not a medical device"] {
            XCTAssertTrue(text.contains(part), "\(part) is missing in: \(text)")
        }
        XCTAssertFalse(text.contains("at your age"), "The limits in the plot would tell the age")
    }
    
    /// A measurement from version 1.0 has neither a curve nor much of a pulse.
    func testAnOldMeasurementHasAReportToo() throws {
        let old = Sample(userId: "test", duration: 31, sampleRate: 30, bpm: 70, quality: .good, ppgData: [])
        XCTAssertTrue(try textOfTheOnlyPage(Report(old)).contains("70"))
    }
    
    func testTheFileIsNamedByTheLocalTime() throws {
        let parts = DateComponents(year: 2026, month: 3, day: 5, hour: 0, minute: 7)
        let end = try XCTUnwrap(Calendar(identifier: .gregorian).date(from: parts))
        let night = Sample(userId: "test", timestamp: end, duration: 30, sampleRate: 30, bpm: 70, quality: .good, ppgData: [])
        XCTAssertEqual(Report(night).name, "ClimbPulse 2026-03-05 00.07")
    }
    
    // MARK: - Helpers
    
    private func textOfTheOnlyPage(_ report: Report) throws -> String {
        let document = try XCTUnwrap(PDFDocument(data: report.pdf()))
        XCTAssertEqual(document.pageCount, 1)
        return try XCTUnwrap(document.page(at: 0)?.string)
    }
    
    private func measurement(bpm: Int, label: RecordingLabel, seconds: Int, minutesLater: Double = 0) -> Sample {
        let beats = (0..<seconds * 15).map { sin(Double($0) / 15 * Double(bpm) / 60 * 2 * .pi) }
        return Sample(
            userId: "test", timestamp: Date(timeIntervalSince1970: 1_700_000_000 + minutesLater * 60),
            duration: Double(seconds), sampleRate: 30, bpm: bpm, quality: .good, ppgData: beats,
            heartRates: Array(repeating: Double(bpm), count: seconds), label: label
        )
    }
}
#endif
