//
//  TimeAxis.swift
//  ClimbPulse
//

import Foundation

/// The marks below a plot over time, in seconds. Six to eight of them for nearly every length, so
/// that their numbers never run into each other: every 5 seconds in the usual 30, every 30 in 180.
nonisolated struct TimeAxis: Equatable {
    /// Seconds.
    let duration: TimeInterval
    /// Seconds between two marks.
    let step: Double
    
    private static let steps: [Double] = [1, 2, 3, 5, 10, 15, 20, 30, 60, 120, 300, 600, 1200, 1800, 3600]
    private static let mostMarks = 8.0
    
    init(duration: TimeInterval) {
        let duration = max(duration, 1)
        self.duration = duration
        step = Self.steps.first { duration / $0 < Self.mostMarks } ?? duration
    }
    
    /// From 0 to the last round time of the recording.
    var marks: [Double] { Array(stride(from: 0, through: duration, by: step)) }
}
