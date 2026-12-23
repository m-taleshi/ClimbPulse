//
//  Violin.swift
//  ClimbPulse
//

import Foundation

/// The shape of a violin plot: the wider it is at a value, the more values are close to it.
nonisolated struct Violin: Equatable {
    struct Edge: Equatable {
        let value: Double
        /// Half of the width here, from 0 to 1 at the widest place.
        let width: Double
    }
    
    struct Dot: Equatable {
        let value: Double
        /// From −1 to 1, always inside the violin.
        let offset: Double
    }
    
    /// From the lowest to the highest value.
    let edges: [Edge]
    /// All values, spread sideways so that few of them cover each other.
    let dots: [Dot]
    
    private static let steps = 60
    /// Dots stay this far inside the edge.
    private static let dotShare = 0.82
    
    /// - Parameter smallestBandwidth: Values that are all alike would give a shape without any height.
    init(_ values: [Double], smallestBandwidth: Double) {
        let sorted = values.sorted()
        guard let lowest = sorted.first, let highest = sorted.last else {
            (edges, dots) = ([], [])
            return
        }
        let bandwidth = max(Self.bandwidth(of: sorted), smallestBandwidth)
        func density(at value: Double) -> Double {
            sorted.reduce(0) { $0 + exp(-pow((value - $1) / bandwidth, 2) / 2) }
        }
        // The ends of the shape close a little beyond the last dots.
        let (start, end) = (lowest - 2.2 * bandwidth, highest + 2.2 * bandwidth)
        let heights = (0...Self.steps).map { start + (end - start) * Double($0) / Double(Self.steps) }
        let densities = heights.map(density)
        let widest = densities.max() ?? 1
        edges = zip(heights, densities).map { Edge(value: $0, width: $1 / widest) }
        dots = sorted.enumerated().map { index, value in
            let side = 2 * Self.evenlyScattered(index + 1) - 1
            return Dot(value: value, offset: side * Self.dotShare * min(density(at: value) / widest, 1))
        }
    }
    
    /// Silverman's rule of thumb, which one far value does not widen.
    private static func bandwidth(of sorted: [Double]) -> Double {
        let count = Double(sorted.count)
        let mean = sorted.reduce(0, +) / count
        let deviation = (sorted.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / count).squareRoot()
        let quartiles = sorted[sorted.count * 3 / 4] - sorted[sorted.count / 4]
        return 0.9 * (quartiles > 0 ? min(deviation, quartiles / 1.34) : deviation) * pow(count, -0.2)
    }
    
    /// The van der Corput sequence: ½, ¼, ¾, ⅛, … Numbers that follow each other are far apart.
    private static func evenlyScattered(_ number: Int) -> Double {
        var (rest, digit, result) = (number, 0.5, 0.0)
        while rest > 0 {
            if !rest.isMultiple(of: 2) { result += digit }
            (rest, digit) = (rest / 2, digit / 2)
        }
        return result
    }
}
