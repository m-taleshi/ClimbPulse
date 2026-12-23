//
//  PulseRecorderTests.swift
//  ClimbPulseTests
//
//  The rules of a recording, on synthetic camera frames.
//

import XCTest
@testable import ClimbPulse

@MainActor
final class PulseRecorderTests: XCTestCase {
    private var recorder = PulseRecorder(userId: "test")
    /// Camera timestamps do not start at zero.
    private var clock = 5_000.0

    override func setUp() async throws {
        recorder = PulseRecorder(userId: "test")
        clock = 5_000
    }

    func testAPulseIsMeasuredForThirtySeconds() throws {
        addPulse(bpm: 72, seconds: 2)
        XCTAssertEqual(recorder.phase, .findingPulse)
        XCTAssertEqual(recorder.secondsLeft, 30)

        addPulse(bpm: 72, seconds: 6)
        XCTAssertEqual(recorder.phase, .measuring)
        XCTAssertEqual(try XCTUnwrap(recorder.liveReading).bpm, 72, accuracy: 1)
        XCTAssertFalse(recorder.waveform.isEmpty)

        addPulse(bpm: 72, seconds: 40)
        let measurement = try XCTUnwrap(finishedMeasurement)
        XCTAssertEqual(measurement.bpm, 72)
        XCTAssertEqual(measurement.quality, .good)
        XCTAssertEqual(measurement.duration, 30, accuracy: 0.05)
        XCTAssertEqual(measurement.sampleRate, 30, accuracy: 0.1)
        XCTAssertEqual(measurement.ppgData.count, 450, accuracy: 2)
        XCTAssertEqual(measurement.userId, "test")

        let rates = try XCTUnwrap(measurement.heartRates)
        XCTAssertEqual(rates.count, 30, accuracy: 1, "One value per second")
        for rate in rates { XCTAssertEqual(try XCTUnwrap(rate), 72, accuracy: 1) }
    }

    func testTheCountdownFollowsTheFrames() {
        addPulse(bpm: 72, seconds: 8)
        let left = recorder.secondsLeft
        addPulse(bpm: 72, seconds: 10)
        XCTAssertEqual(recorder.secondsLeft, left - 10)
        XCTAssertEqual(recorder.elapsed, Double(30 - left) + 10, accuracy: 1)
    }

    func testNoFingerNeverStartsTheCountdown() {
        addScene(seconds: 40)
        XCTAssertEqual(recorder.phase, .waitingForFinger)
        addScene(seconds: 10)
        XCTAssertEqual(recorder.phase, .failed(.noFinger))
    }

    func testALateFingerStillGetsTheFullTime() {
        addScene(seconds: 40)
        addPulse(bpm: 72, seconds: 8)
        XCTAssertEqual(recorder.phase, .measuring)
    }

    func testAFingerWithoutAPulseGivesUp() {
        for frame in SyntheticPPG.scene(wander: 0, noise: 3, duration: 50, seed: 1) {
            recorder.add(.init(timestamp: clock + frame.timestamp, red: 150, green: frame.value / 5))
            XCTAssertNotEqual(recorder.phase, .measuring)
        }
        XCTAssertEqual(recorder.phase, .failed(.noPulse))
    }

    func testANoisyFastPulseAfterAnActivity() throws {
        recorder = PulseRecorder(userId: "test", stage: .after)
        // The finger is lifted once. The recording still knows that it comes after an activity.
        addPulse(bpm: 72, seconds: 3)
        addScene(seconds: 1)
        XCTAssertEqual(recorder.stage, .after)

        let pulse = SyntheticPPG.noisyPulse(bpm: 150, wander: 0.8, duration: 60, seed: 3)
        for sample in pulse.samples {
            recorder.add(.init(timestamp: clock + sample.timestamp, red: 50 + sample.value, green: 5))
        }
        let measurement = try XCTUnwrap(finishedMeasurement)
        XCTAssertEqual(Double(measurement.bpm), pulse.bpm, accuracy: 5)
        XCTAssertEqual(measurement.quality, .noisy)
        XCTAssertEqual(measurement.duration, 30, accuracy: 0.05)
        XCTAssertGreaterThan(try XCTUnwrap(recorder.waveform.map(\.value).max()), 0, "The live wave shows the light with the pulse")
        XCTAssertGreaterThan(try XCTUnwrap(measurement.ppgData.max()), 0, "The saved wave too")
    }

