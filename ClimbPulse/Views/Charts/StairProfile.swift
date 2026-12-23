//
//  StairProfile.swift
//  ClimbPulse
//
//  The line of a stair chart, drawn like the stairs in the app icon.
//

import SwiftUI

/// Every measurement is a landing. Between two landings, one step stands for about 20 beats per
/// minute, so more steps are a larger change.
nonisolated struct StairProfile {
    static let beatsPerStep = 20.0
    /// Points per beat per minute. The same change looks the same in every chart, as long as it fits.
    static let largestScale = 2.4
    
    /// The corners of the line.
    let corners: [CGPoint]
    /// How many of them it has up to the end of each landing.
    private let ends: [Int]
    /// The middle of each landing.
    let landings: [CGPoint]
    let landingWidth: CGFloat
    
    init(values: [Int], in rect: CGRect, stepWidth: CGFloat) {
        let values = values.map(Double.init)
        guard let lowest = values.min(), let highest = values.max(), !values.isEmpty else {
            (corners, ends, landings, landingWidth) = ([], [], [], 0)
            return
        }
        let scale = min(rect.height / max(highest - lowest, 1), Self.largestScale * stepWidth / 24)
        let changes = zip(values.dropFirst(), values).map { $0 - $1 }
        let steps = changes.map { max(1, Int((abs($0) / Self.beatsPerStep).rounded())) }
        // The last step of a staircase is the landing itself.
        let smallSteps = steps.reduce(0) { $0 + $1 - 1 }
        let step = smallSteps == 0 ? 0 : min(stepWidth, rect.width * 0.42 / CGFloat(smallSteps))
        let landing = (rect.width - step * CGFloat(smallSteps)) / CGFloat(values.count)
        
        var corners: [CGPoint] = []
        var ends: [Int] = []
        var landings: [CGPoint] = []
        var x = rect.minX
        func y(_ value: Double) -> CGFloat { rect.maxY - (value - lowest) * scale }
        
        for (index, value) in values.enumerated() {
            if index > 0 {
                let change = changes[index - 1] / Double(steps[index - 1])
                for number in 1..<steps[index - 1] {
                    let level = values[index - 1] + change * Double(number)
                    corners += [CGPoint(x: x, y: y(level)), CGPoint(x: x + step, y: y(level))]
                    x += step
                }
            }
            corners += [CGPoint(x: x, y: y(value)), CGPoint(x: x + landing, y: y(value))]
            ends.append(corners.count)
            landings.append(CGPoint(x: x + landing / 2, y: y(value)))
            x += landing
        }
        self.corners = corners
        self.ends = ends
        self.landings = landings
        landingWidth = landing
    }
    
    /// The corners up to the end of a landing.
    func corners(through landing: Int) -> [CGPoint] {
        ends.indices.contains(landing) ? Array(corners.prefix(ends[landing])) : corners
    }
}

/// The line of a stair chart as a shape.
nonisolated struct StairLine: Shape {
    let values: [Int]
    let stepWidth: CGFloat
    
    func path(in rect: CGRect) -> Path {
        Path { $0.addLines(StairProfile(values: values, in: rect, stepWidth: stepWidth).corners) }
    }
}

/// A small stair chart without text, for a row in a list.
struct StairGlyph: View {
    let values: [Int]
    
    var body: some View {
        StairLine(values: values, stepWidth: 7)
            .stroke(Color.ink, style: StrokeStyle(lineWidth: 3, lineJoin: .miter))
            .frame(width: 72, height: 44)
            .accessibilityHidden(true)
    }
}
