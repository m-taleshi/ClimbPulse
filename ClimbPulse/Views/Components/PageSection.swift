//
//  PageSection.swift
//  ClimbPulse
//

import SwiftUI

/// A part of a page with its title.
struct PageSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title)
                .font(.display(.title3))
                .foregroundStyle(Color.ink)
                .accessibilityAddTraits(.isHeader)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A name on the left and its value on the right, or below it when the text is large.
struct FactStyle: LabeledContentStyle {
    func makeBody(configuration: Configuration) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: 16) {
                configuration.label.foregroundStyle(Color.inkSoft)
                Spacer(minLength: 0)
                configuration.content.foregroundStyle(Color.ink)
            }
            VStack(alignment: .leading, spacing: 2) {
                configuration.label.foregroundStyle(Color.inkSoft)
                configuration.content.foregroundStyle(Color.ink)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 10)
        .overlay(alignment: .bottom) { Color.hairline.frame(height: 1) }
        .accessibilityElement(children: .combine)
    }
}

/// How and when a measurement was recorded.
struct RecordingFacts: View {
    let measurement: Measurement
    
    var body: some View {
        VStack(spacing: 0) {
            LabeledContent("Duration", value: "\(measurement.duration.formatted(.number.precision(.fractionLength(1)))) seconds")
            LabeledContent("Sample Rate", value: "\(measurement.sampleRate.formatted(.number.precision(.fractionLength(1)))) Hz")
            LabeledContent("Recorded", value: measurement.formattedDate)
            LabeledContent("Device", value: measurement.deviceModel)
        }
        .labeledContentStyle(FactStyle())
    }
}
