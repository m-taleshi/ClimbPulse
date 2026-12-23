//
//  TestRow.swift
//  ClimbPulse
//

import SwiftUI

/// One test in the list, with its own small staircase.
struct TestRow: View {
    let test: Comparison
    
    @AppStorage(ProfileKey.birthDate) private var birthDate: Double?
    @Environment(\.dynamicTypeSize) private var typeSize
    
    var body: some View {
        HStack(spacing: 16) {
            if !typeSize.isAccessibilitySize {
                StairGlyph(values: test.measurements.map(\.bpmAtStart))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("\(test.first.bpmAtStart) → \(test.second.bpmAtStart) BPM")
                    .font(.headline)
                    .monospacedDigit()
                    .foregroundStyle(Color.ink)
                if let intensity { Text(intensity).foregroundStyle(Color.ink) }
                FlowLayout(spacing: 12, lineSpacing: 2) {
                    Text(test.second.timestamp.relativeDay)
                    ActivityTimeLabel(comparison: test)
                }
                .foregroundStyle(Color.inkSoft)
                if let note = test.second.note {
                    Text(note)
                        .foregroundStyle(Color.inkSoft)
                        .lineLimit(1)
                }
            }
            .font(.subheadline)
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.inkSoft)
        }
        .padding(.vertical, 14)
        .overlay(alignment: .bottom) { Color.hairline.frame(height: 1) }
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(test.second.timestamp.relativeDay)
        .accessibilityValue(spokenResult)
        .accessibilityAddTraits(.isButton)
    }
    
    private var intensity: String? { test.intensityWords(birthDate: birthDate) }
    
    private var spokenResult: String {
        ["Before \(test.first.bpmAtStart), After \(test.second.bpmAtStart) beats per minute", intensity, test.activityTime, test.second.note]
            .compactMap { $0 }
            .joined(separator: ", ")
    }
}
