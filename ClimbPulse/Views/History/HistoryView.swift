//
//  HistoryView.swift
//  ClimbPulse
//
//  All saved measurements by day, the newest first.
//

import SwiftUI

struct HistoryView: View {
    @Environment(MeasurementStore.self) private var store
    @State private var filter: RecordingLabel?
    @State private var isChoosing = false
    @State private var confirmsClearAll = false
    @State private var deleteError: String?
    
    var body: some View {
        NavigationStack {
            Group {
                if store.measurements.isEmpty {
                    VStack(spacing: 0) {
                        loadProblem.readableColumn()
                        EmptyPage(
                            title: "No Measurements Yet", symbol: "heart",
                            text: "Your heart rate measurements will appear here."
                        )
                    }
                } else {
                    list
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .pageBackground()
            .pageTitle("History")
            .toolbar {
                if !store.measurements.isEmpty { menu }
            }
            .sheet(isPresented: $isChoosing) { MeasurementPickerView() }
            // Also when the list itself is gone, or the filter would hide the next measurement.
            .onChange(of: shown.isEmpty) { _, isEmpty in
                if isEmpty { filter = nil }
            }
            .alert("Could Not Delete", isPresented: .isSet($deleteError)) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(deleteError ?? "")
            }
        }
    }
    
    // MARK: - Parts
    
    private var menu: some View {
        Menu("More", systemImage: "ellipsis") {
            ShareLink(
                item: MeasurementExport(measurements: store.measurements),
                preview: SharePreview("ClimbPulse measurements", icon: Image(.appLogo))
            ) {
                Label("Export as CSV", systemImage: "tablecells")
            }
            Button("Compare Measurements", systemImage: "square.split.2x1") { isChoosing = true }
                .disabled(store.measurements.count < 2)
            Divider()
            Button("Clear All", systemImage: "trash", role: .destructive) { confirmsClearAll = true }
        }
        .confirmationDialog(
            "Delete all measurements?",
            isPresented: $confirmsClearAll,
            titleVisibility: .visible
        ) {
            Button("Delete All", role: .destructive) { change { try store.clearAll() } }
        } message: {
            Text("This cannot be undone.")
        }
    }
    
    private var list: some View {
        List {
            Section {
                loadProblem
                filters
                if let filter, let summary = MeasurementSummary(shown) {
                    LabelSummary(label: filter, summary: summary)
                }
            }
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
            
            ForEach(Self.days(of: shown), id: \.first?.id) { day in
                Section {
                    ForEach(day) { measurement in
                        NavigationLink {
                            MeasurementDetailView(id: measurement.id)
                        } label: {
                            MeasurementRow(measurement: measurement)
                        }
                        .listRowBackground(Color.clear)
                        .listRowSeparatorTint(.hairline)
                    }
                    .onDelete { rows in
                        let removed = rows.map { day[$0] }
                        change { for measurement in removed { try store.delete(measurement) } }
                    }
                } header: {
                    Text(day.first?.timestamp.relativeDay ?? "")
                        .font(.headline)
                        .foregroundStyle(Color.inkSoft)
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .readableRows()
        .animation(.settle, value: filter)
    }
    
    @ViewBuilder
    private var loadProblem: some View {
        if let problem = store.loadProblem {
            Label(problem, systemImage: "exclamationmark.triangle.fill")
                .font(.subheadline)
                .foregroundStyle(Color.ink)
        }
    }
    
    /// Only labels that are in use.
    private var filters: some View {
        let used = RecordingLabel.available(in: store.measurements)
            .filter { label in store.measurements.contains { $0.label == label } }
        return ScrollView(.horizontal) {
            HStack(spacing: 8) {
                Button("All") { filter = nil }
                    .buttonStyle(ChipStyle(isSelected: filter == nil))
                    .accessibilityAddTraits(filter == nil ? .isSelected : [])
                ForEach(used, id: \.self) { label in
                    LabelChip(label: label, isSelected: filter == label) { filter = label }
                }
            }
        }
        .scrollIndicators(.hidden)
        .scrollClipDisabled()
        .sensoryFeedback(.selection, trigger: filter)
    }
    
    // MARK: - Data
    
    private var shown: [Measurement] {
        store.measurements.filter { filter == nil || $0.label == filter }
    }
    
    private func change(_ write: () throws -> Void) {
        do { try write() } catch { deleteError = error.localizedDescription }
    }
    
    /// Splits sorted measurements into days.
    private static func days(of measurements: [Measurement]) -> [[Measurement]] {
        measurements.reduce(into: []) { days, measurement in
            if let last = days.last?.last, Calendar.current.isDate(last.timestamp, inSameDayAs: measurement.timestamp) {
                days[days.count - 1].append(measurement)
            } else {
                days.append([measurement])
            }
        }
    }
}

/// The numbers of all measurements with one label.
private struct LabelSummary: View {
    let label: RecordingLabel
    let summary: MeasurementSummary
    
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(summary.mean, format: .number.precision(.fractionLength(0)))
                .font(.display(.largeTitle))
            Text(summary.count == 1
                ? "BPM, 1 measurement"
                : "BPM on average, \(summary.range.lowerBound) to \(summary.range.upperBound) in \(summary.count) measurements")
                .foregroundStyle(Color.inkSoft)
        }
        .foregroundStyle(Color.ink)
        .accessibilityElement(children: .combine)
    }
}
