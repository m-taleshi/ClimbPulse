//
//  BeatViolins.swift
//  ClimbPulse
//

import Charts
import SwiftUI

/// The heart rate from beat to beat in both measurements of a comparison, as two violins side by side.
struct BeatViolins: View {
    private struct Side: Identifiable {
        let id: UUID
        let name: String
        let label: RecordingLabel?
        let color: Color
        /// The heart rate that the comparison is about.
        let bpm: Int
        let beats: BeatRates
        let violin: Violin
        /// The place of its middle on the x axis.
        let middle: Double
        
        /// "53 to 67 BPM"
        var range: String? {
            guard let low = beats.rates.min(), let high = beats.rates.max() else { return nil }
            return "\(Int(low.rounded())) to \(Int(high.rounded())) BPM"
        }
        
        /// Why its beats are not shown.
        var whyHidden: String {
            beats.areFew ? "too few beats to show them one by one" : "single beats cannot be told apart"
        }
    }
    
    /// Where a level of intensity begins.
    private struct Limit: Identifiable {
        let level: Intensity.Level
        let rate: Double
        var id: Intensity.Level { level }
    }
    
    private let sides: [Side]
    private let limits: [Limit]
    /// Of the recordings, that the thick lines are from.
    private let part: String
    private let height: ClosedRange<CGFloat>
    
    /// The dots begin on the line of their violin and spread from there.
    @State private var isOpen: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    private let halfWidth = 0.31
    
