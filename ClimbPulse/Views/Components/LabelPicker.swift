//
//  LabelPicker.swift
//  ClimbPulse
//

import SwiftUI

/// What a measurement was taken for: the four standard labels, the person's own ones, or a new one.
struct LabelPicker: View {
    @Binding var selection: RecordingLabel?
    
    @Environment(MeasurementStore.self) private var store
    @State private var isNaming = false
    @State private var typedName = ""
    
    private var labels: [RecordingLabel] {
        var labels = RecordingLabel.available(in: store.measurements)
        if let selection, !labels.contains(selection) { labels.append(selection) }
        return labels
    }
    
    var body: some View {
        FlowLayout {
            ForEach(labels, id: \.self) { label in
                LabelChip(label: label, isSelected: label == selection) {
                    selection = label == selection ? nil : label
                }
            }
            Button("Own Label", systemImage: "plus") { isNaming = true }
                .buttonStyle(ChipStyle())
        }
        .sensoryFeedback(.selection, trigger: selection)
        .alert("New Label", isPresented: $isNaming) {
            TextField("For example, After climbing", text: $typedName)
            Button("Add") {
                selection = RecordingLabel(typed: typedName) ?? selection
                typedName = ""
            }
            Button("Cancel", role: .cancel) { typedName = "" }
        }
    }
}

struct LabelChip: View {
    let label: RecordingLabel
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Label {
                Text(label.name)
            } icon: {
                Image(systemName: label.symbol)
                    .foregroundStyle(isSelected ? Color.paper : label.color)
            }
        }
        .buttonStyle(ChipStyle(isSelected: isSelected))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct ChipStyle: ButtonStyle {
    var isSelected = false
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(isSelected ? Color.paper : Color.ink)
            .lineLimit(2)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .frame(minHeight: 44)
            .background {
                if isSelected {
                    Capsule().fill(Color.ink)
                } else {
                    Capsule().strokeBorder(Color.hairline, lineWidth: 1.5)
                }
            }
            .contentShape(.capsule)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.hop, value: configuration.isPressed)
            .animation(.settle, value: isSelected)
    }
}
