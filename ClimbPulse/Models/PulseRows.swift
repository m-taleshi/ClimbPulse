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
    /// A row is as high as this share of its values. The peak of a sudden movement is cut off, so
    /// that it does not make the heartbeats next to it small.
    private static let shownShare = 0.98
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
        let smallestSize = max(Self.size(of: values) * Self.smallestScale, .leastNonzeroMagnitude)
        
        rows = (0..<count).compactMap { row in
            // The value at the end of a row is also the first of the next one, so the line has no gap.
            let start = Double(row) * valuesPerRow
            let first = Int(start.rounded(.down))
            let last = min(Int((start + valuesPerRow).rounded(.up)), values.count - 1)
            guard first < last else { return nil }
            
            // The finger presses harder and softer during a recording, so each row has its own scale.
            let size = max(Self.size(of: values[first...last]), smallestSize)
            return Row(id: row, start: Double(row) * secondsPerRow, points: (first...last).map { index in
                Point(x: (Double(index) - start) / valuesPerRow, y: min(max(values[index] / size, -1), 1))
            })
        }
        self.secondsPerRow = secondsPerRow
    }
    
    private static func size(of values: some Collection<Double>) -> Double {
        let sizes = values.map(abs).sorted()
        return sizes[Int(Double(sizes.count - 1) * shownShare)]
    }
}

extension PulseRows {
    init(_ measurement: Measurement) {
        self.init(values: measurement.ppgData, duration: measurement.duration)
    }
}
