//
//  PulsePaper.swift
//  ClimbPulse
//

import SwiftUI

/// The whole recorded pulse in rows of ten seconds, like a printed ECG.
struct PulsePaper: View {
    private let pulse: PulseRows
    private let color: Color
    private let duration: TimeInterval
    private let rowHeight: CGFloat
    
    @ScaledMetric(relativeTo: .caption) private var timeWidth = 34
    
    /// - Parameter height: The rows of a long recording get lower, so that all of them fit into this.
    ///   They also get lower when a page of paper has less room.
    init(_ measurement: Measurement, height: CGFloat = 640) {
        pulse = PulseRows(measurement)
        color = measurement.color
        duration = measurement.duration
        rowHeight = min(56, height / CGFloat(max(pulse.rows.count, 1)))
    }
    
    var body: some View {
        if pulse.rows.isEmpty {
            Text("This measurement has no recorded pulse.")
                .foregroundStyle(Color.inkSoft)
        } else {
            VStack(spacing: 0) {
                ForEach(pulse.rows) { row in
                    HStack(spacing: 6) {
                        Color.clear
                            .frame(width: timeWidth)
                            // As an overlay, the text does not make a low row higher.
                            .overlay(alignment: .leading) {
                                Text("\(Int(row.start.rounded())) s")
                                    .font(.caption)
                                    .monospacedDigit()
                                    .foregroundStyle(Color.inkSoft)
                                    .fixedSize()
                            }
                        PulseWave(points: row.points)
                            .stroke(color, style: StrokeStyle(lineWidth: rowHeight < 44 ? 1.5 : 2, lineCap: .round, lineJoin: .round))
                            .clipped()
                            .background { SecondLines(seconds: pulse.secondsPerRow).stroke(Color.hairline, lineWidth: 1) }
                    }
                    .frame(minHeight: 10, idealHeight: rowHeight, maxHeight: rowHeight)
                }
            }
            .chartTextSize()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Recorded pulse, \(Int(duration.rounded())) seconds")
        }
    }
}

/// A smooth line through all points of a row.
private nonisolated struct PulseWave: Shape {
    let points: [PulseRows.Point]
    
    func path(in rect: CGRect) -> Path {
        let points = points.map { CGPoint(x: rect.minX + $0.x * rect.width, y: rect.midY - $0.y * rect.height / 2) }
        return Path { path in
            guard let first = points.first else { return }
            path.move(to: first)
            for index in points.indices.dropFirst() {
                // A Catmull-Rom curve: at every point it runs parallel to the line between its neighbors.
                let (from, to) = (points[index - 1], points[index])
                let before = index > 1 ? points[index - 2] : from
                let after = index + 1 < points.count ? points[index + 1] : to
                path.addCurve(
                    to: to,
                    control1: CGPoint(x: from.x + (to.x - before.x) / 6, y: from.y + (to.y - before.y) / 6),
                    control2: CGPoint(x: to.x - (after.x - from.x) / 6, y: to.y - (after.y - from.y) / 6)
                )
            }
        }
    }
}

/// The frame of a row, with a line at every second.
private nonisolated struct SecondLines: Shape {
    let seconds: Double
    
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.addRect(rect)
            for second in 1..<max(Int(seconds.rounded(.up)), 2) {
                let x = rect.minX + rect.width * Double(second) / seconds
                path.move(to: CGPoint(x: x, y: rect.minY))
                path.addLine(to: CGPoint(x: x, y: rect.maxY))
            }
        }
    }
}
