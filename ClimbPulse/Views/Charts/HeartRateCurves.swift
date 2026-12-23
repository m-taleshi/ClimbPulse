//
//  HeartRateCurves.swift
//  ClimbPulse
//

import Charts
import SwiftUI

/// How the heart rate moved during one or more measurements. Touch the chart to read the values.
struct HeartRateCurves: View {
    struct Curve: Identifiable {
        let id: UUID
        let title: String
        let color: Color
        /// Tells two measurements with the same label, and so the same color, apart.
        var isDashed = false
        /// Seconds.
        let duration: TimeInterval
        let points: [Point]
        
        /// "61 to 63 BPM"
        var range: String {
            let rates = points.map { Int($0.rate.rounded()) }
            guard let low = rates.min(), let high = rates.max() else { return "" }
            return low == high ? "\(low) BPM" : "\(low) to \(high) BPM"
        }
    }
    
    struct Point: Identifiable {
        let second: Double
        let rate: Double
        var id: Double { second }
    }
    
    private(set) var curves: [Curve]
    private let height: ClosedRange<CGFloat>
    
    @State private var selection: Double?
    @Environment(\.dynamicTypeSize) private var typeSize
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            readout
            chart
        }
    }
    
    // MARK: - Parts
    
    /// The touched values, or how far the heart rate moved. The height stays the same.
    private var readout: some View {
        Group {
            if let second = touched.first?.point.second {
                HStack(alignment: .firstTextBaseline, spacing: 14) {
                    ForEach(touched, id: \.curve.id) { curve, point in
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Circle().fill(curve.color).frame(width: 10, height: 10)
                            Text(curve.title).foregroundStyle(Color.inkSoft)
                            Text("\(Int(point.rate.rounded()))").font(.headline).monospacedDigit()
                        }
                    }
                    Text("BPM at \(Int(second)) s").foregroundStyle(Color.inkSoft)
                }
            } else {
                Text(curves.map { curves.count == 1 ? $0.range : "\($0.title) \($0.range)" }.joined(separator: ", "))
                    .foregroundStyle(Color.inkSoft)
            }
        }
        .font(.subheadline)
        .foregroundStyle(Color.ink)
        .lineLimit(typeSize.isAccessibilitySize ? 3 : 1)
        .minimumScaleFactor(0.7)
        .frame(minHeight: 24)
    }
    
    private var chart: some View {
        Chart {
            ForEach(curves) { curve in
                ForEach(curve.points) { point in
                    LineMark(
                        x: .value("Time", point.second),
                        y: .value("Heart rate", point.rate),
                        series: .value("Measurement", curve.id.uuidString)
                    )
                    .interpolationMethod(.monotone)
                    .foregroundStyle(curve.color)
                    .lineStyle(StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round, dash: curve.isDashed ? [1, 9] : []))
                }
            }
            if curves.count > 1 {
                ForEach(curves) { curve in
                    name(of: curve)
                }
            }
            if let second = touched.first?.point.second {
                RuleMark(x: .value("Time", second))
                    .lineStyle(StrokeStyle(lineWidth: 1))
                    .foregroundStyle(Color.inkSoft)
            }
            ForEach(touched, id: \.curve.id) { curve, point in
                PointMark(x: .value("Time", point.second), y: .value("Heart rate", point.rate))
                    .symbolSize(140)
                    .foregroundStyle(curve.color)
            }
        }
        .chartYScale(domain: rateRange)
        .chartXScale(domain: 0...axis.duration)
        .chartXSelection(value: $selection)
        .chartXAxis {
            AxisMarks(values: axis.marks) { value in
                AxisGridLine().foregroundStyle(Color.hairline)
                AxisValueLabel(anchor: .top, collisionResolution: .disabled) {
                    if let second = value.as(Double.self) {
                        Text("\(Int(second))").foregroundStyle(Color.inkSoft)
                    }
                }
            }
        }
        .chartXAxisLabel(position: .bottom, alignment: .center) {
            Text("Seconds").foregroundStyle(Color.inkSoft)
        }
        .chartYAxisLabel(position: .topLeading, spacing: 6) {
            Text("BPM").foregroundStyle(Color.inkSoft)
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                AxisGridLine().foregroundStyle(Color.hairline)
                AxisValueLabel {
                    if let rate = value.as(Double.self) {
                        Text("\(Int(rate))").foregroundStyle(Color.inkSoft)
                    }
                }
            }
        }
        .frame(minHeight: height.lowerBound, idealHeight: height.upperBound, maxHeight: height.upperBound)
        .chartTextSize()
        .sensoryFeedback(.selection, trigger: touched.first?.point.second)
    }
    
    /// Above its curve. When the curves are close, the lower one has its name below.
    private func name(of curve: Curve) -> some ChartContent {
        let end: KeyPath<[Point], Point?> = isNamedAtStart ? \.first : \.last
        let rate: Double = curve.points[keyPath: end]?.rate ?? 0
        let isLowerOfTwoClose: Bool = gap(at: end) < smallestGap && curves.contains { ($0.points[keyPath: end]?.rate ?? 0) > rate }
        return PointMark(x: .value("Time", isNamedAtStart ? 0 : axis.duration), y: .value("Heart rate", rate))
            .symbolSize(0)
            .annotation(position: isLowerOfTwoClose ? .bottom : .top, alignment: isNamedAtStart ? .leading : .trailing, spacing: 8) {
                Text(curve.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.ink)
            }
            .accessibilityHidden(true)
    }
    
    // MARK: - Values
    
    private var allPoints: [Point] { curves.flatMap(\.points) }
    
    /// The value of each curve at the touched second. A shorter recording has none at the end.
    private var touched: [(curve: Curve, point: Point)] {
        guard let second = selection?.rounded() else { return [] }
        return curves.compactMap { curve in
            curve.points.first { $0.second == second }.map { (curve, $0) }
        }
    }
    
    /// The names stand at the end of the curves, or at their start when the heart slowed down so
    /// much that they are close at the end.
    private var isNamedAtStart: Bool {
        gap(at: \.last) < min(gap(at: \.first), smallestGap)
    }
    
    /// Between two curves with a name in between.
    private var smallestGap: Double { (rateRange.upperBound - rateRange.lowerBound) * 0.35 }
    
    private func gap(at end: KeyPath<[Point], Point?>) -> Double {
        let rates = curves.compactMap { $0.points[keyPath: end]?.rate }
        return (rates.max() ?? 0) - (rates.min() ?? 0)
    }
    
    /// With room for the names of the curves.
    private var rateRange: ClosedRange<Double> {
        let rates = allPoints.map(\.rate)
        let (low, high) = (rates.min() ?? 60, rates.max() ?? 100)
        let room = max((high - low) * 0.16, 8)
        return ((low - room) / 10).rounded(.down) * 10...((high + room) / 10).rounded(.up) * 10
    }
    
    private var axis: TimeAxis {
        TimeAxis(duration: curves.map(\.duration).max() ?? 30)
    }
}

extension HeartRateCurves {
    /// Both recordings on top of each other, each from its first second.
    /// - Parameter height: On a page of paper it depends on the other content.
    init(_ comparison: Comparison, height: ClosedRange<CGFloat> = 220...220) {
        self.height = height
        curves = comparison.measurements.map { Curve($0, title: comparison.name(of: $0)) }
        curves[1].isDashed = comparison.first.color == comparison.second.color
    }
    
    init(_ measurement: Measurement, height: ClosedRange<CGFloat> = 220...220) {
        self.height = height
        curves = [Curve(measurement, title: "Heart rate")]
    }
}

private extension HeartRateCurves.Curve {
    /// Measurements from early versions of the app only have their average. It is drawn as a flat line.
    init(_ measurement: Measurement, title: String) {
        id = measurement.id
        self.title = title
        color = measurement.color
        duration = measurement.duration
        let rates = (measurement.heartRates ?? []).enumerated().compactMap { second, rate in
            rate.map { HeartRateCurves.Point(second: Double(second), rate: $0) }
        }
        points = rates.count > 1 ? rates : (0...max(Int(measurement.duration), 1)).map {
            HeartRateCurves.Point(second: Double($0), rate: Double(measurement.bpm))
        }
    }
}
