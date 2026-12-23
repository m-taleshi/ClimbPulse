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
    /// The test that is touched, or was touched last.
    @Binding var selection: UUID?
    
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
                line(of: test, at: Double(number))
                points(of: test, at: Double(number))
            }
        }
        .chartYScale(domain: range)
        .chartXScale(domain: 0.5...lastPlace)
        .chartXSelection(value: $selectedNumber)
        .chartScrollableAxes(.horizontal)
        .chartXVisibleDomain(length: min(visibleTests, max(tests.count, 3)))
        .chartScrollPosition(initialX: firstVisiblePlace)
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
            selection = numbered.min { abs(Double($0.number) - number) < abs(Double($1.number) - number) }?.test.id
        }
        .sensoryFeedback(.selection, trigger: selection)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Chart of your tests")
        .accessibilityValue("\(tests.count) tests, with every value in the list below")
    }
    
    // In small pieces. As one expression, the chart takes the compiler of Xcode 26 too long.
    
    private func line(of test: Comparison, at place: Double) -> some ChartContent {
        RuleMark(
            x: .value("Test", place),
            yStart: .value("Before", test.first.bpmAtStart),
            yEnd: .value("After", test.second.bpmAtStart)
        )
        .lineStyle(StrokeStyle(lineWidth: 4, lineCap: .round))
        .foregroundStyle(Color.hairline)
    }
    
    private func points(of test: Comparison, at place: Double) -> some ChartContent {
        let isPale: Bool = selection != test.id && tests.contains { $0.id == selection }
        return ForEach(test.measurements) { measurement in
            // A Resting measurement that a test begins with is its Before.
            point(of: measurement, as: measurement.id == test.first.id ? .before : .after, at: place)
                .opacity(isPale ? 0.35 : 1)
        }
    }
    
    private func point(of measurement: Measurement, as label: RecordingLabel, at place: Double) -> some ChartContent {
        PointMark(x: .value("Test", place), y: .value("Heart rate", measurement.bpmAtStart))
            .symbol(label.chartShape)
            .symbolSize(130)
            .foregroundStyle(label.color)
    }
    
    private var lastPlace: Double { Double(max(tests.count, 3)) + 0.5 }
    private var firstVisiblePlace: Double { Double(max(0, tests.count - visibleTests)) + 0.5 }
    
    private var range: ClosedRange<Int> {
        let rates: [Int] = tests.flatMap(\.measurements).map(\.bpmAtStart)
        let lowest: Int = (rates.min() ?? 60) - 10
        let highest: Int = (rates.max() ?? 140) + 15
        return (lowest / 10 * 10)...(highest / 10 * 10)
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
