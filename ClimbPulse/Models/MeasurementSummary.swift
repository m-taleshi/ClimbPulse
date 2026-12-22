//
//  MeasurementSummary.swift
//  ClimbPulse
//

import Foundation

/// What a group of measurements has in common, such as all Resting ones.
struct MeasurementSummary: Equatable {
    let count: Int
    let mean: Double
    let range: ClosedRange<Int>
    
    /// Nil for an empty group.
    init?(_ measurements: [Measurement]) {
        let rates = measurements.map(\.bpm)
        guard let lowest = rates.min(), let highest = rates.max() else { return nil }
        count = rates.count
        mean = Double(rates.reduce(0, +)) / Double(rates.count)
        range = lowest...highest
    }
}
