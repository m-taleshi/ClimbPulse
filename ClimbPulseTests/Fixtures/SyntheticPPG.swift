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

    /// Brightness of a fingertip with a more lifelike pulse: a dip per heartbeat, a smaller second
    /// dip, beats that are not evenly spaced, slow breathing drift, and camera noise.
    /// - Returns: The samples, and the true mean rate of the beats in them.
    static func pulse(
        bpm: Double,
        duration: Double = 30,
        secondWave: Double = 0.4,
        noise: Double = 0.1,
        beatVariation: Double = 0.04,
        seed: UInt64 = 1
    ) -> (samples: [PPGSample], bpm: Double) {
        var generator = SeededGenerator(state: seed)
        var beats = [-60 / bpm]
        while beats[beats.count - 1] < duration + 3 {
            beats.append(beats[beats.count - 1] + 60 / bpm * (1 + beatVariation * generator.nextSignedUnit()))
        }
        let samples = brightness(of: beats, duration: duration, secondWave: secondWave, noise: noise, generator: &generator)
        let inside = beats.filter { $0 >= 0 && $0 < duration }
        return (samples, 60 * Double(inside.count - 1) / (inside[inside.count - 1] - inside[0]))
    }

    /// The same after an activity: the heart rate falls, at first quickly.
    /// - Returns: The samples, and the times of the beats in them.
    static func slowingPulse(
        from first: Double, to last: Double, duration: Double, seed: UInt64 = 1
    ) -> (samples: [PPGSample], beats: [Double]) {
        var generator = SeededGenerator(state: seed)
        var beats = [-60 / first]
        while let beat = beats.last, beat < duration + 3 {
            let bpm = last + (first - last) * exp(-max(beat, 0) / 36)
            beats.append(beat + 60 / bpm * (1 + 0.03 * generator.nextSignedUnit()))
        }
        let samples = brightness(of: beats, duration: duration, secondWave: 0.4, noise: 0.1, generator: &generator)
        return (samples, beats)
    }

    private static func brightness(
        of beats: [Double], duration: Double, secondWave: Double, noise: Double, generator: inout SeededGenerator
    ) -> [PPGSample] {
        var first = 0
        return (0..<Int(duration * 30)).map { index in
            let time = Double(index) / 30
            var blood = 0.3 * sin(2 * .pi * 0.25 * time) + noise * generator.nextSignedUnit()
            while beats[first] <= time - 3 { first += 1 }
            for (beat, next) in zip(beats[first...], beats[(first + 1)...]).prefix(while: { $0.0 < time + 3 }) {
                // Pulses get narrower as beats get closer, by about the square root.
                let scale = (next - beat).squareRoot()
                blood += exp(-pow((time - beat - 0.18 * scale) / (0.15 * scale), 2))
                blood += secondWave * exp(-pow((time - beat - 0.52 * scale) / (0.16 * scale), 2))
            }
            return PPGSample(timestamp: time, value: 100 - 4 * blood)
        }
    }

    /// A lifelike pulse on a brightness that wanders, as when the pressure of the finger changes.
    /// - Returns: The samples, and the true mean rate of the beats in them.
    static func noisyPulse(
        bpm: Double,
        wander: Double,
        noise: Double = 0.5,
        duration: Double = 30,
        seed: UInt64
    ) -> (samples: [PPGSample], bpm: Double) {
        let clean = pulse(bpm: bpm, duration: duration, noise: noise, seed: seed)
        let level = scene(wander: wander, noise: 0, duration: duration, seed: seed + 1000)
        let samples = zip(clean.samples, level).map { PPGSample(timestamp: $0.timestamp, value: $0.value + $1.value - 100) }
        return (samples, clean.bpm)
    }

    /// 30 seconds of a finger that moves irregularly and has no pulse: swings that come and go,
    /// about `rate` times a minute.
    static func movement(rate: Double, seed: UInt64) -> [PPGSample] {
        // Noise that makes a damped spring swing. It gets ten seconds to start.
        let damping = exp(-0.6 * .pi / 30)
        var (last, beforeLast) = (0.0, 0.0)
        return scene(wander: 0, noise: 1, duration: 40, seed: seed).map { sample in
            let push = sample.value - 100
            let swing = push + 2 * damping * cos(2 * .pi * rate / 60 / 30) * last - damping * damping * beforeLast
            (last, beforeLast) = (swing, last)
            return PPGSample(timestamp: sample.timestamp, value: 100 + swing)
        }.suffix(900)
    }

    /// A camera without a finger: brightness that wanders, or plain noise when `wander` is 0.
    static func scene(wander: Double, noise: Double, duration: Double, seed: UInt64) -> [PPGSample] {
        var generator = SeededGenerator(state: seed)
        var level = 100.0
        return (0..<Int(duration * 30)).map { index in
            level += wander * generator.nextSignedUnit()
            return PPGSample(timestamp: Double(index) / 30, value: level + noise * generator.nextSignedUnit())
        }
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
