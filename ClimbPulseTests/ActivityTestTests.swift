//
//  ActivityTestTests.swift
//  ClimbPulseTests
//
//  The order of a test with Before, activity, and After.
//

import XCTest
@testable import ClimbPulse

@MainActor
final class ActivityTestTests: XCTestCase {
    private let start = ClimbPulse.Measurement.sampleDay.addingTimeInterval(60)

    func testAWholeTest() throws {
        var test = ActivityTest()
        XCTAssertEqual(test.step, .overview)
        test.begin()
        XCTAssertEqual(test.step, .measuring(.before))

        XCTAssertEqual(test.record(.sample(62), height: nil).label, .before)
        XCTAssertEqual(test.step, .ready)
        XCTAssertNil(test.comparison)

        test.startActivity(at: start)
        XCTAssertEqual(test.step, .active(since: start))
        XCTAssertEqual(test.running, RunningActivity(before: try XCTUnwrap(test.before).id, start: start))

        test.endActivity(at: start.addingTimeInterval(75), bodyMass: 70)
        XCTAssertEqual(test.step, .measuring(.after))
        XCTAssertEqual(test.running?.start, start, "The app can still be closed before the After is there")

        let after = test.record(.sample(128, minute: 3), height: 14.34)
        XCTAssertEqual(after.label, .after)
        XCTAssertEqual(after.activity, Activity(start: start, duration: 75, height: 14.3, bodyMass: 70))
        XCTAssertEqual(test.step, .result)
        XCTAssertNil(test.running)
        XCTAssertEqual(test.comparison?.measurements.map(\.bpm), [62, 128])
    }

    func testTheAfterCanBeRatedOnceItIsSaved() {
        var test = finishedTest(seconds: 75, height: 14)
        let rated = test.editAfter { $0.activity?.effort = 7 }
        XCTAssertEqual(rated?.activity?.effort, 7)
        XCTAssertEqual(rated?.activity?.height, 14)
        XCTAssertEqual(test.comparison?.second.activity?.effort, 7)
        XCTAssertNil(test.editAfter { $0.activity?.effort = 7 }, "Nothing to save")
    }

    func testOnlyARealClimbHasAHeight() {
        func height(_ meters: Double?, seconds: Double = 75) -> Double? {
            finishedTest(seconds: seconds, height: meters).comparison?.activity?.height
        }
        XCTAssertEqual(height(14), 14)
        XCTAssertNil(height(1.4), "Noise")
        XCTAssertNil(height(-12), "Down")
        XCTAssertNil(height(nil), "No barometer")
        XCTAssertEqual(height(30, seconds: 600), 30)
        XCTAssertNil(height(30, seconds: 601), "The weather changes the pressure too")
    }

    func testClimbingPowerNeedsAWeightAndAClimb() throws {
        func power(_ height: Double?, seconds: Double, bodyMass: Double?) -> Double? {
            Activity(start: start, duration: seconds, height: height, bodyMass: bodyMass).climbingPower
        }
        XCTAssertEqual(try XCTUnwrap(power(14.3, seconds: 75, bodyMass: 70)), 70 * 9.807 * 14.3 / 75, accuracy: 0.001)
        XCTAssertNil(power(14.3, seconds: 75, bodyMass: nil))
        XCTAssertNil(power(nil, seconds: 75, bodyMass: 70))
        XCTAssertNil(power(14.3, seconds: 500, bodyMass: 70), "A walk that ends a little higher")
    }

    func testGoOnWithAnEarlierBefore() {
        let before = ClimbPulse.Measurement.sample(62, .before)
        XCTAssertEqual(ActivityTest(goingOnWith: before).step, .ready)
        XCTAssertEqual(
            ActivityTest(goingOnWith: before, running: .init(before: before.id, start: start)).step,
            .active(since: start), "The clock went on without the app"
        )
        XCTAssertEqual(ActivityTest(goingOnWith: before, running: .init(before: UUID(), start: start)).step, .ready)
    }

    func testTakingTheBeforeAgainReplacesIt() {
        var test = ActivityTest()
        test.begin()
        let first = test.record(.sample(75), height: nil)
        test.measureBeforeAgain()
        XCTAssertEqual(test.step, .measuring(.before))
        test.goBack()
        XCTAssertEqual(test.step, .ready)
        XCTAssertEqual(test.before, first, "Cancelled, so the first one still counts")
        XCTAssertEqual(test.replaced, [])

        test.measureBeforeAgain()
        _ = test.record(.sample(62), height: nil)
        XCTAssertEqual(test.before?.bpm, 62)
        XCTAssertEqual(test.replaced, [first.id])
    }

    func testCancellingGoesOneStepBackAndKeepsTheClockRunning() {
        var test = ActivityTest()
        test.begin()
        test.goBack()
        XCTAssertEqual(test.step, .overview)

        test.begin()
        _ = test.record(.sample(62), height: nil)
        test.startActivity(at: start)
        test.endActivity(at: start.addingTimeInterval(20), bodyMass: nil)
        test.goBack()
        XCTAssertEqual(test.step, .active(since: start), "Pressed too early, the time goes on")
        test.goBack()
        XCTAssertEqual(test.step, .ready)
        XCTAssertEqual(test.before?.bpm, 62)
    }

    func testStepsOutOfOrderChangeNothing() {
        var test = ActivityTest()
        test.startActivity(at: start)
        test.endActivity(at: start, bodyMass: nil)
        test.measureBeforeAgain()
        XCTAssertNil(test.editAfter { $0.note = "No After yet" })
        XCTAssertEqual(test.step, .overview)
    }

    private func finishedTest(seconds: Double, height: Double?) -> ActivityTest {
        var test = ActivityTest()
        test.begin()
        _ = test.record(.sample(62), height: nil)
        test.startActivity(at: start)
        test.endActivity(at: start.addingTimeInterval(seconds), bodyMass: 70)
        _ = test.record(.sample(128, minute: 20), height: height)
        return test
    }
}
