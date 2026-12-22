//
//  ComparisonView.swift
//  ClimbPulse
//

import SwiftUI

/// Two measurements side by side.
struct ComparisonView: View {
    let comparison: Comparison
    
    var body: some View {
        ScrollView {
            ComparisonPage(comparison: comparison) {}
                .readableColumn()
                .padding(.vertical, 8)
        }
        .pageBackground()
        .navigationTitle(comparison.second.timestamp.relativeDayAndTime)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ShareLink(item: comparison.shareText) }
    }
}

/// The content of a comparison: the staircase, what changed, and how the pulse looked.
struct ComparisonPage<Questions: View>: View {
    let comparison: Comparison
    /// Optional questions after a test, below its main result.
    @ViewBuilder let questions: Questions
    
    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.section) {
            StairChart(comparison)
            ChangeText(comparison: comparison)
            questions
            PageSection(title: "Heart rate in each recording") {
                HeartRateCurves(comparison)
            }
            PageSection(title: comparison.activity == nil ? "Time between" : "Activity") {
                if let activity = comparison.activity {
                    ActivityFacts(activity: activity)
                } else {
                    Text("\(comparison.timeBetween.inWords) from the end of the first recording to the start of the second.")
                        .foregroundStyle(Color.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            PageSection(title: "Five seconds of each pulse") {
                VStack(alignment: .leading, spacing: 18) {
                    ForEach(comparison.measurements) { measurement in
                        PulseRow(measurement: measurement, name: comparison.name(of: measurement))
                    }
                }
            }
        }
        .foregroundStyle(Color.ink)
    }
}

/// The difference: a large signed number and what it means.
private struct ChangeText: View {
    let comparison: Comparison
    
    @Environment(\.dynamicTypeSize) private var typeSize
    
    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 16))
        layout {
            Text(signedChange)
                .font(.display(.largeTitle))
                .fixedSize()
            VStack(alignment: .leading, spacing: 2) {
                Text("\(comparison.name(of: comparison.first)) to \(comparison.name(of: comparison.second))")
                    .font(.headline)
                Text("\(comparison.first.bpm) to \(comparison.second.bpm) BPM, \(share). \(time)")
                    .foregroundStyle(Color.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }
    
    private var signedChange: String {
        let change = comparison.change
        return change > 0 ? "+\(change)" : change < 0 ? "−\(-change)" : "0"
    }
    
    private var share: String {
        let share = abs(comparison.changeShare).wholePercent
        return comparison.change >= 0 ? "\(share) higher" : "\(share) lower"
    }
    
    private var time: String {
        comparison.activity == nil
            ? "\(comparison.activityTime) them."
            : "The activity took \(comparison.activityTime)."
    }
}

/// The start of a pulse recording. Beats that are closer together mean a faster heart.
private struct PulseRow: View {
    let measurement: Measurement
    let name: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(name).font(.headline)
                Spacer()
                Text("\(measurement.bpm) BPM")
                    .monospacedDigit()
                    .foregroundStyle(Color.inkSoft)
            }
            PulseExcerpt(measurement: measurement)
            if let note = measurement.note {
                Text(note)
                    .font(.subheadline)
                    .foregroundStyle(Color.inkSoft)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
