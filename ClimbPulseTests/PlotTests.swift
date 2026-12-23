//
//  PlotTests.swift
//  ClimbPulseTests
//
//  Where a plot has its marks, and how a recording is cut into rows.
//

import XCTest
@testable import ClimbPulse

final class PlotTests: XCTestCase {
    func testATimeAxisHasSixToEightMarks() {
        // A recording is always a little longer than the seconds it was asked for.
        XCTAssertEqual(TimeAxis(duration: 30.02).marks, [0, 5, 10, 15, 20, 25, 30])
        XCTAssertEqual(TimeAxis(duration: 31).marks, [0, 5, 10, 15, 20, 25, 30])
        XCTAssertEqual(TimeAxis(duration: 60).marks, [0, 10, 20, 30, 40, 50, 60])
        XCTAssertEqual(TimeAxis(duration: 180.03).marks, [0, 30, 60, 90, 120, 150, 180])
        XCTAssertEqual(TimeAxis(duration: 300).marks, [0, 60, 120, 180, 240, 300])
        let counts = (6...10_000).map { TimeAxis(duration: Double($0)).marks.count }
        XCTAssertLessThanOrEqual(counts.max() ?? 0, 8)
        XCTAssertGreaterThanOrEqual(counts.min() ?? 0, 4, "Lengths that no round step fits well")
    }

    func testTheRowsShowTheWholeRecording() throws {
        // One value per 0.1 seconds. Each one is the time at which it was recorded.
        let values = (0...300).map { Double($0) / 10 }
        let pulse = PulseRows(values: values, duration: 30)
        XCTAssertEqual(pulse.rows.map(\.start), [0, 10, 20])
        XCTAssertEqual(pulse.secondsPerRow, 10)
        for row in pulse.rows {
            XCTAssertEqual(row.points.count, 101, "From edge to edge")
            XCTAssertEqual(try XCTUnwrap(row.points.first).x, 0, accuracy: 1e-9)
            XCTAssertEqual(try XCTUnwrap(row.points.last).x, 1, accuracy: 1e-9)
        }
    }

    func testRecordingsOfOtherLengths() {
        func rows(_ duration: Double) -> PulseRows {
            PulseRows(values: (0...Int(duration * 15)).map { sin(Double($0)) }, duration: duration)
        }
        XCTAssertEqual(rows(180).rows.count, 18)
        XCTAssertEqual(rows(31).rows.count, 3, "One more second does not get a row of its own")
        XCTAssertEqual(rows(31).secondsPerRow, 31.0 / 3, accuracy: 1e-9)
        XCTAssertEqual(rows(14).rows.map(\.start), [0, 10])
        XCTAssertEqual(rows(14).rows.last?.points.last?.x ?? 0, 0.4, accuracy: 1e-9, "The last row ends early")
        XCTAssertEqual(rows(11).rows.count, 1)
        XCTAssertTrue(PulseRows(values: [], duration: 30).rows.isEmpty)
        XCTAssertTrue(PulseRows(values: [1], duration: 30).rows.isEmpty)
    }

    /// The pulse of the second row is ten times weaker, and there is one strong movement in the third.
    func testEveryRowIsAsHighAsItsOwnPulse() {
        var values = (0...449).map { sin(Double($0) / 15 * 2 * .pi) * (150..<300 ~= $0 ? 0.1 : 1) }
        values[400] = 40
        for row in PulseRows(values: values, duration: 30).rows {
            let heights = row.points.map(\.y).sorted()
            XCTAssertGreaterThan(heights[heights.count * 9 / 10], 0.7, "Row \(row.id)")
            XCTAssertLessThan(heights[heights.count / 10], -0.7, "Row \(row.id)")
            XCTAssertLessThanOrEqual(heights.map(abs).max() ?? 2, 1)
        }
        // Peaks that are higher than the valleys are deep do not leave the lower half empty.
        let peaks = PulseRows(values: values.prefix(150).map { max($0, 0) }, duration: 10).rows[0].points.map(\.y)
        XCTAssertEqual(peaks.min() ?? 0, -0.8, accuracy: 0.05)
        XCTAssertEqual(peaks.max() ?? 0, 0.8, accuracy: 0.05)
        let silence = PulseRows(values: Array(repeating: 0, count: 450), duration: 30)
        XCTAssertEqual(silence.rows.flatMap(\.points).map(\.y).max(), 0)
    }
}
