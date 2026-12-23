//
//  PPGProcessor.swift
//  ClimbPulse
//
//  Estimates the heart rate from the brightness of a fingertip over time.
//  docs/PPG_VALIDATION.md explains every step and constant.
//

import Foundation

nonisolated struct PPGProcessor: Sendable {
    
    /// What a stretch of samples says about the pulse.
    struct Reading: Equatable, Sendable {
        /// Beats per minute, not rounded.
        let bpm: Double
        let quality: SignalQuality
    }
    
    // MARK: - Configuration
    
    private let bpmRange = 40.0...200.0
    private let minSamples = 100
    /// Seconds without a frame after which the earlier samples are left out.
    private let longestGap = 0.5
    private let lowCutHz = 0.6
    private let highCutHz = 4.0
    /// Seconds between two beats to look for. Wider than `bpmRange`, so that a rate above
    /// it is recognised and rejected instead of being read as half the rate.
    private let periodRange = 0.2...1.5
    /// How alike the signal must be one beat later. 1 is identical, 0 is unrelated.
    private let minSimilarity = 0.5
    /// The first match counts from this share of the best one. The second wave of a pulse
    /// stays below half.
    private let firstMatchShare = 0.55
    /// Two peaks closer than this share of the period belong to the same beat.
    private let minPeakDistance = 0.6
    /// An interval is regular within this share of the period.
    private let regularShare = 0.2
    private let storedSamplesPerSecond = 15.0
    
    // MARK: - Public Methods
    
    /// The heart rate, or nil when the samples do not repeat like a pulse.
    /// - Parameter lastSeconds: Use only the end of the recording. The default uses all of it.
    func reading(of samples: [PPGSample], lastSeconds: Double = .infinity) -> Reading? {
        guard let signal = pulseSignal(from: samples, lastSeconds: lastSeconds),
              let period = period(of: signal) else { return nil }
        return reading(of: signal, period: period)
    }
    
    /// Counts the beats in a filtered signal. Nil with fewer than three intervals of about one
    /// period, or when the rate is not between 40 and 200 BPM.
    /// - Parameter period: Seconds between two beats.
    func reading(of signal: Signal, period: Double) -> Reading? {
        let beats = beatTimes(in: signal, period: period)
        let intervals = zip(beats.dropFirst(), beats).map { $0 - $1 }
        // A missed or an extra beat makes an interval that is far from the period. Leave it out.
        let regular = intervals.filter { abs($0 - period) <= regularShare * period }
        guard regular.count >= 3 else { return nil }
        
        let bpm = 60 * Double(regular.count) / regular.reduce(0, +)
        guard bpmRange.contains(bpm.rounded()) else { return nil }
        
        let isRegular = Double(regular.count) >= 0.8 * Double(intervals.count)
        return Reading(bpm: bpm, quality: isRegular ? .good : .noisy)
    }
    
    /// The filtered signal for a plot. Each heartbeat points up.
    func waveform(of samples: [PPGSample], lastSeconds: Double = .infinity) -> [PPGSample] {
        guard let signal = pulseSignal(from: samples, lastSeconds: lastSeconds, minSamples: 5) else { return [] }
        return signal.values.enumerated().map { index, value in
            PPGSample(timestamp: signal.start + Double(index) / signal.sampleRate, value: value)
        }
    }
    
    /// The filtered signal with few enough points to save, but enough for every beat up to 200 BPM.
    func storedWaveform(of samples: [PPGSample]) -> [Double] {
        guard let signal = pulseSignal(from: samples, lastSeconds: .infinity, minSamples: 5) else { return [] }
        let step = max(1, signal.sampleRate / storedSamplesPerSecond)
        return stride(from: 0, to: Double(signal.values.count), by: step).map { position in
            (signal.values[Int(position)] * 1000).rounded() / 1000
        }
    }
    
    // MARK: - Signal
    
    /// Evenly spaced values.
    struct Signal {
        let start: TimeInterval
        let sampleRate: Double
        let values: [Double]
    }
    
    /// Filters the samples for beat detection. More blood lets less light through, so a
    /// heartbeat is a dip in brightness. The signal is turned over to make it a peak.
    private func pulseSignal(from samples: [PPGSample], lastSeconds: Double, minSamples: Int? = nil) -> Signal? {
        guard let raw = evenlySpaced(samples, lastSeconds: lastSeconds),
              raw.values.count >= minSamples ?? self.minSamples else { return nil }
        let filtered = bandPassFilter(signal: preprocess(signal: raw.values.map { -$0 }), sampleRate: raw.sampleRate)
        return Signal(start: raw.start, sampleRate: raw.sampleRate, values: filtered)
    }
    
    /// Puts the samples on an even time grid, using their timestamps. Frames can be dropped or late.
    /// - Parameter sampleRate: Values per second, one for every whole step between the first and the
    ///   last sample. The default gives as many values as there are samples.
    func evenlySpaced(_ samples: [PPGSample], lastSeconds: Double, sampleRate: Double? = nil) -> Signal? {
        guard let end = samples.last?.timestamp else { return nil }
        
        // Go back from the newest sample until the window ends or the time base breaks.
        var first = samples.count - 1
        while first > 0 {
            let step = samples[first].timestamp - samples[first - 1].timestamp
            guard step > 0, step <= longestGap, samples[first - 1].timestamp >= end - lastSeconds else { break }
            first -= 1
        }
        let window = samples[first...]
        guard window.count > 1, let start = window.first?.timestamp else { return nil }
        
        // Rounding can make the duration a hair too short. The 1e-6 keeps the value that would be lost.
        let count = sampleRate.map { Int((end - start) * $0 + 1e-6) } ?? window.count
        let sampleRate = sampleRate ?? Double(window.count - 1) / (end - start)
        var right = window.startIndex + 1
        let values = (0..<count).map { index -> Double in
            let time = start + Double(index) / sampleRate
            while right < window.endIndex - 1, window[right].timestamp < time { right += 1 }
            let (a, b) = (window[right - 1], window[right])
            let position = min(max((time - a.timestamp) / (b.timestamp - a.timestamp), 0), 1)
            return a.value + (b.value - a.value) * position
        }
        return Signal(start: start, sampleRate: sampleRate, values: values)
    }
    
    // MARK: - Beats
    
    /// Seconds between two beats: the shortest shift after which the signal repeats itself.
    private func period(of signal: Signal) -> Double? {
        let values = signal.values
        let shortest = Int(periodRange.lowerBound * signal.sampleRate)
        let longest = min(Int((periodRange.upperBound * signal.sampleRate).rounded(.up)), values.count / 2)
        guard shortest > 1, longest > shortest else { return nil }
        
        let lags = Array(shortest - 1...longest + 1)
        let similarities = lags.map { similarity(of: values, shiftedBy: $0) }
        let matches = localMaxima(of: similarities)
        
        // The signal also repeats after two beats, so take the first good match, not the best.
        // If that one is too weak, a later one would only give half the rate.
        guard let best = matches.map({ similarities[$0] }).max(),
              let first = matches.first(where: { similarities[$0] >= firstMatchShare * best }),
              similarities[first] >= minSimilarity else { return nil }
        return Double(lags[first]) / signal.sampleRate
    }
    
    /// Correlation between the signal and itself, `lag` samples later.
    private func similarity(of values: [Double], shiftedBy lag: Int) -> Double {
        var product = 0.0, early = 0.0, late = 0.0
        for index in 0..<(values.count - lag) {
            product += values[index] * values[index + lag]
            early += values[index] * values[index]
            late += values[index + lag] * values[index + lag]
        }
        let scale = (early * late).squareRoot()
        return scale > 0 ? product / scale : 0
    }
    
    /// The time of every beat in seconds, finer than one frame. Of peaks that are too close
    /// together the highest wins, so the second wave of a pulse is not a beat.
    private func beatTimes(in signal: Signal, period: Double) -> [Double] {
        let values = signal.values
        let (mean, deviation) = meanAndDeviation(values)
        let peaks = localMaxima(of: values).filter { values[$0] > mean + 0.3 * deviation }
        let minDistance = minPeakDistance * period * signal.sampleRate
        
        var beats: [Int] = []
        for peak in peaks.sorted(by: { values[$0] > values[$1] })
        where beats.allSatisfy({ Double(abs($0 - peak)) >= minDistance }) {
            beats.append(peak)
        }
        return beats.sorted().map { beat in
            // The top of the parabola through the peak and its two neighbours.
            let (left, top, right) = (values[beat - 1], values[beat], values[beat + 1])
            let curvature = left - 2 * top + right
            let offset = curvature == 0 ? 0 : 0.5 * (left - right) / curvature
            return (Double(beat) + offset) / signal.sampleRate
        }
    }
    
    private func localMaxima(of values: [Double]) -> [Int] {
        guard values.count > 2 else { return [] }
        return (1..<values.count - 1).filter { values[$0] >= values[$0 - 1] && values[$0] > values[$0 + 1] }
    }
    
    // MARK: - Filters
    
    /// Remove drift and spikes, then scale to zero mean and unit variance.
    private func preprocess(signal: [Double]) -> [Double] {
        let medianSmoothed = medianFilter(signal: signal.withoutLinearTrend(), windowSize: 5)
        let clipped = softClip(signal: medianSmoothed, limitStd: 3.5)
        return normalize(signal: clipped)
    }
    
    /// One-pole high-pass and low-pass filters around the heart-rate band, then light smoothing.
    private func bandPassFilter(signal: [Double], sampleRate: Double) -> [Double] {
        guard signal.count > 4 else { return signal }
        let dt = 1.0 / sampleRate
        
        let rcHigh = 1.0 / (2 * .pi * lowCutHz)
        let alphaHigh = rcHigh / (rcHigh + dt)
        var highPassed = Array(repeating: 0.0, count: signal.count)
        for i in 1..<signal.count {
            highPassed[i] = alphaHigh * (highPassed[i - 1] + signal[i] - signal[i - 1])
        }
        
        let rcLow = 1.0 / (2 * .pi * highCutHz)
        let alphaLow = dt / (rcLow + dt)
        var bandPassed = Array(repeating: 0.0, count: signal.count)
        for i in 1..<signal.count {
            bandPassed[i] = bandPassed[i - 1] + alphaLow * (highPassed[i] - bandPassed[i - 1])
        }
        
        return movingAverage(signal: bandPassed, windowSize: max(3, Int(sampleRate / 12.0)))
    }
    
    private func movingAverage(signal: [Double], windowSize: Int) -> [Double] {
        let half = windowSize / 2
        return signal.indices.map { i in
            let window = signal[max(0, i - half)...min(signal.count - 1, i + half)]
            return window.reduce(0, +) / Double(window.count)
        }
    }
    
    /// Median filter to suppress single-frame spikes.
    private func medianFilter(signal: [Double], windowSize: Int) -> [Double] {
        let half = windowSize / 2
        return signal.indices.map { i in
            let window = signal[max(0, i - half)...min(signal.count - 1, i + half)].sorted()
            return window[window.count / 2]
        }
    }
    
    private func normalize(signal: [Double]) -> [Double] {
        let (mean, deviation) = meanAndDeviation(signal)
        guard deviation > 0.0001 else { return signal.map { _ in 0 } }
        return signal.map { ($0 - mean) / deviation }
    }
    
    /// Limit extreme values smoothly to reduce motion spikes.
    private func softClip(signal: [Double], limitStd: Double) -> [Double] {
        let (mean, deviation) = meanAndDeviation(signal)
        let cap = limitStd * max(deviation, 1e-6)
        return signal.map { mean + cap * tanh(($0 - mean) / cap) }
    }
    
    // MARK: - Statistics
    
    private func meanAndDeviation(_ values: [Double]) -> (mean: Double, deviation: Double) {
        let mean = values.reduce(0, +) / Double(values.count)
        let variance = values.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(values.count)
        return (mean, variance.squareRoot())
    }
}
