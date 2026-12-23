//
//  RecordingLengthMenu.swift
//  ClimbPulse
//

import SwiftUI

/// Shows how long the next recording takes, and changes it.
struct RecordingLengthMenu: View {
    @AppStorage(RecordingLength.key) private var length = RecordingLength.usual
    
    var body: some View {
        Menu {
            Picker("Recording length", selection: $length) {
                ForEach(RecordingLength.allCases) { Text("Record \($0.name)") }
            }
            .pickerStyle(.inline)
        } label: {
            // A toolbar would show only the symbol of a label.
            HStack(spacing: 5) {
                Image(systemName: "timer")
                Text(length.shortName)
            }
        }
        .accessibilityLabel("Recording length")
        .accessibilityValue(length.name)
    }
}

#Preview {
    NavigationStack {
        Color.paper.toolbar { RecordingLengthMenu() }
    }
}
