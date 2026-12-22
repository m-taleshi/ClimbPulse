//
//  TestTrendChart.swift
//  ClimbPulse
//

import Charts
import SwiftUI

/// All tests next to each other. Every test is one upright line from Before to After.
struct TestTrendChart: View {
    /// The newest first, as `Comparison.tests` returns them.
    let tests: [Comparison]
    @Binding var selection: Comparison?
    
    @State private var selectedNumber: Double?
    @Environment(\.dynamicTypeSize) private var typeSize
    
    /// As many as there is room for their dates. The older ones are to the left.
    private var visibleTests: Int { typeSize.isAccessibilitySize ? 3 : 7 }
    
    /// The oldest first, numbered from 1.
    private var numbered: [(number: Int, test: Comparison)] {
        Array(tests.reversed().enumerated()).map { ($0.offset + 1, $0.element) }
    }
    
    var body: some View {
        Chart {
            ForEach(numbered, id: \.test.id) { number, test in
                let isFaded = selection != nil && selection?.id != test.id
                RuleMark(
                    x: .value("Test", Double(number)),
                    yStart: .value("Before", test.first.bpm),
                    yEnd: .value("After", test.second.bpm)
                )
                .lineStyle(StrokeStyle(lineWidth: 4, lineCap: .round))
                .foregroundStyle(Color.hairline)
                
                ForEach(test.measurements) { measurement in
                    PointMark(x: .value("Test", Double(number)), y: .value("Heart rate", measurement.bpm))
                        .symbol((measurement.label ?? .resting).chartShape)
                        .symbolSize(130)
                        .foregroundStyle(measurement.color)
                        .opacity(isFaded ? 0.35 : 1)
                        .accessibilityLabel("\(measurement.label?.shortName ?? ""), \(measurement.timestamp.formatted(date: .abbreviated, time: .omitted))")
                        .accessibilityValue("\(measurement.bpm) beats per minute")
                }
            }
        }
        .chartYScale(domain: range)
        .chartXScale(domain: 0.5...Double(max(tests.count, 3)) + 0.5)
        .chartXSelection(value: $selectedNumber)
        .chartScrollableAxes(.horizontal)
        .chartXVisibleDomain(length: min(visibleTests, max(tests.count, 3)))
        .chartScrollPosition(initialX: Double(max(0, tests.count - visibleTests)) + 0.5)
        .chartXAxis {
            AxisMarks(values: numbered.map { Double($0.number) }) { value in
                AxisValueLabel(anchor: .top) {
                    if let number = value.as(Double.self), let test = numbered.first(where: { Double($0.number) == number })?.test {
                        Text(test.second.timestamp, format: .dateTime.day().month(.defaultDigits))
                            .foregroundStyle(Color.inkSoft)
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                AxisGridLine().foregroundStyle(Color.hairline)
                AxisValueLabel {
                    if let rate = value.as(Int.self) { Text("\(rate)").foregroundStyle(Color.inkSoft) }
                }
            }
        }
        .frame(height: 240)
        .chartTextSize()
        .onChange(of: selectedNumber) { _, number in
            guard let number else { return }
            selection = numbered.min { abs(Double($0.number) - number) < abs(Double($1.number) - number) }?.test
        }
        .sensoryFeedback(.selection, trigger: selection?.id)
    }
    
    private var range: ClosedRange<Int> {
        let rates = tests.flatMap(\.measurements).map(\.bpm)
        return (((rates.min() ?? 60) - 10) / 10 * 10)...(((rates.max() ?? 140) + 15) / 10 * 10)
    }
}

/// Names the two marks of the chart.
struct TestLegend: View {
    var body: some View {
        HStack(spacing: 18) {
            ForEach([RecordingLabel.before, .after], id: \.self) { label in
                HStack(spacing: 6) {
                    LabelMark(label: label)
                    Text(label.shortName)
                }
            }
        }
        .font(.subheadline)
        .foregroundStyle(Color.ink)
        .accessibilityHidden(true)
    }
}
