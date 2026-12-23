//
//  MeasurementDetailView.swift
//  ClimbPulse
//

import SwiftUI

/// One saved measurement. Its label and note can still be changed.
struct MeasurementDetailView: View {
    let id: UUID
    
    @Environment(MeasurementStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var note = ""
    @State private var isComparing = false
    @State private var confirmsDelete = false
    @State private var failure: Failure?
    @FocusState private var isWritingNote: Bool
    
    private struct Failure {
        let title: String
        let message: String
    }
    
    private var measurement: Measurement? { store.measurements.first { $0.id == id } }
    
    var body: some View {
        ScrollView {
            if let measurement {
                page(measurement)
                    .readableColumn()
                    .padding(.vertical, 8)
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .pageBackground()
        .navigationTitle(measurement?.timestamp.relativeDayAndTime ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let measurement {
                ShareReportButton(report: Report(measurement.with(note: note)))
                Menu("More", systemImage: "ellipsis") {
                    Button("Compare With…", systemImage: "square.split.2x1") { isComparing = true }
                        .disabled(store.measurements.count < 2)
                    Button("Delete", systemImage: "trash", role: .destructive) { confirmsDelete = true }
                }
                .confirmationDialog("Delete this measurement?", isPresented: $confirmsDelete, titleVisibility: .visible) {
                    Button("Delete Measurement", role: .destructive) { delete(measurement) }
                } message: {
                    Text("This cannot be undone.")
                }
            }
        }
        .sheet(isPresented: $isComparing) { MeasurementPickerView(startingWith: measurement) }
        .alert(failure?.title ?? "", isPresented: .isSet($failure), presenting: failure) { _ in
            Button("OK", role: .cancel) {}
        } message: { failure in
            Text(failure.message)
        }
        .onAppear { note = measurement?.note ?? "" }
        .onDisappear(perform: saveNote)
        .onChange(of: isWritingNote) { _, isWriting in
            if !isWriting { saveNote() }
        }
        // iOS can close an app in the background at any time.
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { saveNote() }
        }
    }
    
    private func page(_ measurement: Measurement) -> some View {
        VStack(alignment: .leading, spacing: Metrics.section) {
            MeasurementHeadline(measurement: measurement)
            PageSection(title: "Label") {
                LabelPicker(selection: Binding(
                    get: { measurement.label },
                    set: { label in change { $0.label = label } }
                ))
            }
            if let test = Comparison.tests(in: store.measurements).first(where: { $0.measurements.contains(measurement) }) {
                PageSection(title: "Part of a test") {
                    NavigationLink {
                        ComparisonView(comparison: test)
                    } label: {
                        TestRow(test: test)
                    }
                    .buttonStyle(.plain)
                }
            }
            PageSection(title: "Heart rate") { HeartRateCurves(measurement) }
            PageSection(title: "Pulse") { PulsePaper(measurement) }
            if let activity = measurement.activity {
                PageSection(title: "Activity before it") { ActivityFacts(activity: activity) }
            }
            PageSection(title: "Note") {
                NoteField(note: $note).focused($isWritingNote)
            }
            PageSection(title: "Recording") { RecordingFacts(measurement: measurement) }
        }
    }
    
    private func saveNote() {
        change { $0.note = note.trimmedOrNil }
    }
    
    private func change(_ edit: (inout Measurement) -> Void) {
        guard var changed = measurement else { return }
        edit(&changed)
        guard changed != measurement else { return }
        do {
            try store.update(changed)
        } catch {
            failure = Failure(title: "Could Not Save", message: error.localizedDescription)
        }
    }
    
    private func delete(_ measurement: Measurement) {
        do {
            try store.delete(measurement)
            dismiss()
        } catch {
            failure = Failure(title: "Could Not Delete", message: error.localizedDescription)
        }
    }
}
