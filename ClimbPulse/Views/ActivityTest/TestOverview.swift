//
//  TestOverview.swift
//  ClimbPulse
//

import SwiftUI

/// What will happen, before the first measurement.
struct TestOverview: View {
    let onBegin: () -> Void
    let onClose: () -> Void
    
    @AppStorage(RecordingLength.key) private var length = RecordingLength.usual
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("Before & After")
                    .font(.display(.largeTitle))
                    .accessibilityAddTraits(.isHeader)
                StairChart.example(height: 180)
                VStack(alignment: .leading, spacing: 22) {
                    StepRow(
                        symbol: RecordingLabel.before.symbol, color: .stageBefore, title: "Before",
                        text: "Stand or sit still, and measure for \(length.name)."
                    )
                    StepRow(
                        symbol: "stopwatch", color: .ink, title: "Your activity",
                        text: "Climb stairs, walk, run, or train. ClimbPulse keeps the time."
                    )
                    StepRow(
                        symbol: RecordingLabel.after.symbol, color: .stageAfter, title: "After",
                        text: "Measure again right away, while your heart is still fast."
                    )
                }
                Text("Stop if you feel unwell. If you have a heart condition or doubts about exercise, ask a doctor first.")
                    .font(.subheadline)
                    .foregroundStyle(Color.inkSoft)
            }
            .foregroundStyle(Color.ink)
            .readableColumn()
            .padding(.vertical, 12)
        }
        .closeBar(onClose: onClose)
        .bottomActions {
            ActionButton(title: "Measure Before", symbol: "heart.fill", action: onBegin)
        }
    }
}

private struct StepRow: View {
    let symbol: String
    let color: Color
    let title: String
    let text: String
    
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 16) {
            Image(systemName: symbol)
                .font(.title3.weight(.semibold))
                .foregroundStyle(color)
                .frame(width: 30)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(text)
                    .foregroundStyle(Color.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    TestOverview(onBegin: {}, onClose: {})
        .background(Color.paper)
}
