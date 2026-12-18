//
//  PPGProcessorTests.swift
//  ClimbPulseTests
//
//  Baseline regression tests for the current peak-interval BPM estimator.
//  A passing test means the current algorithm reproduced its baseline.
//  It does not mean the measurement is clinically accurate.
//

import XCTest
@testable import ClimbPulse

@MainActor
final class PPGProcessorTests: XCTestCase {
    private let processor = PPGProcessor()
    private let cleanRates = [45.0, 60.0, 75.0, 90.0, 120.0, 150.0, 180.0]

    func testCleanSineWavesStayWithinOneSampleOfTheReference() {
        for bpm in cleanRates {
            let samples = SyntheticPPG.samples(bpm: bpm, sampleRate: 30, duration: 20)
            assertBaseline(samples: samples, referenceBPM: bpm, sampleRate: 30)
        }
    }

    func testCleanSignalAtAlternateSampleRates() {
        for sampleRate in [20.0, 60.0] {
            let samples = SyntheticPPG.samples(bpm: 75, sampleRate: sampleRate, duration: 20)
            assertBaseline(samples: samples, referenceBPM: 75, sampleRate: sampleRate)
        }
    }

    func testAmplitudeDoesNotChangeTheCleanEstimate() {
        for amplitude in [5.0, 40.0, 80.0] {
            let samples = SyntheticPPG.samples(bpm: 60, sampleRate: 30, duration: 20, amplitude: amplitude)
            assertBaseline(samples: samples, referenceBPM: 60, sampleRate: 30)
        }
    }

    func testSlowBaselineDriftStaysWithinOneSample() {
        let samples = SyntheticPPG.samples(
            bpm: 75,
            sampleRate: 30,
            duration: 20,
            driftPerSecond: 2
        )
        assertBaseline(samples: samples, referenceBPM: 75, sampleRate: 30)
    }

    func testSmallHighFrequencyNoiseStaysWithinOneSample() {
        let samples = SyntheticPPG.samples(
            bpm: 75,
            sampleRate: 30,
            duration: 20,
            noiseAmplitude: 1.5,
            seed: 42
        )
        assertBaseline(samples: samples, referenceBPM: 75, sampleRate: 30)
    }

    func testClippedCleanSignalStaysWithinOneSample() {
        let samples = SyntheticPPG.samples(
            bpm: 60,
            sampleRate: 30,
            duration: 20,
            amplitude: 40,
            clip: 110...146
        )
        assertBaseline(samples: samples, referenceBPM: 60, sampleRate: 30)
    }

    func testDroppedSamplesAreAKnownGapLimitation() {
        // The estimator counts array indexes and divides by the supplied sample rate.
        // Dropping samples shortens the array, so the estimate rises even though the
        // remaining timestamps still describe 60 BPM. That limitation is tracked separately.
        let samples = SyntheticPPG.samples(bpm: 60, sampleRate: 30, duration: 20, dropEvery: 10)
        let estimate = processor.calculateBPM(from: samples, sampleRate: 30)
        XCTAssertNotNil(estimate)
        XCTAssertGreaterThan(estimate ?? 0, 64)
    }

    func testZeroTimestampsAreNotRejected() {
        // Tracked in https://github.com/m-taleshi/ClimbPulse/issues/6
        XCTExpectFailure("The processor does not validate timestamps. Indexed samples still produce a BPM. See issue 6.")
        var samples = SyntheticPPG.samples(bpm: 60, sampleRate: 30, duration: 20)
        samples = samples.map { PPGSample(timestamp: 0, value: $0.value) }
        XCTAssertNil(processor.calculateBPM(from: samples, sampleRate: 30))
    }

    func testNonPositiveSampleRatesProduceNoBPM() {
        // Intervals are sample-count divided by the supplied rate. A non-positive rate
        // cannot produce an interval inside 0.3-1.5 seconds, so the estimate is nil.
        // The filter itself still substitutes 1 Hz internally and does not report an error.
        let samples = SyntheticPPG.samples(bpm: 60, sampleRate: 30, duration: 20)
        XCTAssertNil(processor.calculateBPM(from: samples, sampleRate: 0))
        XCTAssertNil(processor.calculateBPM(from: samples, sampleRate: -30))
    }

    func testOccasionalMotionSpikesStayWithinOneSample() {
        let samples = SyntheticPPG.samples(
            bpm: 75,
            sampleRate: 30,
            duration: 20,
            seed: 3,
            spikeEvery: 45,
            spikeAmplitude: 80
        )
        assertBaseline(samples: samples, referenceBPM: 75, sampleRate: 30)
    }

