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
<<<<<<< HEAD

        let rates = try XCTUnwrap(measurement.heartRates)
        XCTAssertEqual(rates.count, 30, accuracy: 1, "One value per second")
        for rate in rates { XCTAssertEqual(try XCTUnwrap(rate), 72, accuracy: 1) }
=======
>>>>>>> origin/main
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

    private func add(seconds: Double, color: (Double) -> (red: Double, green: Double)) {
        for _ in 0..<Int((seconds * 30).rounded()) {
            let (red, green) = color(clock)
            recorder.add(.init(timestamp: clock, red: red, green: green))
            clock += 1.0 / 30
        }
    }
}
