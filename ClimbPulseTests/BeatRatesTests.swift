//
//  BeatRatesTests.swift
//  ClimbPulseTests
//
//  The single beats behind the violin plots, from computed pulses. They are not recordings of a person.
//

import XCTest
@testable import ClimbPulse

final class BeatRatesTests: XCTestCase {
    /// They get longer and shorter by 6%, as with breathing.
    private func intervals(bpm: Double, count: Int) -> [Double] {
        (0..<count).map { 60 / bpm * (1 + 0.06 * sin(Double($0) * 0.9)) }
    }
    
    /// A saved pulse: 15 points per second. Each beat rises fast and has a second, smaller wave.
    private func pulse(_ intervals: [Double], secondWave: Double = 0.35, without missing: Int? = nil) -> (values: [Double], duration: Double) {
        var beats = [0.4]
        for interval in intervals { beats.append(beats[beats.count - 1] + interval) }
        let shapes = zip(beats, intervals + [intervals.last ?? 1]).enumerated().filter { $0.offset != missing }.map(\.element)
        let duration = beats[beats.count - 1] + 0.4
        let values = (0...Int(duration * 15)).map { index -> Double in
            let time = Double(index) / 15
            return shapes.reduce(0) { sum, shape in
                let (beat, interval) = shape
                let width = interval.squareRoot()
                return sum + exp(-pow((time - beat) / (0.13 * width), 2))
                    + secondWave * exp(-pow((time - beat - 0.36 * width) / (0.15 * width), 2))
            }
        }
        return (values, Double(values.count - 1) / 15)
    }
    
    /// The saved points are 67 milliseconds apart. docs/PPG_VALIDATION.md has the errors with noise.
    func testEveryBeatIsTimedWithinHalfAPoint() {
        for (bpm, limit) in [(48.0, 0.016), (60, 0.016), (90, 0.016), (130, 0.016), (150, 0.03), (185, 0.03)] {
            let truth = intervals(bpm: bpm, count: 40)
            let (values, duration) = pulse(truth)
            let beats = BeatRates(values: values, duration: duration, bpm: Int(bpm))
            XCTAssertEqual(beats.rates.count, truth.count, "At \(bpm) BPM")
            XCTAssertEqual(beats.unclear, 0)
            XCTAssertTrue(beats.areClear)
            for (rate, interval) in zip(beats.rates, truth) {
                XCTAssertEqual(60 / rate, interval, accuracy: limit, "At \(bpm) BPM")
            }
        }
    }
    
    func testALargeSecondWaveIsNoBeat() {
        let truth = intervals(bpm: 58, count: 30)
        let (values, duration) = pulse(truth, secondWave: 0.6)
        XCTAssertEqual(BeatRates(values: values, duration: duration, bpm: 58).rates.count, truth.count)
    }
    
    /// After exercise the heart slows down by a lot. The rate of each second tells what to look for.
    func testAFallingHeartRateIsFollowed() {
        var truth: [Double] = []
        while truth.reduce(0, +) < 60 { truth.append(60 / (165 - truth.reduce(0, +))) }
        let (values, duration) = pulse(truth)
        let live = (0...Int(duration)).map { second -> Double? in second < 5 ? nil : 165 - Double(second) + 5 }
        let beats = BeatRates(values: values, duration: duration, bpm: 135, heartRates: live)
        XCTAssertEqual(beats.rates.count, truth.count)
        XCTAssertEqual(beats.rates.prefix(10).reduce(0, +) / 10, 163, accuracy: 3)
        XCTAssertEqual(beats.rates.suffix(10).reduce(0, +) / 10, 107, accuracy: 3)
    }
    
    func testAMissedBeatIsLeftOutAndCounted() {
        let truth = intervals(bpm: 72, count: 40)
        let (values, duration) = pulse(truth, without: 20)
        let beats = BeatRates(values: values, duration: duration, bpm: 72)
        XCTAssertEqual(beats.rates.count, truth.count - 2)
        XCTAssertEqual(beats.unclear, 1, "The two intervals around it look like a long one")
        XCTAssertGreaterThan(beats.rates.min() ?? 0, 60, "It is not shown as a slow beat")
        XCTAssertTrue(beats.areClear)
    }
    
    func testAShortRecordingHasTooFewBeatsToShow() {
        let (values, duration) = pulse(intervals(bpm: 42, count: 7))
        let beats = BeatRates(values: values, duration: duration, bpm: 42)
        XCTAssertTrue(beats.areFew)
        XCTAssertFalse(beats.areClear)
        XCTAssertFalse(BeatRates(values: [], duration: 10, bpm: 42).areFew, "Nothing was found, so the length is not the reason")
    }
    
    func testNoiseIsNotShownAsBeats() {
        var generator = SeededGenerator(state: 3)
        let noise = (0..<450).map { _ in generator.nextSignedUnit() }
        XCTAssertFalse(BeatRates(values: noise, duration: 30, bpm: 80).areClear)
    }
    
    func testRecordingsWithoutBeats() {
        // Early versions of the app saved 100 points, whatever the length of the recording.
        let old = (0..<100).map { sin(Double($0)) }
        for beats in [
            BeatRates(values: old, duration: 31, bpm: 70), BeatRates(values: [], duration: 30, bpm: 70),
            BeatRates(values: Array(repeating: 0, count: 450), duration: 30, bpm: 70),
            BeatRates(values: old, duration: 0, bpm: 70), BeatRates(values: old, duration: 5, bpm: 0)
        ] {
            XCTAssertTrue(beats.rates.isEmpty)
            XCTAssertFalse(beats.areClear)
        }
    }
    
    // MARK: - Violin
    
    func testAViolinIsWidestWhereMostValuesAre() throws {
        let values = [58.0, 59, 60, 60, 60.5, 61, 61, 62, 63, 75]
        let violin = Violin(values, smallestBandwidth: 1)
        XCTAssertEqual(violin.edges.map(\.width).max(), 1)
        let widest = try XCTUnwrap(violin.edges.max { $0.width < $1.width })
        XCTAssertEqual(widest.value, 60.6, accuracy: 0.6)
        XCTAssertLessThan(try XCTUnwrap(violin.edges.first).value, 58)
        XCTAssertGreaterThan(try XCTUnwrap(violin.edges.last).value, 75)
        XCTAssertLessThan(try XCTUnwrap(violin.edges.last).width, 0.05, "It closes at the end")
    }
    
    func testEveryValueHasADotInsideTheViolin() throws {
        let values = (0..<200).map { 100 + 12 * sin(Double($0) * 1.7) }
        let violin = Violin(values, smallestBandwidth: 1)
        XCTAssertEqual(violin.dots.map(\.value), values.sorted())
        for dot in violin.dots {
            let edge = try XCTUnwrap(violin.edges.min { abs($0.value - dot.value) < abs($1.value - dot.value) })
            XCTAssertLessThan(abs(dot.offset), edge.width + 0.03)
        }
        XCTAssertLessThan(violin.dots.map(\.offset).min() ?? 0, -0.5)
        XCTAssertGreaterThan(violin.dots.map(\.offset).max() ?? 0, 0.5)
    }
    
    func testValuesThatAreAllAlikeStillHaveAShape() {
        let violin = Violin([60, 60, 60], smallestBandwidth: 1)
        XCTAssertEqual((violin.edges.last?.value ?? 0) - (violin.edges.first?.value ?? 0), 4.4, accuracy: 0.001)
        XCTAssertTrue(Violin([], smallestBandwidth: 1).edges.isEmpty)
    }
}
