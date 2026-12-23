//
//  NoiseTableTests.swift
//  ClimbPulseTests
//
//  Prints the table of noisy signals in docs/PPG_VALIDATION.md. It reads thousands of them, so it
//  only runs with scripts/test.sh noise. All signals are computed.
//

import XCTest
@testable import ClimbPulse

@MainActor
final class NoiseTableTests: XCTestCase {
    /// The samples, and the true heart rate if there is a pulse.
    private typealias Signal = (samples: [PPGSample], bpm: Double?)

    /// The settings that a test tries first for its Before, and for its After.
    private let before = [StairTestMethod.Settings.before, .after]
    private let after = [StairTestMethod.Settings.after, .before]

    func testNoiseTable() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["NOISE_TABLE"] != nil, "Runs with scripts/test.sh noise")

        print("| Computed signals | Method | BPM shown | Mean absolute error | More than 10 BPM off |")
        print("| --- | --- | --- | --- | --- |")
        printRows("pulses of 60 to 125 BPM", pulses(60...125), trying: before)
        printRows("pulses of 130 to 195 BPM", pulses(130...195), trying: after)
        printRows("signals of noise", noise(), trying: after)
        printRows("irregular movements, 60 to 100 swings a minute", movements(60...100), trying: before)
        printRows("irregular movements, 110 to 180 swings a minute", movements(110...180), trying: after)
    }

    // MARK: - Signals

    private func pulses(_ rates: ClosedRange<Int>) -> [Signal] {
        stride(from: rates.lowerBound, through: rates.upperBound, by: 5).flatMap { rate in
            [0.4, 0.8, 1.2, 1.6].flatMap { wander in
                (1...20 as ClosedRange<UInt64>).map { seed -> Signal in
                    let pulse = SyntheticPPG.noisyPulse(bpm: Double(rate), wander: wander, seed: seed)
                    return (pulse.samples, pulse.bpm)
                }
            }
        }
    }

    private func noise() -> [Signal] {
        [(wander: 0.0, noise: 20.0), (1, 5), (3, 1)].flatMap { wander, noise in
            [10.0, 30].flatMap { duration in
                (1...100 as ClosedRange<UInt64>).map { seed -> Signal in
                    (SyntheticPPG.scene(wander: wander, noise: noise, duration: duration, seed: seed), nil)
                }
            }
        }
    }

    private func movements(_ rates: ClosedRange<Int>) -> [Signal] {
        stride(from: rates.lowerBound, through: rates.upperBound, by: 10).flatMap { rate in
            (1...50 as ClosedRange<UInt64>).map { seed -> Signal in
                (SyntheticPPG.movement(rate: Double(rate), seed: seed), nil)
            }
        }
    }

    // MARK: - Table

    private func printRows(_ name: String, _ signals: [Signal], trying settings: [StairTestMethod.Settings]) {
        let counted = signals.map { PPGProcessor().reading(of: $0.samples)?.bpm }
        let read = signals.map { signal in
            let frames = signal.samples.map { PulseRecorder.Frame(timestamp: $0.timestamp, red: $0.value, green: 0) }
            return PulseReader().reading(of: frames, trying: settings)?.bpm
        }
        for (method, results) in [("Beat count only", counted), ("With the stair-test method", read)] {
            let shown = results.filter { $0 != nil }.count
            print("| \(signals.count) \(name) | \(method) | \(shown) | \(errors(of: results, for: signals)) |")
        }
    }

    /// The last two columns. They stay empty without a pulse.
    private func errors(of results: [Double?], for signals: [Signal]) -> String {
        let errors = zip(results, signals).compactMap { result, signal -> Double? in
            guard let result, let bpm = signal.bpm else { return nil }
            return abs(result - bpm)
        }
        guard !errors.isEmpty else { return "|" }
        let mean = errors.reduce(0, +) / Double(errors.count)
        return "\(String(format: "%.2f", mean)) BPM | \(errors.filter { $0 > 10 }.count)"
    }
}
