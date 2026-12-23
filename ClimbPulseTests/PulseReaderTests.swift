//
//  PulseReaderTests.swift
//  ClimbPulseTests
//
//  Which pulse is read from a fingertip, and when there is none. All signals are computed.
//

import XCTest
@testable import ClimbPulse

@MainActor
final class PulseReaderTests: XCTestCase {
    private let reader = PulseReader()
    private let processor = PPGProcessor()

    // MARK: - Clear signals

    func testAClearPulseIsReadByTheBeatCount() throws {
        for bpm in [48.0, 72, 110, 150, 185] {
            let pulse = SyntheticPPG.pulse(bpm: bpm, seed: 3).samples
            let counted = try XCTUnwrap(processor.reading(of: pulse))
            XCTAssertEqual(counted.quality, .good)

            let expected = PulseReader.Reading(bpm: counted.bpm, quality: .good, light: .green)
            XCTAssertEqual(reading(red: pulse, green: pulse), expected, "\(bpm) BPM")
            XCTAssertEqual(reading(red: noise(seed: 1), green: pulse), expected, "\(bpm) BPM, only in green")
        }
    }

    func testAPulseThatOnlyRedShows() throws {
        let pulse = SyntheticPPG.pulse(bpm: 72).samples
        let counted = try XCTUnwrap(processor.reading(of: pulse))
        XCTAssertEqual(reading(red: pulse), PulseReader.Reading(bpm: counted.bpm, quality: .good, light: .red))
    }

    // MARK: - Noisy signals

    func testAFastPulseInNoise() throws {
        for bpm in [100.0, 120, 140, 160, 180] {
            let pulse = SyntheticPPG.noisyPulse(bpm: bpm, wander: 1.2, seed: 2)
            XCTAssertNil(processor.reading(of: pulse.samples), "\(bpm) BPM is too noisy to count beats")

            let reading = try XCTUnwrap(reading(red: pulse.samples, trying: [.after, .before]), "\(bpm) BPM")
            XCTAssertEqual(reading.bpm, pulse.bpm, accuracy: 5)
            XCTAssertEqual(reading.quality, .noisy)
            XCTAssertEqual(reading.light, .red)
        }
    }

    /// In a noisy signal, the beat count can take noise for beats.
    func testTheStairTestMethodGoesBeforeANoisyCount() throws {
        let pulse = SyntheticPPG.noisyPulse(bpm: 180, wander: 0.8, seed: 7)
        let counted = try XCTUnwrap(processor.reading(of: pulse.samples))
        XCTAssertEqual(counted.quality, .noisy)
        XCTAssertGreaterThan(counted.bpm, pulse.bpm + 10)

        let reading = try XCTUnwrap(reading(red: pulse.samples, trying: [.after, .before]))
        XCTAssertEqual(reading.bpm, pulse.bpm, accuracy: 5)
        XCTAssertEqual(reading.quality, .noisy)
    }

    func testTheOtherSettingsAreTriedToo() throws {
        let pulse = SyntheticPPG.noisyPulse(bpm: 160, wander: 1.2, seed: 2)
        XCTAssertNil(reading(red: pulse.samples, trying: [.before]))
        let reading = try XCTUnwrap(reading(red: pulse.samples, trying: [.before, .after]))
        XCTAssertEqual(reading.bpm, pulse.bpm, accuracy: 5)
    }

    func testANoisyCountIsUsedWhenNothingPassesTheCheck() throws {
        let pulse = SyntheticPPG.noisyPulse(bpm: 120, wander: 0.8, duration: 10, seed: 5)
        let counted = try XCTUnwrap(processor.reading(of: pulse.samples))
        XCTAssertEqual(counted.quality, .noisy)
        XCTAssertEqual(counted.bpm, pulse.bpm, accuracy: 5)
        XCTAssertEqual(reading(red: pulse.samples), PulseReader.Reading(bpm: counted.bpm, quality: .noisy, light: .red))
    }

    func testDroppedFramesDoNotChangeANoisyPulse() throws {
        let pulse = SyntheticPPG.noisyPulse(bpm: 70, wander: 0.6, seed: 1)
        let samples = pulse.samples.enumerated().filter { !$0.offset.isMultiple(of: 3) }.map(\.element)
        let reading = try XCTUnwrap(reading(red: samples))
        XCTAssertEqual(reading.bpm, pulse.bpm, accuracy: 5)
        XCTAssertEqual(reading.quality, .noisy)
    }

