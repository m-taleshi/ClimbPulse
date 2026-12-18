//
//  SyntheticPPG.swift
//  ClimbPulseTests
//
//  Deterministic synthetic fingertip-like signals for regression tests.
//  These are not camera recordings and are not a claim of clinical accuracy.
//

import Foundation
@testable import ClimbPulse

enum SyntheticPPG {
    static func samples(
        bpm: Double,
        sampleRate: Double,
        duration: Double,
        amplitude: Double = 20,
        baseline: Double = 128,
        driftPerSecond: Double = 0,
        noiseAmplitude: Double = 0,
        seed: UInt64 = 1,
        spikeEvery: Int? = nil,
        spikeAmplitude: Double = 80,
        clip: ClosedRange<Double>? = nil,
        dropEvery: Int? = nil,
        timestampScale: Double = 1
    ) -> [PPGSample] {
        guard sampleRate > 0, duration > 0 else { return [] }

        let count = Int((duration * sampleRate).rounded(.down))
        var generator = SeededGenerator(state: seed == 0 ? 1 : seed)
        var output: [PPGSample] = []
        output.reserveCapacity(count)

        for index in 0..<count {
            if let dropEvery, dropEvery > 1, index != 0, index.isMultiple(of: dropEvery) {
                continue
            }

            let time = Double(index) / sampleRate
            var value = baseline
                + (driftPerSecond * time)
                + (amplitude * sin(2 * Double.pi * (bpm / 60.0) * time))

            if noiseAmplitude > 0 {
                value += noiseAmplitude * generator.nextSignedUnit()
            }
            if let spikeEvery, spikeEvery > 0, index != 0, index.isMultiple(of: spikeEvery) {
                value += spikeAmplitude
            }
            if let clip {
                value = min(max(value, clip.lowerBound), clip.upperBound)
            }

            output.append(PPGSample(timestamp: time * timestampScale, value: value))
        }

        return output
    }

    /// One-sample uncertainty of a peak-interval BPM estimate, in BPM.
    /// At sample rate `fs`, moving one peak by one sample changes the interval by `1/fs` seconds.
    static func oneSampleTolerance(bpm: Double, sampleRate: Double) -> Double {
        guard sampleRate > 0 else { return .infinity }
        return (bpm * bpm) / (60.0 * sampleRate)
    }
}

/// SplitMix64. The same seed always produces the same noise sequence.
struct SeededGenerator {
    var state: UInt64

    mutating func nextSignedUnit() -> Double {
        state = state &+ 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        z = z ^ (z >> 31)
        let unit = Double(z >> 11) / Double(1 << 53)
        return (unit * 2) - 1
    }
}