    /// - Parameters:
    ///   - intensity: Adds the heart rates at which the activity was light, moderate and so on.
    ///   - height: On a page of paper it depends on the other content.
    ///   - isStill: Draws the finished plot at once, for a page of paper.
    init(
        _ comparison: Comparison, intensity: Intensity? = nil,
        height: ClosedRange<CGFloat> = 320...320, isStill: Bool = false
    ) {
        sides = comparison.measurements.enumerated().map { index, measurement in
            let beats = BeatRates(measurement)
            return Side(
                id: measurement.id, name: comparison.name(of: measurement), label: measurement.label,
                color: measurement.color, bpm: measurement.bpmAtStart, beats: beats,
                violin: Violin(beats.areClear ? beats.rates : [], smallestBandwidth: 1),
                middle: Double(index) + 0.4
            )
        }
        part = if !comparison.isAboutTheStart {
            "whole recording"
        } else if comparison.measurements.allSatisfy(\.isStartKnown) {
            "first 30 seconds"
        } else {
            "first 30 seconds, or the whole recording if they could not be read"
        }
        self.height = height
        _isOpen = State(initialValue: isStill)
        let highestValue = sides.flatMap { $0.violin.edges.map(\.value) + [Double($0.bpm)] }.max() ?? 0
        limits = intensity.map { intensity in
            Intensity.Level.allCases.dropFirst()
                .map { Limit(level: $0, rate: intensity.heartRate(at: $0)) }
                .filter { $0.rate < highestValue }
        } ?? []
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            chart
            Text(caption)
                .font(.subheadline)
                .foregroundStyle(Color.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
        .onAppear {
            withAnimation(reduceMotion ? nil : .settle.delay(0.15)) { isOpen = true }
        }
    }
    
    // MARK: - Parts
    
    private var chart: some View {
        Chart {
            ForEach(limits) { limit in
                line(of: limit)
            }
            ForEach(sides) { side in
                shape(of: side)
                dots(of: side)
                average(of: side)
            }
        }
        .chartXScale(domain: 0...Double(sides.count))
        .chartYScale(domain: rateRange)
        .chartXAxis {
            AxisMarks(values: sides.map(\.middle)) { value in
                AxisValueLabel(anchor: .top, collisionResolution: .disabled) {
                    if let side = sides.dropFirst(value.index).first { name(of: side) }
                }
            }
        }
        .chartYAxisLabel(position: .topLeading, spacing: 6) {
            Text("BPM").foregroundStyle(Color.inkSoft)
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 6)) { value in
                AxisGridLine().foregroundStyle(limits.isEmpty ? Color.hairline : .clear)
                AxisValueLabel {
                    if let rate = value.as(Double.self) {
                        Text("\(Int(rate))").foregroundStyle(Color.inkSoft)
                    }
                }
            }
        }
        .frame(minHeight: height.lowerBound, idealHeight: height.upperBound, maxHeight: height.upperBound)
        .chartTextSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Heart rate from beat to beat")
        .accessibilityValue(spokenValues)
    }
    
    /// The name stands above its line, in the free space over the slower heart rate.
    private func line(of limit: Limit) -> some ChartContent {
        RuleMark(y: .value("Heart rate", limit.rate))
            .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
            .foregroundStyle(Color.inkSoft.opacity(0.5))
            .annotation(position: .top, alignment: .leading, spacing: 1) {
                Text("\(limit.level.capitalizedName) from \(Int(limit.rate.rounded()))")
                    .font(.caption)
                    .foregroundStyle(Color.inkSoft)
                    // Away from the numbers of the axis.
                    .padding(.leading, 8)
            }
    }
    
    private func shape(of side: Side) -> some ChartContent {
        ForEach(side.violin.edges, id: \.value) { edge in
            AreaMark(
                xStart: .value("Beats", side.middle - width(edge.width)),
                xEnd: .value("Beats", side.middle + width(edge.width)),
                y: .value("Heart rate", edge.value),
                series: .value("Measurement", side.id.uuidString)
            )
            .foregroundStyle(side.color.opacity(0.22))
        }
    }
    
    private func dots(of side: Side) -> some ChartContent {
        ForEach(Array(side.violin.dots.enumerated()), id: \.offset) { _, dot in
            PointMark(x: .value("Beats", side.middle + width(dot.offset)), y: .value("Heart rate", dot.value))
                .symbolSize(side.violin.dots.count > 120 ? 10 : 22)
                .foregroundStyle(side.color.opacity(0.75))
        }
    }
    
    /// The heart rate that the comparison is about. It is there too when the beats are not clear.
    @ChartContentBuilder
    private func average(of side: Side) -> some ChartContent {
        RuleMark(
            xStart: .value("Beats", side.middle - halfWidth), xEnd: .value("Beats", side.middle + halfWidth),
            y: .value("Heart rate", side.bpm)
        )
        .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round))
        .foregroundStyle(Color.ink)
        .annotation(position: .trailing, spacing: 6) {
            Text(side.bpm, format: .number)
                .font(.headline)
                .foregroundStyle(Color.ink)
        }
    }
    
    private func name(of side: Side) -> some View {
        VStack(spacing: 2) {
            HStack(spacing: 5) {
                if let label = side.label { LabelMark(label: label) }
                // A person can type a label of any length.
                Text(side.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.ink)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let range = side.range, side.beats.areClear {
                Text(range).font(.caption).foregroundStyle(Color.inkSoft)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: 140)
        .padding(.top, 4)
    }
    
    // MARK: - Values
    
    private func width(_ share: Double) -> Double { isOpen ? share * halfWidth : 0 }
    
    private var rateRange: ClosedRange<Double> {
        let rates = sides.flatMap { $0.violin.edges.map(\.value) + [Double($0.bpm)] }
        let (low, high) = (rates.min() ?? 60, rates.max() ?? 100)
        return ((low - 2) / 10).rounded(.down) * 10...((high + 2) / 10).rounded(.up) * 10
    }
    
    private var caption: String {
        let hidden = sides.filter { !$0.beats.areClear }
        let reasons = hidden.map { "\($0.name): \($0.whyHidden)." }
        guard hidden.count < sides.count else { return reasons.joined(separator: " ") }
        
        var texts = [
            "Each dot is the heart rate from one beat to the next.",
            "The thick line is the \(part)."
        ]
        texts += reasons
        if sides.contains(where: { $0.beats.areClear && $0.beats.unclear > 0 }) { texts.append("Unclear beats are left out.") }
        if !limits.isEmpty { texts.append("The dashed lines are estimates from your age and your heart rate before.") }
        texts.append("Noise, or a heart that slows down, makes a shape taller.")
        return texts.joined(separator: " ")
    }
    
    private var spokenValues: String {
        sides.map { side in
            guard side.beats.areClear, let range = side.range else { return "\(side.name): \(side.whyHidden)" }
            return "\(side.name): \(side.beats.rates.count) beats, \(range)"
        }
        .joined(separator: ". ")
    }
}

extension BeatRates {
    init(_ measurement: Measurement) {
        self.init(
            values: measurement.ppgData, duration: measurement.duration,
            bpm: measurement.bpm, heartRates: measurement.heartRates ?? []
        )
    }
}
