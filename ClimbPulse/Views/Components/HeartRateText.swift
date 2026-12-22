//
//  HeartRateText.swift
//  ClimbPulse
//

import SwiftUI

/// A heart rate as the largest thing on the screen.
struct HeartRateText: View {
    /// Nil before there is one.
    let bpm: Int?
    
    @ScaledMetric(relativeTo: .largeTitle) private var size = 92
    
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(bpm.map(String.init) ?? "––")
                .font(.display(size: min(size, 130)))
                .contentTransition(.numericText(value: Double(bpm ?? 0)))
            Text("BPM")
                .font(.title2.weight(.semibold))
                .foregroundStyle(Color.inkSoft)
        }
        .foregroundStyle(Color.ink)
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .animation(.settle, value: bpm)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Heart rate")
        .accessibilityValue(bpm.map { "\($0) beats per minute" } ?? "Not found yet")
    }
}
