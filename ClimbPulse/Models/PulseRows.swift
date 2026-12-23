//
//  PulseRows.swift
//  ClimbPulse
//

import Foundation

/// A whole recorded pulse in rows below each other, like a printed ECG. All recordings have the
/// same time scale, so closer waves are a faster heart in any of them.
nonisolated struct PulseRows {
    struct Row: Identifiable, Equatable {
        let id: Int
        /// Seconds from the beginning of the recording.
        let start: Double
        let points: [Point]
    }
    
    struct Point: Equatable {
        /// From 0 at the left edge of the row to 1 at the right.
        let x: Double
        /// From -1 at the bottom of the row to 1 at the top.
        let y: Double
    }
    
    let rows: [Row]
    /// How much time one row shows.
    let secondsPerRow: Double
    
    private static let shortestRow = 10.0
    /// Seconds. So little time after a full row makes the rows longer instead of adding one.
    private static let smallRest = 1.5
    /// This share of the lowest and of the highest values does not count for the scale of a row, so
    /// that a sudden movement does not make the heartbeats next to it small.
    private static let outliers = 0.02
    /// The other values fill this share of the row. A higher beat still fits in, a movement is cut off.
    private static let filledShare = 0.8
    /// A row without a pulse stays flat. This is the smallest scale, as a share of the whole recording.
    private static let smallestScale = 0.05
    
    init(values: [Double], duration: TimeInterval) {
        guard values.count > 1, duration > 0 else {
            (rows, secondsPerRow) = ([], Self.shortestRow)
            return
        }
        let count = max(Int(((duration - Self.smallRest) / Self.shortestRow).rounded(.up)), 1)
        let secondsPerRow = max(duration / Double(count), Self.shortestRow)
        let valuesPerRow = secondsPerRow / duration * Double(values.count - 1)
        let smallestSize = max(Self.range(of: values).size * Self.smallestScale, .leastNormalMagnitude)
        
        rows = (0..<count).compactMap { row in
            // The value at the end of a row is also the first of the next one, so the line has no gap.
            let start = Double(row) * valuesPerRow
            let first = Int(start.rounded(.down))
            let last = min(Int((start + valuesPerRow).rounded(.up)), values.count - 1)
            guard first < last else { return nil }
            
            // The finger presses harder and softer during a recording, so each row has its own scale.
            let range = Self.range(of: values[first...last])
            let size = max(range.size, smallestSize) / Self.filledShare
            return Row(id: row, start: Double(row) * secondsPerRow, points: (first...last).map { index in
                Point(
                    x: (Double(index) - start) / valuesPerRow,
                    y: min(max((values[index] - range.middle) / (size / 2), -1), 1)
                )
            })
        }
        self.secondsPerRow = secondsPerRow
    }
    
    private static func range(of values: some Collection<Double>) -> (middle: Double, size: Double) {
        let sorted = values.sorted()
        let left = Int((Double(sorted.count) * outliers).rounded())
        let (low, high) = (sorted[left], sorted[sorted.count - 1 - left])
        return ((low + high) / 2, high - low)
    }
}

extension PulseRows {
    init(_ measurement: Measurement) {
        self.init(values: measurement.ppgData, duration: measurement.duration)
    }
}
