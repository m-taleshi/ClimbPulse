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
        let text = try textOfTheOnlyPage(Report(measurement(bpm: 64, label: .resting, seconds: 30, note: "After waking up")))
        for part in ["ClimbPulse", "Resting", "64", "After waking up", "20 s", "not a medical device"] {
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
        for part in ["Expected max", "Light", "Vigorous from", "your age"] {
            XCTAssertFalse(text.contains(part), "\(part) would tell the age")
        }
    }
    
    func testTwoMeasurementsWithTheSameLabelHaveTheirLabelAndDay() throws {
        let days = 3 * 24 * 60.0
        let text = try textOfTheOnlyPage(Report(Comparison(
            measurement(bpm: 61, label: .resting, seconds: 30), measurement(bpm: 58, label: .resting, seconds: 30, minutesLater: days)
        )))
        for part in ["First, Resting", "Second, Resting"] {
            XCTAssertTrue(text.contains(part), "\(part) is missing in: \(text)")
        }
        let firstDay = Date(timeIntervalSince1970: 1_700_000_000).formatted(date: .abbreviated, time: .omitted)
        XCTAssertTrue(text.contains(firstDay), "\(firstDay) is missing in: \(text)")
    }
    
    /// The plots get lower on a short paper and with long notes. Nothing is cut off or runs over the margin.
    func testALongNoteFitsOnBothPapers() throws {
        let note = "Stairs at the library with a heavy backpack, four floors up and down again. " +
            "Warm day, two cups of coffee before, slept badly, and the last floor was much harder than the first one."
        let test = Comparison(
            measurement(bpm: 61, label: .before, seconds: 30, note: note),
            measurement(bpm: 128, label: .after, seconds: 30, minutesLater: 4, note: note)
        )
        var testReport = Report(test)
        testReport.intensity = "Moderate to vigorous"
        let single = Report(measurement(bpm: 61, label: .resting, seconds: 180, note: note))
        let endlessNote = String(repeating: note + " ", count: 9)
        let endless = Report(measurement(bpm: 61, label: .resting, seconds: 300, note: endlessNote))
        var after = measurement(bpm: 128, label: .after, seconds: 180, minutesLater: 6, note: endlessNote)
        after.activity = Activity(start: after.start.addingTimeInterval(-120), duration: 72, height: 14.3, effort: 5, bodyMass: 70)
        var fullest = Report(Comparison(measurement(bpm: 61, label: .before, seconds: 180, note: endlessNote), after))
        fullest.intensity = "At least moderate"
        for report in [testReport, single, endless, fullest] {
            for paper in [Report.a4, Report.usLetter] {
                let document = try XCTUnwrap(PDFDocument(data: report.pdf(on: paper)))
                XCTAssertEqual(document.pageCount, 1)
                let page = try XCTUnwrap(document.page(at: 0))
                XCTAssertEqual(page.bounds(for: .mediaBox).size, paper)
                XCTAssertTrue(try XCTUnwrap(page.string).words.contains("harder than the first one."), "The note is cut off")
                let title = try XCTUnwrap(document.findString("ClimbPulse", withOptions: .literal).first).bounds(for: page)
                let lastLine = try XCTUnwrap(document.findString("medical device", withOptions: .literal).last).bounds(for: page)
                XCTAssertLessThan(title.maxY, paper.height - 40)
                XCTAssertGreaterThan(lastLine.minY, 40)
            }
        }
    }
    
    /// A measurement from an early version of the app has neither a curve nor much of a pulse.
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
        return try XCTUnwrap(document.page(at: 0)?.string).words
    }
    
    private func measurement(
        bpm: Int, label: RecordingLabel, seconds: Int, minutesLater: Double = 0, note: String? = nil
    ) -> Sample {
        let beats = (0..<seconds * 15).map { sin(Double($0) / 15 * Double(bpm) / 60 * 2 * .pi) }
        return Sample(
            userId: "test", timestamp: Date(timeIntervalSince1970: 1_700_000_000 + minutesLater * 60),
            duration: Double(seconds), sampleRate: 30, bpm: bpm, quality: .good, ppgData: beats,
            heartRates: Array(repeating: Double(bpm), count: seconds), label: label, note: note
        )
    }
}

private extension String {
    /// The same text in one line. A PDF breaks its lines anywhere.
    var words: String { split(whereSeparator: \.isWhitespace).joined(separator: " ") }
}
#endif
