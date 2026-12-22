//
//  PPGProcessorTests.swift
//  ClimbPulseTests
//
//  Regression tests for the heart-rate estimator on synthetic signals.
//  A passing test does not mean a measurement on a person is accurate.
//

import XCTest
@testable import ClimbPulse

final class PPGProcessorTests: XCTestCase {
    private let processor = PPGProcessor()

    // MARK: - Clean signals

    func testEveryWholeRateIsWithinOneBPM() {
        // Most of these beats do not last a whole number of frames.
        for bpm in stride(from: 45.0, through: 190, by: 1) {
            let samples = SyntheticPPG.samples(bpm: bpm, sampleRate: 30, duration: 30)
            assertReading(of: samples, is: bpm)
            assertReading(of: samples, is: bpm, lastSeconds: 10)
            XCTAssertEqual(processor.reading(of: samples)?.quality, .good)
        }
    }

    func testOtherSampleRates() {
        for sampleRate in [20.0, 24, 60] {
            for bpm in [52.0, 75, 110, 170] {
                assertReading(of: SyntheticPPG.samples(bpm: bpm, sampleRate: sampleRate, duration: 20), is: bpm)
            }
        }
    }

    func testAmplitudeDoesNotMatter() {
        // The green channel of a lit fingertip stays below 1 of 255 on an iPhone 14 Pro.
        for amplitude in [0.05, 5, 80] {
            assertReading(
                of: SyntheticPPG.samples(bpm: 63, sampleRate: 30, duration: 20, amplitude: amplitude, baseline: 100),
                is: 63
            )
        }
    }

    func testDriftNoiseClippingAndSpikes() {
        let signals = [
            SyntheticPPG.samples(bpm: 77, sampleRate: 30, duration: 20, driftPerSecond: 2),
            SyntheticPPG.samples(bpm: 77, sampleRate: 30, duration: 20, noiseAmplitude: 1.5, seed: 42),
            SyntheticPPG.samples(bpm: 77, sampleRate: 30, duration: 20, amplitude: 40, clip: 110...146),
            SyntheticPPG.samples(bpm: 77, sampleRate: 30, duration: 20, seed: 3, spikeEvery: 45, spikeAmplitude: 80)
        ]
        for samples in signals {
            assertReading(of: samples, is: 77)
        }
    }

    // MARK: - Lifelike pulses

    func testLifelikePulsesMatchTheirMeanRate() {
        // At rest the second wave can be more than half as high as the first.
        for secondWave in [0, 0.3, 0.6] {
            for bpm in stride(from: 42.0, through: 186, by: 6) {
                for seed in 1...3 as ClosedRange<UInt64> {
                    let pulse = SyntheticPPG.pulse(bpm: bpm, secondWave: secondWave, seed: seed)
                    assertReading(of: pulse.samples, is: pulse.bpm)
                }
            }
        }
    }

    func testAFastNoisyPulseIsNotReadAsHalfItsRate() {
        for bpm in stride(from: 130.0, through: 186, by: 4) {
            for seed in 1...5 as ClosedRange<UInt64> {
                let pulse = SyntheticPPG.pulse(bpm: bpm, duration: 10, secondWave: 0.1, noise: 0.5, seed: seed)
                guard let reading = processor.reading(of: pulse.samples) else { continue }
                XCTAssertGreaterThan(reading.bpm, 0.8 * pulse.bpm)
            }
        }
    }

    func testAHeartbeatIsAPeakInTheWaveform() throws {
        // One beat per second. The brightness is lowest 0.18 seconds into each beat.
        let samples = SyntheticPPG.pulse(bpm: 60, duration: 12, noise: 0, beatVariation: 0).samples
        let waveform = processor.waveform(of: samples)
        for second in 3..<11 {
            let beat = waveform.filter { $0.timestamp >= Double(second) - 0.3 && $0.timestamp < Double(second) + 0.7 }
            let top = try XCTUnwrap(beat.max { $0.value < $1.value })
            XCTAssertEqual(top.timestamp, Double(second) + 0.18, accuracy: 0.15)
        }
    }

