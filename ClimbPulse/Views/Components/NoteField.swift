//
//  NoteField.swift
//  ClimbPulse
//

import SwiftUI

extension String {
    /// The text without white space around it. Nil when nothing is left.
    var trimmedOrNil: String? {
        let text = trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }
}

extension Measurement {
    /// A copy with the note as it stands in the text field, saved or not.
    func with(note: String) -> Measurement {
        var copy = self
        copy.note = note.trimmedOrNil
        return copy
    }
}

/// Free text for one measurement, such as the activity or the place.
struct NoteField: View {
    @Binding var note: String
    
    var body: some View {
        TextField("Activity, place, how you felt", text: $note, axis: .vertical)
            .lineLimit(1...5)
            .foregroundStyle(Color.ink)
            .padding(14)
            .background(Color.raised, in: .rect(cornerRadius: 14))
            .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(Color.hairline, lineWidth: 1) }
            .accessibilityLabel("Note")
    }
}
