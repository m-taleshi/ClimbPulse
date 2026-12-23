//
//  ReportPage.swift
//  ClimbPulse
//

import SwiftUI

/// The page of a report. Its size is fixed, so everything on it has to fit any recording.
struct ReportPage: View {
    let report: Report
    
    /// The page is laid out this much larger than the paper. Text that is right on a phone would
    /// be too large in print.
    static let scale: CGFloat = 1.35
    
    private let columns: CGFloat = 40
    
    var body: some View {
        VStack(alignment: .leading, spacing: 30) {
            header
            HStack(alignment: .top, spacing: columns) {
                ForEach(report.measurements) { ReportHeadline(measurement: $0, name: name(of: $0)) }
            }
            if let comparison = report.comparison {
                result(of: comparison)
                ReportSection(title: "From beat to beat") {
                    BeatViolins(comparison, height: 300, isStill: true)
                }
                ReportSection(title: "During the recordings") {
                    HeartRateCurves(comparison, height: 190)
                }
            } else if let measurement = report.measurements.first {
                ReportSection(title: "Heart rate") { HeartRateCurves(measurement, height: 190) }
                ReportSection(title: "Pulse, ten seconds in each row") { PulsePaper(measurement, height: 440) }
            }
            Spacer(minLength: 0)
            footer
        }
        .foregroundStyle(Color.ink)
        .padding(56)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.white)
    }
    
    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("ClimbPulse").font(.display(.title))
            Spacer()
            Text(report.date.formatted(date: .long, time: .shortened)).foregroundStyle(Color.inkSoft)
        }
        .padding(.bottom, 10)
        .overlay(alignment: .bottom) { Color.ink.frame(height: 2) }
    }
    
    /// How hard the activity was, and what is known about it.
    private func result(of comparison: Comparison) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if let intensity = report.intensity {
                Text("\(intensity) for the heart, estimated from the age").font(.title3.weight(.semibold))
            }
            Text(facts(of: comparison)).foregroundStyle(Color.inkSoft)
        }
    }
    
    private func facts(of comparison: Comparison) -> String {
        let height = comparison.activity?.height.map { "\($0.inMeters) climbed" }
        let effort = comparison.activity?.effort.map { "felt like \($0) of 10" }
        return [comparison.activityTime, height, effort, comparison.second.note].compactMap { $0 }.joined(separator: " · ")
    }
    
    private var footer: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let last = report.measurements.last {
                Text("Recorded with the camera and the flash of an \(last.deviceModel).")
            }
            Text("ClimbPulse is a research app and not a medical device.")
        }
        .font(.footnote)
        .foregroundStyle(Color.inkSoft)
    }
    
    private func name(of measurement: Measurement) -> String {
        report.comparison?.name(of: measurement) ?? measurement.label?.name ?? "Heart rate"
    }
}

/// The name and the result of a measurement.
private struct ReportHeadline: View {
    let measurement: Measurement
    let name: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(name).font(.headline)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(measurement.bpm, format: .number).font(.display(size: 44))
                Text("BPM").font(.title3.weight(.semibold)).foregroundStyle(Color.inkSoft)
            }
            QualityLabel(quality: measurement.quality)
                .font(.subheadline)
                .foregroundStyle(Color.inkSoft)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct ReportSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.display(.title3))
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
