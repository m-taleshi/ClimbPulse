//
//  ActivityFacts.swift
//  ClimbPulse
//

import SwiftUI

/// Time, height, power and effort of an activity. What was not measured is left out.
struct ActivityFacts: View {
    let activity: Activity
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(spacing: 0) {
                LabeledContent("Time", value: activity.duration.inWords)
                if let height = activity.height {
                    LabeledContent("Height climbed", value: height.inMeters)
                }
                if let power = activity.climbingPower {
                    LabeledContent("Climbing power", value: "\(Int(power.rounded())) W")
                }
                if let effort = activity.effort {
                    LabeledContent("How it felt", value: "\(effort) of 10")
                }
            }
            .labeledContentStyle(FactStyle())
            if activity.climbingPower != nil {
                Text("Climbing power is your weight lifted by the height, over the time.")
                    .font(.subheadline)
                    .foregroundStyle(Color.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// The time of a test with a stopwatch, for a line under its heart rates.
struct ActivityTimeLabel: View {
    let comparison: Comparison
    
    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "stopwatch").imageScale(.small)
            Text(comparison.activityTime)
        }
        .monospacedDigit()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Activity")
        .accessibilityValue(comparison.activityTime)
    }
}
