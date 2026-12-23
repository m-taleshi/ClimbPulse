//
//  StairTestMethodTests.swift
//  ClimbPulseTests
//
//  The stair-test method and its filter give the same results as the original code in Python.
//  The expected values come from there, for the same computed signals.
//

import XCTest
@testable import ClimbPulse

@MainActor
final class StairTestMethodTests: XCTestCase {
    private let method = StairTestMethod()

    private typealias Expected = (bpm: Double, similarity: Double)

    func testSameResultsAsTheOriginal() throws {
        let cases: [(bpm: Double, wander: Double, noise: Double, seed: UInt64, before: Expected, after: Expected)] = [
            (64, 0.8, 0.4, 1, (64, 0.648420), (126.315789, 0.468522)),
            (95, 1.2, 0.5, 2, (96.774194, 0.589829), (95.238095, 0.619281)),
            (128, 1.5, 0.5, 3, (122.448980, 0.509579), (129.032258, 0.512735)),
            (162, 1.5, 0.5, 4, (78.947368, 0.388724), (161.073826, 0.496145))
        ]
        for test in cases {
            let signal = SyntheticPPG.noisyPulse(bpm: test.bpm, wander: test.wander, noise: test.noise, seed: test.seed)
            let brightness = signal.samples.map(\.value)
            for (settings, expected) in [(StairTestMethod.Settings.before, test.before), (.after, test.after)] {
                let estimate = try XCTUnwrap(method.estimate(from: brightness, with: settings))
                XCTAssertEqual(estimate.bpm, expected.bpm, accuracy: 1e-5, "\(test.bpm) BPM")
                XCTAssertEqual(estimate.similarity, expected.similarity, accuracy: 1e-5, "\(test.bpm) BPM")
            }
        }
    }

    func testSameResultForTenSeconds() throws {
        let signal = SyntheticPPG.noisyPulse(bpm: 150, wander: 1, duration: 10, seed: 5)
        let brightness = signal.samples.map(\.value)
        XCTAssertEqual(try XCTUnwrap(method.estimate(from: brightness, with: .before)).bpm, 133.333333, accuracy: 1e-5)
        XCTAssertEqual(try XCTUnwrap(method.estimate(from: brightness, with: .after)).bpm, 144.578313, accuracy: 1e-5)
    }

    func testNoHeartRateWithoutASignal() {
        XCTAssertNil(method.estimate(from: [], with: .before))
        XCTAssertNil(method.estimate(from: Array(repeating: 150, count: 900), with: .before), "Flat")
        XCTAssertNil(method.estimate(from: SyntheticPPG.pulse(bpm: 72, duration: 3).samples.map(\.value), with: .before), "Shorter than a window")
    }

    func testSameFilterAsSciPy() {
        let noise = SyntheticPPG.scene(wander: 0, noise: 20, duration: 5, seed: 7).map(\.value)
        let positions = [0, 1, 40, 75, 149]
        let cases: [(filter: ButterworthFilter, expected: [Double])] = [
            (.init(band: 0.9...2.5, order: 4, sampleRate: 30), [0.071378126, 4.684114661, -3.833863575, 3.764205846, -0.533200702]),
            (.init(band: 1.2...3.5, order: 2, sampleRate: 30), [0.901654568, 4.905034352, -3.164028101, 7.165037429, -0.050361859])
        ]
        for test in cases {
            let filtered = test.filter(noise)
            XCTAssertEqual(filtered.count, noise.count)
            for (position, expected) in zip(positions, test.expected) {
                XCTAssertEqual(filtered[position], expected, accuracy: 1e-8)
            }
        }
    }
}
