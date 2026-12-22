//
//  PulseStrip.swift
//  ClimbPulse
//

import Charts
import SwiftUI

/// The recorded pulse as a strip that scrolls sideways.
struct PulseStrip: View {
    let color: Color
    private let points: [Point]
    private let duration: TimeInterval
    
    private struct Point: Identifiable {
        let id: Int
        let second: Double
        let value: Double
    }
    
    init(_ measurement: Measurement) {
        color = measurement.color
        duration = measurement.duration
        let step = measurement.duration / Double(max(measurement.ppgData.count - 1, 1))
        points = measurement.ppgData.enumerated().map { Point(id: $0, second: Double($0) * step, value: $1) }
    }
    
    var body: some View {
        if points.count > 1 {
            Chart(points) { point in
                LineMark(x: .value("Second", point.second), y: .value("Pulse", point.value))
                    .interpolationMethod(.monotone)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                    .foregroundStyle(color)
            }
            .chartYAxis(.hidden)
            .chartXAxis {
                AxisMarks(values: .stride(by: 2)) { value in
                    AxisGridLine().foregroundStyle(Color.hairline)
                    AxisValueLabel {
                        if let second = value.as(Double.self) {
                            Text("\(Int(second)) s").foregroundStyle(Color.inkSoft)
                        }
                    }
                }
            }
            .chartXScale(domain: 0...max(duration, 1))
            .chartScrollableAxes(.horizontal)
            .chartXVisibleDomain(length: min(8, duration))
            .frame(height: 150)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Recorded pulse, \(Int(duration.rounded())) seconds")
        } else {
            Text("This measurement has no recorded pulse.")
                .foregroundStyle(Color.inkSoft)
        }
    }
}

/// The first seconds of a recorded pulse, for comparing how close the beats are.
struct PulseExcerpt: View {
    private let color: Color
    private let values: [(index: Int, value: Double)]
    
    init(measurement: Measurement, seconds: Double = 5) {
        color = measurement.color
        let samplesPerSecond = Double(measurement.ppgData.count) / max(measurement.duration, 1)
        // The filters need a moment to settle, so leave the first two seconds out.
        let excerpt = measurement.ppgData.dropFirst(Int(2 * samplesPerSecond)).prefix(Int(seconds * samplesPerSecond))
        values = excerpt.enumerated().map { ($0.offset, $0.element) }
    }
    
    var body: some View {
        Chart(values, id: \.index) { point in
            LineMark(x: .value("Time", point.index), y: .value("Pulse", point.value))
                .interpolationMethod(.monotone)
                .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                .foregroundStyle(color)
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartXScale(domain: 0...max(values.count - 1, 1))
        .frame(height: 52)
        .accessibilityHidden(true)
    }
}
