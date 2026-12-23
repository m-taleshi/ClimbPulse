//
//  CompareView.swift
//  ClimbPulse
//
//  All tests over time, how hard they were for the heart, and any other two measurements side by side.
//

import SwiftUI

struct CompareView: View {
    @Environment(MeasurementStore.self) private var store
    @State private var selection: UUID?
    @State private var isChoosing = false
    @AppStorage(ProfileKey.birthDate) private var birthDate: Double?
    @Environment(\.dynamicTypeSize) private var typeSize
    
    var body: some View {
        let tests = Comparison.tests(in: store.measurements)
        NavigationStack {
            Group {
                if tests.isEmpty {
                    EmptyPage(
                        title: "No Tests Yet", symbol: "stairs",
                        text: """
                            Measure before and after an activity. This page then shows both heart rates and, with your \
                            birth month, how hard it was for your heart.
                            """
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
            .toolbar {
                if let test = tests.first, tests.count == 1 { ShareReportButton(report: Report(test)) }
            }
            .sheet(isPresented: $isChoosing) { MeasurementPickerView() }
        }
    }
    
    private func page(_ tests: [Comparison]) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.section) {
                Text("Your heart rate before and after each activity.").foregroundStyle(Color.inkSoft)
                if let test = tests.first, tests.count == 1 {
                    onlyTest(test)
                } else {
                    chart(of: tests)
                    list(of: tests)
                }
                chooseButton
            }
            .readableColumn()
            .padding(.vertical, 8)
        }
    }
    
    /// A single test is shown here at once, and not as a row to tap.
    @ViewBuilder
    private func onlyTest(_ test: Comparison) -> some View {
        PageSection(title: "Your test") {
            Text(test.second.timestamp.relativeDayAndTime).foregroundStyle(Color.inkSoft)
        }
        ComparisonPage(comparison: test) {}
        Text("Do the same activity again, and both tests appear here in one chart.")
            .foregroundStyle(Color.inkSoft)
            .fixedSize(horizontal: false, vertical: true)
    }
    
    private func chart(of tests: [Comparison]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            TestLegend()
            TestTrendChart(tests: tests, selection: $selection)
            Text(chartText(tests))
                .foregroundStyle(Color.inkSoft)
                .lineLimit(typeSize.isAccessibilitySize ? 6 : 3, reservesSpace: true)
        }
    }
    
    private func list(of tests: [Comparison]) -> some View {
        PageSection(title: "Your \(tests.count) tests") {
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
    }
    
    /// The touched test, or how to read the chart.
    private func chartText(_ tests: [Comparison]) -> String {
        guard let test = tests.first(where: { $0.id == selection }) else {
            return "Each line is one test, from Before up to After. Touch one to read it."
        }
        let result = ["\(test.first.bpmAtStart) to \(test.second.bpmAtStart) BPM", test.intensityWords(birthDate: birthDate), test.activityTime]
            .compactMap { $0 }
            .joined(separator: ", ")
        return "\(test.second.timestamp.relativeDay): \(result). \(test.second.note ?? "")"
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
