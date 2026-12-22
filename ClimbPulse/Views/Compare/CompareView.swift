//
//  CompareView.swift
//  ClimbPulse
//
//  All tests over time, and any other two measurements side by side.
//

import SwiftUI

struct CompareView: View {
    @Environment(MeasurementStore.self) private var store
    @State private var selection: Comparison?
    @State private var isChoosing = false
    @Environment(\.dynamicTypeSize) private var typeSize
    
    var body: some View {
        let tests = Comparison.tests(in: store.measurements)
        NavigationStack {
            Group {
                if tests.isEmpty {
                    EmptyPage(
                        title: "No Tests Yet", symbol: "stairs",
                        text: "Measure before and after an activity, and both appear here side by side."
                    ) {
                        if store.measurements.count > 1 { chooseButton }
                    }
                } else {
                    page(tests)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .pageBackground()
            .pageTitle("Compare")
            .sheet(isPresented: $isChoosing) { MeasurementPickerView() }
        }
    }
    
    private func page(_ tests: [Comparison]) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.section) {
                if tests.count > 1 {
                    VStack(alignment: .leading, spacing: 14) {
                        TestLegend()
                        TestTrendChart(tests: tests, selection: $selection)
                        Text(chartText(tests))
                            .foregroundStyle(Color.inkSoft)
                            .lineLimit(typeSize.isAccessibilitySize ? 5 : 2, reservesSpace: true)
                    }
                }
                PageSection(title: tests.count == 1 ? "Your test" : "Your \(tests.count) tests") {
                    VStack(spacing: 0) {
                        ForEach(tests) { test in
                            NavigationLink {
                                ComparisonView(comparison: test)
                            } label: {
                                TestRow(test: test)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                chooseButton
            }
            .readableColumn()
            .padding(.vertical, 8)
        }
    }
    
    /// The touched test, or how to read the chart.
    private func chartText(_ tests: [Comparison]) -> String {
        guard let test = selection, tests.contains(test) else {
            return "Each line is one test, from Before up to After. Touch one to read it."
        }
        return "\(test.second.timestamp.relativeDay): \(test.first.bpm) to \(test.second.bpm) BPM, \(test.activityTime). \(test.second.note ?? "")"
    }
    
    private var chooseButton: some View {
        Button("Compare Any Two", systemImage: "square.split.2x1") { isChoosing = true }
            .font(.headline)
            .foregroundStyle(Color.ink)
            .glassButton()
            .buttonBorderShape(.capsule)
            .controlSize(.large)
    }
}

/// One test in the list, with its own small staircase.
private struct TestRow: View {
    let test: Comparison
    
    @Environment(\.dynamicTypeSize) private var typeSize
    
    var body: some View {
        HStack(spacing: 16) {
            if !typeSize.isAccessibilitySize {
                StairGlyph(values: test.measurements.map(\.bpm))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("\(test.first.bpm) → \(test.second.bpm) BPM")
                    .font(.headline)
                    .monospacedDigit()
                    .foregroundStyle(Color.ink)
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
        .accessibilityValue("Before \(test.first.bpm), After \(test.second.bpm) beats per minute, \(test.activityTime)")
        .accessibilityAddTraits(.isButton)
    }
}
