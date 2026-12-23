//
//  ResultView.swift
//  ClimbPulse
//
//  The result of a single measurement. It is saved, with its label, in one tap.
//

import SwiftUI

struct ResultView: View {
    let onClose: () -> Void
    
    @Environment(MeasurementStore.self) private var store
    @State private var measurement: Measurement
    @State private var note = ""
    @State private var confirmsDiscard = false
    @State private var saveError: String?
    
    init(measurement: Measurement, onClose: @escaping () -> Void) {
        self.onClose = onClose
        _measurement = State(initialValue: measurement)
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Metrics.section) {
                    MeasurementHeadline(measurement: measurement)
                    PageSection(title: "What was it for?") {
                        LabelPicker(selection: $measurement.label)
                        if let test {
                            Text(test.link)
                                .foregroundStyle(Color.inkSoft)
                                .fixedSize(horizontal: false, vertical: true)
                                .transition(.opacity)
                        }
                    }
                    .animation(.settle, value: measurement.label)
                    PageSection(title: "Heart rate") { HeartRateCurves(measurement) }
                    PageSection(title: "Pulse") { PulsePaper(measurement) }
                    PageSection(title: "Note") { NoteField(note: $note) }
                    PageSection(title: "Recording") { RecordingFacts(measurement: measurement) }
                }
                .readableColumn()
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
            .pageBackground()
            .bottomActions {
                ActionButton(title: saveTitle, symbol: "square.and.arrow.down", action: save)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Discard") { confirmsDiscard = true }
                        .confirmationDialog(
                            "Discard this measurement?",
                            isPresented: $confirmsDiscard,
                            titleVisibility: .visible
                        ) {
                            Button("Discard Measurement", role: .destructive, action: onClose)
                        } message: {
                            Text("It has not been saved.")
                        }
                }
                ToolbarItem(placement: .primaryAction) {
                    ShareReportButton(report: Report(measurement.with(note: note)))
                }
            }
        }
        .tint(.ink)
        .alert("Could Not Save", isPresented: .isSet($saveError)) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("\(saveError ?? "") The result is still here. Try again.")
        }
    }
    
    /// The test that this measurement completes, as an After.
    private var test: Comparison? {
        Comparison.tests(in: store.measurements + [measurement]).first { $0.second.id == measurement.id }
    }
    
    private var saveTitle: String {
        guard let label = measurement.label else { return "Save Result" }
        return "Save as \(label.name)"
    }
    
    private func save() {
        do {
            try store.save(measurement.with(note: note))
            onClose()
        } catch {
            saveError = error.localizedDescription
        }
    }
}

/// The heart rate, with a heart that beats at that rate, and the quality of the signal.
struct MeasurementHeadline: View {
    let measurement: Measurement
    
    @ScaledMetric(relativeTo: .largeTitle) private var heartSize = 54
    @State private var beats = 0
    
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 14) {
                BeatingHeart(beats: beats)
                    .frame(width: min(heartSize, 80), height: min(heartSize, 80))
                HeartRateText(bpm: measurement.bpm)
            }
            QualityLabel(quality: measurement.quality)
                .font(.headline)
                .foregroundStyle(Color.inkSoft)
        }
        .task {
            // Some seconds are enough to feel the rate.
            for _ in 0..<16 {
                try? await Task.sleep(for: .seconds(60 / Double(max(measurement.bpm, 30))))
                if Task.isCancelled { return }
                beats += 1
            }
        }
    }
}

private extension Comparison {
    /// What a new After has to do with the Before.
    var link: String {
        let part = isAboutTheStart && second.isStartKnown ? "In the first 30 seconds " : ""
        let difference = change == 0 ? "the same as" : change > 0 ? "\(change) BPM more than" : "\(-change) BPM less than"
        let start = first.label == .before ? "your Before" : "your measurement at rest"
        return "\(part)\(difference) \(start) of \(first.bpmAtStart) BPM, \(timeBetween.inWords) later.".capitalizedFirst
    }
}

#if DEBUG
#Preview {
    ResultView(measurement: UITestFixtures.example, onClose: {})
        .environment(MeasurementStore())
}
#endif
