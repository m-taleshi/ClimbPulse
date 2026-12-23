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
        .toolbar { ShareReportButton(report: Report(comparison)) }
    }
}

/// The content of a comparison: the staircase, how hard the activity was, and every beat.
struct ComparisonPage<Questions: View>: View {
    let comparison: Comparison
    /// Optional questions after a test, below its main result.
    @ViewBuilder let questions: Questions
    
    @AppStorage(ProfileKey.birthDate) private var birthDate: Double?
    
    var body: some View {
        let intensity = comparison.isTest ? try? comparison.intensity(birthDate: birthDate).get() : nil
        VStack(alignment: .leading, spacing: Metrics.section) {
            StairChart(comparison, highest: intensity?.roundedHighest)
            IntensityText(comparison: comparison)
            questions
            PageSection(title: "From beat to beat") {
                BeatViolins(comparison, intensity: intensity)
                    .id(intensity)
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
        }
        .foregroundStyle(Color.ink)
    }
}
