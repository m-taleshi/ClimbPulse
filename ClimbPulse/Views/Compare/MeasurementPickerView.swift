//
//  MeasurementPickerView.swift
//  ClimbPulse
//

import SwiftUI

/// Picks two measurements to compare.
struct MeasurementPickerView: View {
    @Environment(MeasurementStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var chosen: Set<UUID>
    @State private var comparison: Comparison?
    
    init(startingWith measurement: Measurement? = nil) {
        _chosen = State(initialValue: Set([measurement?.id].compactMap { $0 }))
    }
    
    var body: some View {
        NavigationStack {
            List(store.measurements) { measurement in
                let isChosen = chosen.contains(measurement.id)
                let isFull = !isChosen && chosen.count == 2
                Button {
                    if isChosen { chosen.remove(measurement.id) } else { chosen.insert(measurement.id) }
                } label: {
                    HStack(spacing: 14) {
                        Image(systemName: isChosen ? "checkmark.circle.fill" : "circle")
                            .font(.title2)
                            .foregroundStyle(isChosen ? Color.ink : Color.inkSoft)
                        MeasurementRow(measurement: measurement, showsDay: true)
                    }
                }
                .buttonStyle(.plain)
                .disabled(isFull)
                .opacity(isFull ? 0.4 : 1)
                .accessibilityAddTraits(isChosen ? .isSelected : [])
                .listRowBackground(Color.clear)
                .listRowSeparatorTint(.hairline)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .readableRows()
            .pageBackground()
            .sensoryFeedback(.selection, trigger: chosen)
            .bottomActions {
                ActionButton(title: chosen.count < 2 ? "Choose Two" : "Compare", symbol: "square.split.2x1") {
                    let pair = store.measurements.filter { chosen.contains($0.id) }
                    if pair.count == 2 { comparison = Comparison(pair[0], pair[1]) }
                }
                .disabled(chosen.count < 2)
            }
            .navigationTitle("Compare")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(item: $comparison) { ComparisonView(comparison: $0) }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
            }
        }
        .tint(.ink)
    }
}