    /// After an activity, the settings for a fast pulse come first. They fit this one better.
    func testTheStageChoosesTheSettings() throws {
        let pulse = SyntheticPPG.noisyPulse(bpm: 150, wander: 0.6, duration: 50, seed: 2)
        let saved = try [ActivityTest.Stage.after, .before, nil].map { stage in
            recorder = PulseRecorder(userId: "test", stage: stage)
            for sample in pulse.samples {
                recorder.add(.init(timestamp: clock + sample.timestamp, red: 50 + sample.value, green: 5))
            }
            return try XCTUnwrap(finishedMeasurement).bpm
        }
        XCTAssertEqual(saved, [150, 145, 145])
    }

    func testLiftingTheFingerStartsOver() throws {
        addPulse(bpm: 100, seconds: 20)
        XCTAssertEqual(recorder.phase, .measuring)
        addScene(seconds: 1)
        XCTAssertEqual(recorder.phase, .waitingForFinger)
        XCTAssertEqual(recorder.secondsLeft, 30)
        XCTAssertNil(recorder.liveReading)

        // Nothing from the first attempt is left in the result.
        addPulse(bpm: 60, seconds: 40)
        let measurement = try XCTUnwrap(finishedMeasurement)
        XCTAssertEqual(measurement.bpm, 60)
        XCTAssertEqual(measurement.duration, 30, accuracy: 0.05)
    }

    func testTheChosenTimeCountsAlsoAfterLiftingTheFinger() throws {
        recorder = PulseRecorder(userId: "test", duration: RecordingLength.oneMinute.seconds)
        addPulse(bpm: 72, seconds: 20)
        addScene(seconds: 1)
        XCTAssertEqual(recorder.secondsLeft, 60)
        addPulse(bpm: 72, seconds: 70)
        let measurement = try XCTUnwrap(finishedMeasurement)
        XCTAssertEqual(measurement.duration, 60, accuracy: 0.05)
        XCTAssertEqual(try XCTUnwrap(measurement.heartRates).count, 60, accuracy: 1)
        XCTAssertEqual(measurement.bpm, 72)
        XCTAssertEqual(measurement.quality, .good)
    }

    /// Read in one piece, this recording gives 5 BPM less.
    func testALongRecordingOfAHeartThatSlowsDown() throws {
        recorder = PulseRecorder(userId: "test", duration: RecordingLength.threeMinutes.seconds)
        let (samples, beats) = SyntheticPPG.slowingPulse(from: 160, to: 95, duration: 200)
        var start: TimeInterval?
        for sample in samples {
            recorder.add(.init(timestamp: sample.timestamp, red: 150, green: sample.value / 5))
            if start == nil, recorder.phase == .measuring { start = sample.timestamp }
        }
        let measurement = try XCTUnwrap(finishedMeasurement)
        func rate(from begin: Double, for seconds: Double) throws -> Double {
            let inside = beats.filter { $0 >= begin && $0 < begin + seconds }
            return 60 * Double(inside.count - 1) / (try XCTUnwrap(inside.last) - inside[0])
        }
        XCTAssertEqual(Double(measurement.bpm), try rate(from: XCTUnwrap(start), for: 180), accuracy: 1)
        XCTAssertEqual(Double(measurement.bpmAtStart), try rate(from: XCTUnwrap(start), for: 30), accuracy: 2)
        XCTAssertEqual(Double(try XCTUnwrap(measurement.startBPM)), try rate(from: XCTUnwrap(start), for: 30), accuracy: 2)
        XCTAssertEqual(measurement.quality, .good)
    }

    /// Green loses the pulse in the second half and red keeps it. The saved signal is then the red one,
    /// so that its beats can be shown.
    func testTheSavedSignalHasTheLightWithClearBeats() throws {
        recorder = PulseRecorder(userId: "test", duration: RecordingLength.oneMinute.seconds)
        let pulse = SyntheticPPG.pulse(bpm: 72, duration: 80, noise: 0.1)
        let noise = SyntheticPPG.scene(wander: 0, noise: 1, duration: 80, seed: 2)
        for (sample, other) in zip(pulse.samples, noise) {
            let green = sample.timestamp < 36 ? sample.value : other.value
            recorder.add(.init(timestamp: sample.timestamp, red: 50 + sample.value, green: green / 5))
        }
        let measurement = try XCTUnwrap(finishedMeasurement)
        XCTAssertEqual(measurement.bpm, 72)
        XCTAssertEqual(measurement.quality, .good)
        let beats = BeatRates(values: measurement.ppgData, duration: 60, bpm: 72, heartRates: measurement.heartRates ?? [])
        XCTAssertTrue(beats.areClear)
    }

