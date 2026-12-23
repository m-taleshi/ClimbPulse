//
//  StairTestMethod.swift
//  ClimbPulse
//
//  The heart-rate method of our research with a stair test. It does not need every beat: it reads
//  many short windows, each on its own, and takes the middle of their heart rates.
//
//  The article is not published yet. Details and the original code will be at
//  https://github.com/m-taleshi/smartphone-ppg-stair-test
//

import Accelerate

nonisolated struct StairTestMethod: Sendable {
    
    /// The method has two sets of settings, because the pulse is faster and the signal rougher after exercise.
    struct Settings: Sendable {
        /// Hertz that pass the filter.
        let band: ClosedRange<Double>
        let filterOrder: Int
        let windowSeconds: Double
        /// Share of a window that the next one covers again.
        let overlap: Double
        /// How alike a window must be to itself one beat later, from 0 to 1.
        let minSimilarity: Double
        let minBeats: Int
        
        static let before = Settings(
            band: 0.9...2.5, filterOrder: 4, windowSeconds: 4, overlap: 0.75, minSimilarity: 0.1, minBeats: 2
        )
        static let after = Settings(
            band: 1.2...3.5, filterOrder: 2, windowSeconds: 5, overlap: 0.5, minSimilarity: 0.2, minBeats: 5
        )
    }
    
    struct Estimate: Sendable {
        /// Beats per minute, not rounded.
        let bpm: Double
        /// How alike the windows are to themselves one beat later, from 0 to 1. The mean of all.
        let similarity: Double
        /// The filtered brightness.
        let signal: [Double]
    }
    
    /// What one window says about the pulse.
    private struct Window {
        /// Beats per minute. Nil without a pulse.
        let bpm: Double?
        let similarity: Double
    }
    
    /// Values per second that the method works with.
    static let sampleRate = 30.0
    /// Points per second for placing a beat.
    private static let fineRate = 200.0
    
    /// Seconds between two beats, from 200 to 40 BPM.
    private let intervalRange = 0.3...1.5
    /// Share of the lowest and of the highest values that count as outliers.
    private let outlierShare = 0.01
    private let fineFilter = ButterworthFilter(band: 0.5...8, order: 2, sampleRate: fineRate)
    
    /// - Parameter brightness: Red light through the fingertip, 30 evenly spaced values per second.
    /// - Returns: Nil when no window has a pulse.
    func estimate(from brightness: [Double], with settings: Settings) -> Estimate? {
        let length = Int((settings.windowSeconds * Self.sampleRate).rounded())
        guard brightness.count >= length else { return nil }
        
        let filter = ButterworthFilter(band: settings.band, order: settings.filterOrder, sampleRate: Self.sampleRate)
        let signal = filter(limitOutliers(in: brightness).withoutLinearTrend())
        
        let last = signal.count - length
        var starts = Array(stride(from: 0, through: last, by: Int(Double(length) * (1 - settings.overlap))))
        if starts.last != last { starts.append(last) }
        
        let interpolation = Interpolation(count: length)
        let windows = starts.map { start in
            let window = Array(signal[start..<start + length])
            let similarity = selfSimilarity(of: window)
            guard similarity >= settings.minSimilarity else { return Window(bpm: nil, similarity: similarity) }
            let bpm = heartRate(in: fineFilter(interpolation(window)), minBeats: settings.minBeats)
            return Window(bpm: bpm, similarity: similarity)
        }
        let meanSimilarity = windows.reduce(0) { $0 + $1.similarity } / Double(windows.count)
        return weightedMedian(of: windows).map { Estimate(bpm: $0, similarity: meanSimilarity, signal: signal) }
    }
    
    // MARK: - Windows
    
    /// Values beyond the lowest and highest 1% become as large as the nearest one inside.
    private func limitOutliers(in values: [Double]) -> [Double] {
        let sorted = values.sorted()
        let count = Int(outlierShare * Double(values.count))
        let (low, high) = (sorted[count], sorted[sorted.count - 1 - count])
        return values.map { min(max($0, low), high) }
    }
    
    /// The best match of a window with itself, one beat later.
    private func selfSimilarity(of window: [Double]) -> Double {
        let power = window.reduce(0) { $0 + $1 * $1 }
        guard power > 1e-12 * Double(window.count) else { return 0 }
        let lags = Int(intervalRange.lowerBound * Self.sampleRate)...Int(intervalRange.upperBound * Self.sampleRate)
        let products = lags.map { lag in
            (0..<window.count - lag).reduce(0) { $0 + window[$1] * window[$1 + lag] }
        }
        return (products.max() ?? 0) / power
    }
    
    /// From the middle one of the intervals between beats, without those that are far from the others.
    private func heartRate(in window: [Double], minBeats: Int) -> Double? {
        let beats = beats(in: window.withoutLinearTrend())
        guard beats.count >= minBeats else { return nil }
        
        let intervals = zip(beats.dropFirst(), beats).map { Double($0 - $1) / Self.fineRate }.sorted()
        let (quarter, threeQuarters) = (intervals.quantile(0.25), intervals.quantile(0.75))
        let spread = threeQuarters - quarter
        let usual = intervals.filter {
            $0 >= max(quarter - spread, intervalRange.lowerBound) && $0 <= min(threeQuarters + spread, intervalRange.upperBound)
        }
        guard usual.count >= 2 else { return nil }
        return 60 / usual.quantile(0.5)
    }
    
    /// Peaks on many scales, after Bishop and Ercole (https://doi.org/10.1007/978-3-319-65798-1_39).
    /// A point is a top on a scale when it is higher than the points that far before and after it.
    /// A beat is a top on every scale, up to the one with the most tops.
    private func beats(in signal: [Double]) -> [Int] {
        let count = signal.count
        var best = (scale: 0, tops: 0)
        /// The first scale on which a point is not a top.
        var firstMiss = Array(repeating: Int.max, count: count)
        signal.withUnsafeBufferPointer { signal in
            for scale in 1..<(count + 1) / 2 - 1 {
                var tops = 0
                var index = scale + 1
                // Runs up to 249,000 times per window. A for loop takes several times as long in a debug build.
                while index < count - scale {
                    let value = signal[index]
                    if value > signal[index - scale], value > signal[index + scale] {
                        tops += 1
                    } else if firstMiss[index] > scale {
                        firstMiss[index] = scale
                    }
                    index += 1
                }
                if tops > best.tops { best = (scale, tops) }
            }
        }
        guard best.tops > 0 else { return [] }
        return (best.scale + 1..<count - best.scale).filter { firstMiss[$0] > best.scale }
    }
    
    /// Windows with a clearer pulse count more.
    private func weightedMedian(of windows: [Window]) -> Double? {
        let rates = windows.compactMap { window in window.bpm.map { (bpm: $0, weight: window.similarity) } }
            .sorted { $0.bpm < $1.bpm }
        let half = rates.reduce(0) { $0 + $1.weight } / 2
        var sum = 0.0
        for (index, rate) in rates.enumerated() {
            sum += rate.weight
            if sum == half, index + 1 < rates.count { return (rate.bpm + rates[index + 1].bpm) / 2 }
            if sum >= half { return rate.bpm }
        }
        return nil
    }
    
    /// Fourier interpolation from 30 to 200 values per second: the curve through all values of a
    /// window that has no higher frequencies than they have. The same as resample in SciPy.
    private struct Interpolation {
        /// One row for every new point: what each value adds to it.
        private let weights: [[Double]]
        
        /// - Parameter count: Values in a window. An even number.
        init(count: Int) {
            weights = (0..<Int(Double(count) * fineRate / sampleRate)).map { point in
                (0..<count).map { index in
                    // How many values lie between the new point and this one.
                    let distance = Double(point) * sampleRate / fineRate - Double(index)
                    guard distance != 0 else { return 1 }
                    return sin(.pi * distance) / (Double(count) * tan(.pi * distance / Double(count)))
                }
            }
        }
        
        func callAsFunction(_ values: [Double]) -> [Double] {
            weights.map { vDSP.dot($0, values) }
        }
    }
}

nonisolated extension [Double] {
    
    /// Without the straight line that fits the values best.
    func withoutLinearTrend() -> [Double] {
        guard count > 2 else { return self }
        let middle = Double(count - 1) / 2
        let mean = reduce(0, +) / Double(count)
        var rise = 0.0
        var run = 0.0
        for (index, value) in enumerated() {
            let distance = Double(index) - middle
            rise += distance * (value - mean)
            run += distance * distance
        }
        let slope = rise / run
        return enumerated().map { index, value in value - mean - slope * (Double(index) - middle) }
    }
}

private nonisolated extension [Double] {
    
    /// The value below which this share of the sorted values lies, in a straight line between two of them.
    func quantile(_ share: Double) -> Double {
        let position = share * Double(count - 1)
        let index = Int(position)
        guard index + 1 < count else { return self[count - 1] }
        return self[index] + (self[index + 1] - self[index]) * (position - Double(index))
    }
}
