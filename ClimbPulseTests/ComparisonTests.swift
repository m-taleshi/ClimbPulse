//
//  ComparisonTests.swift
//  ClimbPulseTests
//

import XCTest
@testable import ClimbPulse

@MainActor
final class ComparisonTests: XCTestCase {
    private typealias Sample = ClimbPulse.Measurement

    func testTheFactsOfATest() {
        // The Before ends at minute 0. The After begins half a minute before minute 12.
        let test = Comparison(.sample(130, .after, minute: 12), .sample(60, .before))
        XCTAssertEqual(test.measurements.map(\.bpm), [60, 130], "In the order they were taken")
        XCTAssertEqual(test.change, 70)
        XCTAssertEqual(test.timeBetween, 11.5 * 60, accuracy: 0.001)
    }

    func testALongAfterCountsWithItsStart() {
        let falling = (0..<180).map { Double?(max(150 - Double($0), 90)) }
        let test = Comparison(.sample(60, .before), .sample(101, .after, minute: 9, duration: 180, heartRates: falling))
        XCTAssertEqual(test.change, 70, "130 BPM in the first 30 seconds")
        XCTAssertTrue(test.isAboutTheStart)
        XCTAssertEqual(test.timeBetween, 6 * 60, accuracy: 0.001, "It began 3 minutes before it ended")
        XCTAssertFalse(Comparison(.sample(60, .before), .sample(130, .after, minute: 9)).isAboutTheStart)
    }

    func testAComparisonSaysWhenTheStartIsUnknown() throws {
        let before = Sample.sample(60, .before)
        let activity = Activity(start: before.timestamp, duration: 350)
        func test(startBPM: Int?) -> Comparison {
            Comparison(before, .sample(110, .after, minute: 9, duration: 180, startBPM: startBPM, activity: activity))
        }
        let birthDate = Calendar.current.date(byAdding: .year, value: -40, to: before.timestamp)?.timeIntervalSince1970
        XCTAssertEqual(test(startBPM: 135).change, 75)
        XCTAssertEqual(test(startBPM: 135).startText, "The numbers are from the first 30 seconds, so that tests can be compared.")
        XCTAssertFalse(try test(startBPM: 135).intensity(birthDate: birthDate).get().isAtLeast)

        XCTAssertEqual(test(startBPM: nil).change, 50)
        XCTAssertEqual(
            test(startBPM: nil).startText,
            "The first 30 seconds of After could not be read. Its number is from the whole recording."
        )
        XCTAssertTrue(try test(startBPM: nil).intensity(birthDate: birthDate).get().isAtLeast, "The heart had slowed down")
    }

    func testEveryAfterGetsTheLatestBefore() {
        let tests = Comparison.tests(in: [
            .sample(70, .before, minute: 0), .sample(62, .before, minute: 5), .sample(128, .after, minute: 8),
            .sample(88, .recovery, minute: 11), .sample(58, .resting, minute: 30),
            .sample(64, .before, minute: 60), .sample(120, .after, minute: 100)
        ])
        XCTAssertEqual(tests.map { $0.measurements.map(\.bpm) }, [[64, 120], [62, 128]], "The newest test is first")
    }

    func testAMeasurementAtRestIsAlsoABefore() {
        XCTAssertEqual(
            Comparison.tests(in: [.sample(61, .resting), .sample(124, .after, minute: 5)]).map(\.change), [63]
        )
        XCTAssertEqual(
            Comparison.tests(in: [.sample(64, .before), .sample(60, .resting, minute: 2), .sample(124, .after, minute: 9)]).map(\.first.bpm),
            [60], "The latest one"
        )
        let guided = Activity(start: Sample.sampleDay, duration: 60)
        XCTAssertEqual(
            Comparison.tests(in: [
                .sample(64, .before), .sample(60, .resting, minute: 2), .sample(124, .after, minute: 9, activity: guided)
            ]).map(\.first.bpm),
            [64], "A guided test has its own Before"
        )
        XCTAssertTrue(Comparison.tests(in: [.sample(60), .sample(124, .after, minute: 5)]).isEmpty, "Without a label nobody knows")
    }

    func testMeasurementsThatDoNotBelongTogether() {
        XCTAssertTrue(Comparison.tests(in: [.sample(128, .after)]).isEmpty, "No Before")
        XCTAssertTrue(Comparison.tests(in: [.sample(62, .before), .sample(128, .after, minute: 361)]).isEmpty, "Another occasion")
        XCTAssertTrue(Comparison.tests(in: [.sample(62, .resting), .sample(128, .after, minute: 361)]).isEmpty, "Another occasion")
        XCTAssertEqual(
            Comparison.tests(in: [.sample(62, .before), .sample(128, .after, minute: 3), .sample(110, .after, minute: 5)]).map(\.second.bpm),
            [128], "A Before counts once"
        )
    }

    func testAGuidedTestCanTakeAnyTime() {
        let hike = Activity(start: Sample.sampleDay, duration: 7 * 3600)
        let tests = Comparison.tests(in: [.sample(62, .before), .sample(118, .after, minute: 7 * 60 + 1, activity: hike)])
        XCTAssertEqual(tests.map(\.change), [56])
    }

    func testAnUnfinishedTestCanGoOn() {
        let before = Sample.sample(62, .before)
        let running = RunningActivity(before: before.id, start: Sample.sampleDay)
        func unfinished(_ measurements: [Sample], after minutes: Double, running: RunningActivity? = nil) -> Sample? {
            Comparison.unfinishedTest(in: measurements, running: running, now: Sample.sampleDay.addingTimeInterval(minutes * 60))
        }
        XCTAssertEqual(unfinished([.sample(60, .resting, minute: 1), before], after: 59), before)
        XCTAssertNil(unfinished([before], after: 61), "The Before is too old for an activity that has not begun")
        XCTAssertEqual(unfinished([before], after: 300, running: running), before)
        XCTAssertEqual(unfinished([before], after: 7 * 60, running: running), before, "A long hike")
        XCTAssertNil(unfinished([before], after: 25 * 60, running: running), "A forgotten clock")
        XCTAssertNil(unfinished([.sample(128, .after, minute: 3), before], after: 5, running: running))
    }

    func testTheSummaryOfAGroup() throws {
        XCTAssertNil(MeasurementSummary([]))
        let summary = try XCTUnwrap(MeasurementSummary([.sample(60), .sample(70), .sample(65)]))
        XCTAssertEqual(summary.count, 3)
        XCTAssertEqual(summary.mean, 65, accuracy: 0.001)
        XCTAssertEqual(summary.range, 60...70)
    }
}
