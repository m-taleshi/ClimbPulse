//
//  IntensityTests.swift
//  ClimbPulseTests
//

import XCTest
@testable import ClimbPulse

@MainActor
final class IntensityTests: XCTestCase {
    private typealias Sample = ClimbPulse.Measurement
    private typealias Level = Intensity.Level
    
    /// Worked out by hand: the highest heart rate is 208 − 0.7 × age.
    func testTheShareAndItsLevels() throws {
        let cases: [(age: Int, before: Int, after: Int, share: Double, levels: ClosedRange<Level>)] = [
            (40, 61, 128, 0.563, .moderate ... .vigorous), (60, 61, 134, 0.695, .vigorous ... .vigorous),
            (40, 65, 110, 0.391, .light ... .moderate), (40, 65, 95, 0.261, .veryLight ... .veryLight),
            (30, 60, 178, 0.929, .vigorous ... .nearMaximal), (40, 60, 195, 1, .nearMaximal ... .nearMaximal)
        ]
        for test in cases {
            let intensity = try Intensity(before: test.before, after: test.after, age: test.age, delay: 9)
            XCTAssertEqual(intensity.share, test.share, accuracy: 0.001)
            XCTAssertEqual(intensity.levels, test.levels, "\(test.before) to \(test.after) at \(test.age)")
            XCTAssertFalse(intensity.isAtLeast)
        }
    }
    
    func testALevelBeginsAtItsShare() throws {
        XCTAssertEqual([0, 0.299, 0.3, 0.4, 0.599, 0.6, 0.9, 1].map(Level.init), [
            .veryLight, .veryLight, .light, .moderate, .moderate, .vigorous, .nearMaximal, .nearMaximal
        ])
        let intensity = try Intensity(before: 60, after: 120, age: 40, delay: 0)
        XCTAssertEqual(intensity.heartRate(at: .moderate), 108, accuracy: 0.001)
        XCTAssertEqual(intensity.heartRate(at: .nearMaximal), 168, accuracy: 0.001)
    }
    
    func testALateAfterIsOnlyALowerLimit() throws {
        for delay in [31.0, nil] {
            XCTAssertTrue(try Intensity(before: 61, after: 128, age: 40, delay: delay).isAtLeast)
            XCTAssertEqual(try Intensity(before: 61, after: 128, age: 40, delay: delay).levels, .moderate ... .moderate)
            XCTAssertEqual(obstacle(before: 65, after: 95, delay: delay), .tooLate, "At least very light says nothing")
        }
        XCTAssertFalse(try Intensity(before: 61, after: 128, age: 40, delay: 30).isAtLeast)
    }
    
    func testTheWords() throws {
        XCTAssertEqual(try Intensity(before: 61, after: 128, age: 40, delay: 9).words, "Moderate to vigorous")
        XCTAssertEqual(try Intensity(before: 61, after: 128, age: 40, delay: 45).words, "At least moderate")
        let usual = try Intensity(before: 61, after: 128, age: 40, delay: 9).explanation
        XCTAssertTrue(usual.contains("of the way to the highest one expected at your age, around 180."), usual)
        let aboveTheHighest = try Intensity(before: 60, after: 195, age: 40, delay: 9).explanation
        XCTAssertTrue(aboveTheHighest.hasSuffix("The highest one expected at your age is around 180."), aboveTheHighest)
    }
    
    func testWithoutAnEstimate() {
        XCTAssertEqual(obstacle(before: 61, after: 128, age: nil), .noBirthMonth)
        XCTAssertEqual(obstacle(before: 61, after: 128, age: 17), .tooYoung)
        XCTAssertEqual(obstacle(before: 101, after: 150), .notAtRest)
        XCTAssertEqual(obstacle(before: 61, after: 61), .noRise)
        XCTAssertEqual(obstacle(before: 61, after: 61, age: nil), .noRise, "A birth month would not help")
        XCTAssertEqual(obstacle(before: 101, after: 150, age: nil), .notAtRest, "A birth month would not help")
    }
    
    func testATestKnowsTheAgeAndTheDelayOnItsDay() throws {
        // The activity ends at minute 5. The After begins 12 seconds later and is saved 30 seconds after that.
        let activity = Activity(start: Sample.sampleDay.addingTimeInterval(60), duration: 240)
        let test = Comparison(.sample(61, .before), .sample(128, .after, minute: 5.7, activity: activity))
        XCTAssertEqual(try XCTUnwrap(test.delay), 12, accuracy: 0.001)
        let birthday = try XCTUnwrap(Calendar.current.date(byAdding: .year, value: -40, to: Sample.sampleDay))
        let intensity = try test.intensity(birthDate: birthday.timeIntervalSince1970).get()
        XCTAssertEqual(intensity.highest, 180, accuracy: 0.001)
        XCTAssertFalse(intensity.isAtLeast)
        let dayAfter = birthday.addingTimeInterval(86_400)
        XCTAssertEqual(try test.intensity(birthDate: dayAfter.timeIntervalSince1970).get().highest, 180.7, accuracy: 0.001)
        XCTAssertEqual(test.intensity(birthDate: nil), .failure(.noBirthMonth))
        XCTAssertNil(Comparison(.sample(61, .before), .sample(128, .after, minute: 5)).delay, "Without a clock nobody knows")
    }
    
    func testOnlyATestTellsHowHardItWas() {
        XCTAssertTrue(Comparison(.sample(61, .before), .sample(128, .after, minute: 5)).isTest)
        XCTAssertTrue(Comparison(.sample(61, .resting), .sample(128, .after, minute: 5)).isTest)
        XCTAssertFalse(Comparison(.sample(61, .resting), .sample(66, .resting, minute: 5)).isTest)
        XCTAssertFalse(Comparison(.sample(61), .sample(128, .after, minute: 5)).isTest)
        XCTAssertFalse(Comparison(.sample(128, .after), .sample(61, .before, minute: 5)).isTest)
    }
    
    private func obstacle(before: Int, after: Int, age: Int? = 40, delay: TimeInterval? = 9) -> Intensity.Obstacle? {
        do throws(Intensity.Obstacle) {
            _ = try Intensity(before: before, after: after, age: age, delay: delay)
            return nil
        } catch {
            return error
        }
    }
}
