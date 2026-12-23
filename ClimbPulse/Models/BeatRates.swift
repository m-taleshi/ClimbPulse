//
//  BeatRates.swift
//  ClimbPulse
//
//  The heart rate from each beat to the next, read from the saved pulse. docs/PPG_VALIDATION.md
//  explains every step and constant.
//

import Foundation

nonisolated struct BeatRates: Equatable {
    /// Beats per minute, one for every two beats that follow each other, in the order of the recording.
    let rates: [Double]
    /// How many are left out, because they are not like the ones around them: a beat was missed
    /// there, or a movement looked like one.
    let unclear: Int
    
    /// Whether the beats can be shown one by one. With more unclear ones, their spread would mostly
    /// be the noise of the signal.
    var areClear: Bool { rates.count >= Self.fewestBeats && Double(unclear) <= Self.mostUnclear * Double(rates.count + unclear) }
    
    /// The recording was short. Its signal can still be good.
    var areFew: Bool { !rates.isEmpty && unclear == 0 && rates.count < Self.fewestBeats }
    
    private static let fewestBeats = 8
    private static let mostUnclear = 0.1
    /// Points per second. Early versions of the app saved 3, which is too few to time a beat.
    private static let leastPointsPerSecond = 10.0
    /// Two beats are at least this share of the usual time between beats apart.
    private static let leastDistance = 0.6
    /// The rise of a beat is at least this steep, compared with the beats around it.
    private static let leastRise = 0.35
    /// How far the top and the foot of a beat are from its steepest point, as a share of the time between beats.
    private static let reach = 0.28
    /// A time between beats belongs to the ones around it within this share.
    private static let regularShare = 0.3
    /// Beats on each side that count as "around".
    private static let neighbors = 4
    
    /// - Parameters:
    ///   - values: The filtered pulse, evenly spaced over the recording. Each heartbeat points up.
    ///   - bpm: The heart rate of the whole recording.
    ///   - heartRates: The heart rate for every second, as far as it is known.
    init(values: [Double], duration: TimeInterval, bpm: Int, heartRates: [Double?] = []) {
        let step = duration / Double(max(values.count - 1, 1))
        guard bpm > 0, step > 0, step <= 1 / Self.leastPointsPerSecond, values.count > 2 else {
            (rates, unclear) = ([], 0)
            return
        }
        /// The usual number of points between two beats at this place.
        func period(at index: Int) -> Double {
            let second = Int((Double(index) * step).rounded())
            let rate = heartRates.isEmpty ? nil : heartRates[min(second, heartRates.count - 1)]
            return 60 / (rate ?? Double(bpm)) / step
        }
        let beats = Self.steepestRises(of: values, period: period).map { index in
            Self.halfOfTheRise(at: index, in: values, reach: Int((Self.reach * period(at: index)).rounded(.up)))
        }
        let intervals = zip(beats.dropFirst(), beats).map { ($0 - $1) * step }
        let regular = intervals.indices.filter { index in
            let usual = Self.median(Self.around(index, in: intervals))
            return abs(intervals[index] - usual) <= Self.regularShare * usual
        }
        rates = regular.map { 60 / intervals[$0] }
        unclear = intervals.count - regular.count
    }
    
    /// The beats begin with a steep rise. The second wave of a pulse rises less, and closer to the first.
    private static func steepestRises(of values: [Double], period: (Int) -> Double) -> [Int] {
        let last = values.count - 1
        let slopes = values.indices.map { index in
            let (left, right) = (max(index - 1, 0), min(index + 1, last))
            return (values[right] - values[left]) / Double(right - left)
        }
        let steepest = (1..<last)
            .filter { slopes[$0] > 0 && slopes[$0] >= slopes[$0 - 1] && slopes[$0] > slopes[$0 + 1] }
            .sorted { slopes[$0] > slopes[$1] }
        
        var beats: [Int] = []
        for index in steepest where beats.allSatisfy({ beat in
            Double(abs(beat - index)) >= leastDistance * min(period(beat), period(index))
        }) {
            beats.append(index)
        }
        beats.sort()
        let rises = beats.map { slopes[$0] }
        return beats.indices.filter { rises[$0] >= leastRise * median(around($0, in: rises)) }.map { beats[$0] }
    }
    
    /// Where the signal is half way from the foot to the top of a beat, on a straight line between
    /// two points. The top of a pulse is flat, and noise moves it further.
    private static func halfOfTheRise(at index: Int, in values: [Double], reach: Int) -> Double {
        let foot = (max(index - reach, 0)...index).min { values[$0] < values[$1] } ?? index
        let top = (index...min(index + reach, values.count - 1)).max { values[$0] < values[$1] } ?? index
        let half = (values[foot] + values[top]) / 2
        guard let before = (foot..<max(top, foot)).first(where: { values[$0] < half && half <= values[$0 + 1] }) else {
            return Double(index)
        }
        return Double(before) + (half - values[before]) / (values[before + 1] - values[before])
    }
    
    private static func around(_ index: Int, in values: [Double]) -> ArraySlice<Double> {
        values[max(index - neighbors, 0)...min(index + neighbors, values.count - 1)]
    }
    
    private static func median(_ values: ArraySlice<Double>) -> Double {
        let sorted = values.sorted()
        let middle = sorted.count / 2
        return sorted.count.isMultiple(of: 2) ? (sorted[middle - 1] + sorted[middle]) / 2 : sorted[middle]
    }
}
