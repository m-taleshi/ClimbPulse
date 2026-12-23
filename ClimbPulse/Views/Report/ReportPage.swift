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
    
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            header
            content.frame(maxHeight: .infinity, alignment: .top)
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
            Text(report.date.formatted(date: .abbreviated, time: .omitted)).foregroundStyle(Color.inkSoft)
        }
        .padding(.bottom, 10)
        .overlay(alignment: .bottom) { Color.ink.frame(height: 2) }
        .fixedSize(horizontal: false, vertical: true)
    }
    
    /// The plots share the height that the texts leave on this paper.
    private var content: some View {
        VStack(alignment: .leading, spacing: 26) {
            HStack(alignment: .top, spacing: 40) {
                ForEach(report.measurements) { measurement in
                    ReportHeadline(
                        measurement: measurement, bpm: bpm(of: measurement), name: name(of: measurement), day: report.date
                    )
                }
            }
            if let comparison = report.comparison {
                result(of: comparison)
                ReportSection(title: "From beat to beat") {
                    BeatViolins(comparison, height: 135...320, isStill: true)
                }
                .layoutPriority(1)
                ReportSection(title: "During the recordings, mean of 10 seconds") {
                    HeartRateCurves(comparison, height: 120...200)
                }
            } else if let measurement = report.measurements.first {
                ReportSection(title: "Heart rate, mean of 10 seconds") {
                    HeartRateCurves(measurement, height: 120...200)
                }
                ReportSection(title: "Pulse, ten seconds in each row") {
                    PulsePaper(measurement, height: 440)
                }
                .layoutPriority(1)
            }
        }
    }
    
    /// How hard the activity was, and what is known about it.
    private func result(of comparison: Comparison) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if let intensity = report.intensity {
                Text("\(intensity) for the heart").font(.title3.weight(.semibold))
                Text("A rough estimate from both heart rates and the age.").foregroundStyle(Color.inkSoft)
            }
            Text(facts(of: comparison)).foregroundStyle(Color.inkSoft)
            if let start = comparison.startText { Text(start).foregroundStyle(Color.inkSoft) }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
    
    private func facts(of comparison: Comparison) -> String {
        let height = comparison.activity?.height.map { "\($0.inMeters) climbed" }
        let effort = comparison.activity?.effort.map { "felt like \($0) of 10" }
        return [comparison.activityTime, height, effort].compactMap { $0 }.joined(separator: " · ")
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
        .fixedSize(horizontal: false, vertical: true)
    }
    
    /// In a comparison, the same numbers as in the app.
    private func bpm(of measurement: Measurement) -> Int {
        report.comparison == nil ? measurement.bpm : measurement.bpmAtStart
    }
    
    /// "After", or "Second, Resting" for two measurements with the same label.
    private func name(of measurement: Measurement) -> String {
        let label = measurement.label?.name
        guard let name = report.comparison?.name(of: measurement) else { return label ?? "Heart rate" }
        guard let label, measurement.label?.shortName != name else { return name }
        return "\(name), \(label)"
    }
}

/// The name, the time, the result and the note of a measurement.
private struct ReportHeadline: View {
    let measurement: Measurement
    let bpm: Int
    let name: String
    /// The day at the top of the page.
    let day: Date
    
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(name).font(.headline).lineLimit(2)
                Text(time).foregroundStyle(Color.inkSoft).layoutPriority(1)
            }
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(bpm, format: .number).font(.display(size: 44))
                Text("BPM").font(.title3.weight(.semibold)).foregroundStyle(Color.inkSoft)
            }
            QualityLabel(quality: measurement.quality)
                .font(.subheadline)
                .foregroundStyle(Color.inkSoft)
            if let note = measurement.note {
                Text(note).lineLimit(6).padding(.top, 6)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    /// With the date when it was another day.
    private var time: String {
        let isThatDay = Calendar.current.isDate(measurement.timestamp, inSameDayAs: day)
        return measurement.timestamp.formatted(date: isThatDay ? .omitted : .abbreviated, time: .shortened)
    }
}

private struct ReportSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.display(.title3)).fixedSize(horizontal: false, vertical: true)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