    func testALongRecordingNeedsAPulseInHalfOfIt() throws {
        recorder = PulseRecorder(userId: "test", duration: RecordingLength.twoMinutes.seconds)
        addPulse(bpm: 72, seconds: 70)
        addNoise(seconds: 70)
        let measurement = try XCTUnwrap(finishedMeasurement)
        XCTAssertEqual(measurement.bpm, 72, accuracy: 1)
        XCTAssertEqual(measurement.quality, .noisy)

        recorder = PulseRecorder(userId: "test", duration: RecordingLength.twoMinutes.seconds)
        addPulse(bpm: 72, seconds: 36)
        addNoise(seconds: 100)
        XCTAssertEqual(recorder.phase, .failed(.noPulse))
    }

    func testAShortFlickerDoesNotStartOver() throws {
        addPulse(bpm: 72, seconds: 15)
        addScene(seconds: 0.3)
        addPulse(bpm: 72, seconds: 30)
        XCTAssertEqual(try XCTUnwrap(finishedMeasurement).bpm, 72, accuracy: 1)
        XCTAssertLessThan(clock, 5_046, "The countdown must not have started again")
    }

    func testAPauseInTheFramesStartsOver() throws {
        addPulse(bpm: 100, seconds: 20)
        clock += 60
        addPulse(bpm: 60, seconds: 1)
        XCTAssertEqual(recorder.phase, .findingPulse)
        addPulse(bpm: 60, seconds: 40)
        XCTAssertEqual(try XCTUnwrap(finishedMeasurement).bpm, 60)
    }

    func testAJumpInTheTimestampsIsNotTakenForWaiting() {
        addScene(seconds: 1)
        clock += 100
        addScene(seconds: 1)
        XCTAssertEqual(recorder.phase, .waitingForFinger)
        clock -= 100
        addScene(seconds: 1)
        XCTAssertEqual(recorder.phase, .waitingForFinger)
    }

    func testFinishingEarlyNeedsTenMeasuredSeconds() throws {
        addPulse(bpm: 72, seconds: 8)
        XCTAssertFalse(recorder.canFinishEarly)
        addPulse(bpm: 72, seconds: 10)
        XCTAssertTrue(recorder.canFinishEarly)
        recorder.finish()

        let measurement = try XCTUnwrap(finishedMeasurement)
        XCTAssertEqual(measurement.bpm, 72)
        XCTAssertGreaterThan(measurement.duration, 10)
        XCTAssertLessThan(measurement.duration, 18)
    }

    func testNothingIsMeasuredBeforeAPulseIsFound() {
        recorder.finish()
        XCTAssertEqual(recorder.phase, .waitingForFinger)
        addPulse(bpm: 72, seconds: 2)
        recorder.finish()
        XCTAssertEqual(recorder.phase, .findingPulse)
    }

    func testAProblemEndsTheRecording() {
        addPulse(bpm: 72, seconds: 10)
        recorder.fail(.interrupted)
        addPulse(bpm: 72, seconds: 40)
        XCTAssertEqual(recorder.phase, .failed(.interrupted))
        XCTAssertTrue(recorder.isOver)
    }

    // MARK: - Helpers

    private var finishedMeasurement: ClimbPulse.Measurement? {
        guard case .finished(let measurement) = recorder.phase else { return nil }
        return measurement
    }

    /// A lit fingertip: much red, little green, and a pulse in the green.
    private func addPulse(bpm: Double, seconds: Double) {
        add(seconds: seconds) { time in (150, 20 - sin(2 * .pi * bpm / 60 * time)) }
    }

    /// A gray surface instead of a finger.
    private func addScene(seconds: Double) {
        add(seconds: seconds) { _ in (98, 95) }
    }

    /// The finger is there, and its light says nothing about the pulse.
    private func addNoise(seconds: Double) {
        var generator = SeededGenerator(state: 3)
        add(seconds: seconds) { _ in (150, 20 + generator.nextSignedUnit()) }
    }

    private func add(seconds: Double, color: (Double) -> (red: Double, green: Double)) {
        for _ in 0..<Int((seconds * 30).rounded()) {
            let (red, green) = color(clock)
            recorder.add(.init(timestamp: clock, red: red, green: green))
            clock += 1.0 / 30
        }
    }
}
