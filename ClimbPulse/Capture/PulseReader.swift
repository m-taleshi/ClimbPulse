//
//  PulseReader.swift
//  ClimbPulse
//
//  The heart rate in the light that came through a fingertip. In a clear signal it counts every
//  beat. A noisy one is read with the stair-test method, and the result has to pass a check.
//  docs/PPG_VALIDATION.md explains every step and constant.
//

import Foundation

nonisolated struct PulseReader: Sendable {
    
    struct Reading: Equatable, Sendable {
        /// Beats per minute, not rounded.
        let bpm: Double
        let quality: SignalQuality
        /// The light in which the pulse was found.
        let light: Light
    }
    
    // MARK: - Configuration
    
    /// In a short recording, the count can find only every second beat. The brightness then swings
    /// at least this many times as strongly at twice the counted rate.
    private let halfRateLimit = 2.0
    /// A short signal repeats itself by chance more often than a long one. So the similarity must
    /// reach this number divided by the square root of the seconds.
    private let similarityFactor = 1.9
    /// At a third of the heart rate there can be fast breathing. It may swing up to this many times
    /// as strongly as the pulse.
    private let breathingLimit = 3.0
    /// A heart rate is never quite the same. The strength covers everything within this share of it.
    private let strengthRange = 0.08
    
    private let processor = PPGProcessor()
    private let method = StairTestMethod()
    
    // MARK: - Public Methods
    
    /// The heart rate, or nil without a pulse.
    /// - Parameters:
    ///   - settings: Of the stair-test method. The most likely ones first.
    ///   - lastSeconds: Use only the end of the recording. The default uses all of it.
    func reading(
        of frames: [PulseRecorder.Frame],
        trying settings: [StairTestMethod.Settings],
        lastSeconds: Double = .infinity
    ) -> Reading? {
        var noisyCount: Reading?
        for light in [Light.green, .red] {
            guard let count = beatCount(of: frames, in: light, lastSeconds: lastSeconds) else { continue }
            if count.quality == .good { return count }
            noisyCount = noisyCount ?? count
        }
        
        let red = brightness(of: frames.samples(of: .red), lastSeconds: lastSeconds)
        for settings in settings {
            if let estimate = method.estimate(from: red, with: settings), isPulse(estimate, in: red) {
                return Reading(bpm: estimate.bpm, quality: .noisy, light: .red)
            }
        }
        return noisyCount
    }
    
    /// Whether every beat can be counted in this light.
    func isClear(_ frames: [PulseRecorder.Frame], in light: Light) -> Bool {
        beatCount(of: frames, in: light, lastSeconds: .infinity)?.quality == .good
    }
    
    /// The filtered signal for a plot. Each heartbeat points up.
    func waveform(of frames: [PulseRecorder.Frame], in light: Light, lastSeconds: Double) -> [PPGSample] {
        processor.waveform(of: frames.samples(of: light), lastSeconds: lastSeconds)
    }
    
    /// The filtered signal with few enough points to save.
    func storedWaveform(of frames: [PulseRecorder.Frame], in light: Light) -> [Double] {
        processor.storedWaveform(of: frames.samples(of: light))
    }
    
    private func beatCount(of frames: [PulseRecorder.Frame], in light: Light, lastSeconds: Double) -> Reading? {
        let samples = frames.samples(of: light)
        guard let count = processor.reading(of: samples, lastSeconds: lastSeconds),
              !isHalfTheRate(count.bpm, in: brightness(of: samples, lastSeconds: lastSeconds)) else { return nil }
        return Reading(bpm: count.bpm, quality: count.quality, light: light)
    }
    
    // MARK: - Checks
    
    private func isHalfTheRate(_ bpm: Double, in brightness: [Double]) -> Bool {
        strength(of: brightness, at: 2 * bpm) >= halfRateLimit * strength(of: brightness, at: bpm)
    }
    
    /// On its own, the stair-test method finds a heart rate in any noise. It is a pulse when the
    /// signal repeats itself one beat later and the beats are as regular as in a clear signal. The
    /// brightness must also swing more strongly at this rate than at half of it, and not much less
    /// than at a third. Otherwise it is a slow pulse that was read as two or three beats.
    private func isPulse(_ estimate: StairTestMethod.Estimate, in brightness: [Double]) -> Bool {
        let seconds = Double(brightness.count) / StairTestMethod.sampleRate
        guard estimate.similarity >= similarityFactor / seconds.squareRoot() else { return false }
        
        // Turned over, so that a heartbeat is a peak.
        let signal = PPGProcessor.Signal(start: 0, sampleRate: StairTestMethod.sampleRate, values: estimate.signal.map { -$0 })
        guard processor.reading(of: signal, period: 60 / estimate.bpm)?.quality == .good else { return false }
        
        let pulse = strength(of: brightness, at: estimate.bpm)
        return strength(of: brightness, at: estimate.bpm * (1.0 / 2)) < pulse
            && strength(of: brightness, at: estimate.bpm * (1.0 / 3)) < breathingLimit * pulse
    }
    
    /// Evenly spaced values, as many per second as the stair-test method needs.
    private func brightness(of samples: [PPGSample], lastSeconds: Double) -> [Double] {
        processor.evenlySpaced(samples, lastSeconds: lastSeconds, sampleRate: StairTestMethod.sampleRate)?.values ?? []
    }
    
    /// How strongly the brightness swings at a heart rate: the mean power of its Fourier components
    /// near that rate, with a Hann window.
    private func strength(of brightness: [Double], at bpm: Double) -> Double {
        let signal = brightness.withoutLinearTrend()
        let count = Double(signal.count)
        /// Swings from the first value to the last.
        let swings = bpm / 60 * count / StairTestMethod.sampleRate
        let lowest = (swings * (1 - strengthRange)).rounded(.up)
        let highest = (swings * (1 + strengthRange)).rounded(.down)
        let near = lowest <= highest ? Array(stride(from: lowest, through: highest, by: 1)) : [swings.rounded()]
        
        let strengths = near.map { swings in
            var (real, imaginary) = (0.0, 0.0)
            for (index, value) in signal.enumerated() {
                // The Hann window fades in and out, so that the cut at both ends is not taken for a swing.
                let faded = value * (1 - cos(2 * .pi * Double(index) / (count - 1)))
                let angle = 2 * Double.pi * swings * Double(index) / count
                real += faded * cos(angle)
                imaginary += faded * sin(angle)
            }
            return real * real + imaginary * imaginary
        }
        return strengths.reduce(0, +) / Double(strengths.count)
    }
}

/// The colors of a frame that can show a pulse.
nonisolated enum Light: Sendable {
    case green, red
}

nonisolated extension [PulseRecorder.Frame] {
    func samples(of light: Light) -> [PPGSample] {
        map { PPGSample(timestamp: $0.timestamp, value: light == .green ? $0.green : $0.red) }
    }
}