    func testOnlyTheRequestedSecondsAreUsed() {
        let slow = SyntheticPPG.samples(bpm: 60, sampleRate: 30, duration: 20)
        let fast = SyntheticPPG.samples(bpm: 120, sampleRate: 30, duration: 20)
            .map { PPGSample(timestamp: $0.timestamp + 20, value: $0.value) }
        assertReading(of: slow + fast, is: 120, lastSeconds: 10)
    }

    // MARK: - Time base

    func testDroppedFramesDoNotChangeTheRate() {
        for dropEvery in [10, 5, 3] {
            assertReading(of: SyntheticPPG.samples(bpm: 72, sampleRate: 30, duration: 20, dropEvery: dropEvery), is: 72)
        }
    }

    func testOnlyTheSamplesAfterALongGapAreUsed() {
        let samples = SyntheticPPG.samples(bpm: 72, sampleRate: 30, duration: 30)
            .filter { $0.timestamp < 5 || $0.timestamp > 15 }
        assertReading(of: samples, is: 72)
        XCTAssertGreaterThan(processor.waveform(of: samples).first?.timestamp ?? 0, 15)
    }

    func testTimestampsThatDoNotAdvanceGiveNoReading() {
        let samples = SyntheticPPG.samples(bpm: 60, sampleRate: 30, duration: 20)
        XCTAssertNil(processor.reading(of: samples.map { PPGSample(timestamp: 0, value: $0.value) }))
        XCTAssertNil(processor.reading(of: samples.map { PPGSample(timestamp: -$0.timestamp, value: $0.value) }))
    }

    // MARK: - No pulse

    func testShortEmptyAndFlatSignalsGiveNoReading() {
        XCTAssertNil(processor.reading(of: []))
        XCTAssertNil(processor.reading(of: SyntheticPPG.samples(bpm: 60, sampleRate: 30, duration: 2)))
        XCTAssertNil(processor.reading(of: SyntheticPPG.samples(bpm: 60, sampleRate: 30, duration: 20, amplitude: 0)))
        XCTAssertTrue(processor.waveform(of: []).isEmpty)
        XCTAssertTrue(processor.storedWaveform(of: []).isEmpty)
    }

    func testRatesOutsideTheRangeGiveNoReading() {
        for bpm in [20.0, 30, 38, 205, 220, 240, 280] {
            XCTAssertNil(processor.reading(of: SyntheticPPG.samples(bpm: bpm, sampleRate: 30, duration: 30)), "\(bpm) BPM")
        }
    }

    func testACameraWithoutAFingerGivesNoReading() {
        for (wander, noise) in [(0.0, 3.0), (0.8, 0.5), (2.0, 0.1)] {
            let readings = (1...200).compactMap { seed in
                processor.reading(of: SyntheticPPG.scene(wander: wander, noise: noise, duration: 30, seed: UInt64(seed)))
            }
            XCTAssertLessThanOrEqual(readings.count, 2, "wander \(wander), noise \(noise)")
            XCTAssertFalse(readings.contains { $0.quality == .good })
        }
    }

    // MARK: - Saved waveform

    func testTheSavedWaveformKeepsEveryBeat() {
        for bpm in [45.0, 90, 120, 150, 190] {
            let stored = processor.storedWaveform(of: SyntheticPPG.samples(bpm: bpm, sampleRate: 30, duration: 30))
            let beats = zip(stored, stored.dropFirst()).filter { $0 < 0 && $1 >= 0 }.count
            XCTAssertEqual(Double(beats), bpm / 2, accuracy: 1.5, "\(bpm) BPM")
            XCTAssertEqual(stored.count, 450)
        }
    }

    private func assertReading(
        of samples: [PPGSample],
        is bpm: Double,
        lastSeconds: Double = .infinity,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        guard let reading = processor.reading(of: samples, lastSeconds: lastSeconds) else {
            return XCTFail("No reading at \(bpm) BPM", file: file, line: line)
        }
        XCTAssertEqual(reading.bpm, bpm, accuracy: 1, file: file, line: line)
    }
}
