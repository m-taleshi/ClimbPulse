//
//  TestResultView.swift
//  ClimbPulse
//

import SwiftUI

/// The finished test. Both measurements are already saved, so nothing here has to be filled in.
struct TestResultView: View {
    let comparison: Comparison
    let onEdit: ((inout Measurement) -> Void) -> Void
    let onClose: () -> Void
    
    @State private var effort: Int?
    @State private var note = ""
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Label("Before and After are saved", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(Color.inkSoft)
                    ComparisonPage(comparison: comparison) {
                        PageSection(title: "How hard was it?") {
                            EffortScale(effort: $effort)
                        }
                        PageSection(title: "Note") {
                            NoteField(note: $note)
                        }
                    }
                }
                .readableColumn()
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
            .pageBackground()
            .bottomActions {
                ActionButton(title: "Finish", symbol: "checkmark") {
                    saveNote()
                    onClose()
                }
            }
            .pageTitle("Your Test")
            .toolbar { ShareLink(item: comparison.shareText) }
        }
        .onChange(of: effort) { _, effort in onEdit { $0.activity?.effort = effort } }
        .onDisappear(perform: saveNote)
    }
    
    private func saveNote() {
        onEdit { $0.note = note.trimmedOrNil }
    }
}