    func testInsufficientDurationReturnsNil() {
        let samples = SyntheticPPG.samples(bpm: 60, sampleRate: 30, duration: 2)
        XCTAssertLessThan(samples.count, 100)
        XCTAssertNil(processor.calculateBPM(from: samples, sampleRate: 30))
    }

    func testEmptyAndFlatSignalsReturnNil() {
        XCTAssertNil(processor.calculateBPM(from: [], sampleRate: 30))
        let flat = (0..<600).map { PPGSample(timestamp: Double($0) / 30.0, value: 128) }
        XCTAssertNil(processor.calculateBPM(from: flat, sampleRate: 30))
    }

    func testOutOfRangeRatesReturnNil() {
        let slow = SyntheticPPG.samples(bpm: 20, sampleRate: 30, duration: 30)
        let fast = SyntheticPPG.samples(bpm: 240, sampleRate: 30, duration: 20)
        XCTAssertNil(processor.calculateBPM(from: slow, sampleRate: 30))
        XCTAssertNil(processor.calculateBPM(from: fast, sampleRate: 30))
    }

    func testCleanSignalIsClassifiedGoodAndFlatSignalIsNoisy() {
        let clean = SyntheticPPG.samples(bpm: 75, sampleRate: 30, duration: 20)
        XCTAssertEqual(processor.assessQuality(samples: clean, sampleRate: 30), .good)

        let flat = (0..<600).map { PPGSample(timestamp: Double($0) / 30.0, value: 128) }
        XCTAssertEqual(processor.assessQuality(samples: flat, sampleRate: 30), .noisy)
        XCTAssertEqual(processor.assessQuality(samples: [], sampleRate: 30), .noisy)
    }

    func testNoiseWithoutAPulseIsClassifiedNoisy() {
        let noise = SyntheticPPG.samples(
            bpm: 0.01,
            sampleRate: 30,
            duration: 20,
            amplitude: 0,
            noiseAmplitude: 15,
            seed: 7
        )
        XCTAssertEqual(processor.assessQuality(samples: noise, sampleRate: 30), .noisy)
    }

    func testDownsampleReducesLongSignalsToTheRequestedCount() {
        let samples = SyntheticPPG.samples(bpm: 60, sampleRate: 30, duration: 20)
        let downsampled = processor.downsample(samples: samples, targetCount: 100)
        XCTAssertEqual(downsampled.count, 100)
        XCTAssertEqual(downsampled.first ?? -1, samples.first?.value ?? -2, accuracy: 0.0001)

        let short = processor.downsample(samples: Array(samples.prefix(10)), targetCount: 100)
        XCTAssertEqual(short.count, 10)
    }

    func testFilteredDisplayAndCleanedSignalKeepTimestamps() {
        let samples = SyntheticPPG.samples(bpm: 60, sampleRate: 30, duration: 12)
        let display = processor.filteredForDisplay(samples: samples, sampleRate: 30, windowSeconds: 6)
        XCTAssertFalse(display.isEmpty)
        XCTAssertEqual(display.last?.timestamp ?? -1, samples.last?.timestamp ?? -2, accuracy: 0.0001)
        XCTAssertLessThanOrEqual(display.count, samples.count)

        let cleaned = processor.cleanedSignal(samples: samples, sampleRate: 30)
        XCTAssertEqual(cleaned.count, samples.count)
        XCTAssertEqual(cleaned.first?.timestamp ?? -1, samples.first?.timestamp ?? -2, accuracy: 0.0001)
        XCTAssertTrue(processor.cleanedSignal(samples: [], sampleRate: 30).isEmpty)
        XCTAssertTrue(processor.filteredForDisplay(samples: [], sampleRate: 30).isEmpty)
    }

    private func assertBaseline(
        samples: [PPGSample],
        referenceBPM: Double,
        sampleRate: Double,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let estimate = processor.calculateBPM(from: samples, sampleRate: sampleRate)
        let tolerance = SyntheticPPG.oneSampleTolerance(bpm: referenceBPM, sampleRate: sampleRate) + 0.5
        XCTAssertNotNil(
            estimate,
            "No BPM for a \(referenceBPM) BPM synthetic signal at \(sampleRate) Hz",
            file: file,
            line: line
        )
        guard let estimate else { return }
        XCTAssertEqual(
            Double(estimate),
            referenceBPM,
            accuracy: tolerance,
            "Estimate \(estimate) BPM is outside the one-sample tolerance \(tolerance) for \(referenceBPM) BPM at \(sampleRate) Hz",
            file: file,
            line: line
        )
    }
}
