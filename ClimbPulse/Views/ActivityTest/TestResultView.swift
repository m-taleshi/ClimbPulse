//
//  TestResultView.swift
//  ClimbPulse
//

import SwiftUI

/// The finished test. Both measurements are saved before it opens, so nothing here has to be filled in.
struct TestResultView: View {
    let comparison: Comparison
    let isSaved: Bool
    let onEdit: ((inout Measurement) -> Void) -> Void
    let onFinish: () -> Void
    
    @State private var effort: Int?
    @State private var note = ""
    @Environment(\.scenePhase) private var scenePhase
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    SavedLabel(
                        isSaved: isSaved, saved: "Before and After are saved", notSaved: "This test is not saved yet"
                    )
                    ComparisonPage(comparison: comparison) {
                        PageSection(title: "How hard did it feel?") {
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
                    onFinish()
                }
            }
            .pageTitle("Your Test")
            .toolbar { ShareReportButton(report: Report(Comparison(comparison.first, comparison.second.with(note: note)))) }
        }
        .onChange(of: effort) { _, effort in onEdit { $0.activity?.effort = effort } }
        // iOS can close an app in the background at any time.
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { saveNote() }
        }
    }
    
    private func saveNote() {
        onEdit { $0.note = note.trimmedOrNil }
    }
}