    /// When every second beat is stronger, the count takes only those.
    func testEverySecondBeatIsNotTheHeartRate() throws {
        let all = SyntheticPPG.samples(bpm: 120, sampleRate: 30, duration: 10, amplitude: 4)
        let second = SyntheticPPG.samples(bpm: 60, sampleRate: 30, duration: 10, amplitude: 2)
        let beats = zip(all, second).map { PPGSample(timestamp: $0.timestamp, value: $0.value + $1.value) }
        XCTAssertEqual(try XCTUnwrap(processor.reading(of: beats)).bpm, 60, accuracy: 1)
        XCTAssertEqual(try XCTUnwrap(reading(red: beats)).bpm, 120, accuracy: 1)
    }

    /// Between two beats of a slow pulse there is time for one or two that are not there.
    func testASlowPulseIsNotReadAsTwoOrThreeBeats() throws {
        let cases: [(bpm: Double, wander: Double, duration: Double, seed: UInt64, settings: StairTestMethod.Settings, times: Double)] = [
            (44, 0.4, 30, 5, .before, 3),
            (42, 0.8, 30, 7, .after, 3),
            (42, 0.4, 10, 20, .after, 3),
            (60, 0.8, 30, 9, .after, 2),
            // Only the strength at half and at a third of the rate shows that these two are wrong.
            (64, 0.8, 10, 17, .after, 2),
            (40, 0.5, 20, 49, .after, 3)
        ]
        for test in cases {
            let pulse = SyntheticPPG.noisyPulse(bpm: test.bpm, wander: test.wander, duration: test.duration, seed: test.seed)
            let estimate = try XCTUnwrap(StairTestMethod().estimate(from: pulse.samples.map(\.value), with: test.settings))
            XCTAssertEqual(estimate.bpm / pulse.bpm, test.times, accuracy: 0.15, "On its own, the method is wrong")
            XCTAssertNil(reading(red: pulse.samples, trying: [test.settings]), "\(test.bpm) BPM, \(test.duration) s")
        }
    }

    func testNoiseIsNotAPulse() {
        for (duration, seeds) in [(10.0, 1...40), (30, 1...10)] as [(Double, ClosedRange<UInt64>)] {
            for seed in seeds {
                XCTAssertNil(reading(red: noise(duration: duration, seed: seed)), "Noise \(seed), \(duration) s")
                let wandering = SyntheticPPG.scene(wander: 3, noise: 1, duration: duration, seed: seed)
                XCTAssertNil(reading(red: wandering), "Wandering light \(seed), \(duration) s")
            }
        }
    }

    /// It swings at about the rate of a pulse, so the stair-test method alone always finds one. The
    /// check of the beats stops most of it. Movement that is as regular as a pulse gets through.
    func testMostIrregularMovementIsNotAPulse() {
        let readings = (1...20 as ClosedRange<UInt64>).filter { seed in
            let movement = SyntheticPPG.movement(rate: 110, seed: seed)
            XCTAssertNotNil(StairTestMethod().estimate(from: movement.map(\.value), with: .after))
            return reading(red: movement) != nil
        }
        XCTAssertLessThanOrEqual(readings.count, 2)
    }

    func testNothingToRead() {
        XCTAssertNil(reading(red: []))
        XCTAssertNil(reading(red: SyntheticPPG.pulse(bpm: 72, duration: 3).samples), "Too short")
        XCTAssertNil(reading(red: SyntheticPPG.samples(bpm: 72, sampleRate: 30, duration: 30, amplitude: 0)), "Flat")
    }

    // MARK: - Helpers

    /// The reading of a fingertip. Without `green`, no green light gets through.
    private func reading(
        red: [PPGSample],
        green: [PPGSample]? = nil,
        trying settings: [StairTestMethod.Settings] = [.before, .after]
    ) -> PulseReader.Reading? {
        let frames = red.enumerated().map { index, sample in
            PulseRecorder.Frame(timestamp: sample.timestamp, red: sample.value, green: green?[index].value ?? 0)
        }
        return reader.reading(of: frames, trying: settings)
    }

    private func noise(duration: Double = 30, seed: UInt64) -> [PPGSample] {
        SyntheticPPG.scene(wander: 0, noise: 20, duration: duration, seed: seed)
    }
}
