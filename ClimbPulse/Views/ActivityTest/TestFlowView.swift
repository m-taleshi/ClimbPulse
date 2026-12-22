//
//  TestFlowView.swift
//  ClimbPulse
//
//  A guided test: measure, do an activity, measure again. Both measurements are saved with
//  their label as soon as they are done.
//

import SwiftUI

struct TestFlowView: View {
    let onClose: () -> Void
    
    @Environment(MeasurementStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(ProfileKey.weight) private var weight = ""
    @State private var test: ActivityTest
    @State private var meter = ClimbMeter()
    @State private var failedSave: FailedSave?
    
    private struct FailedSave {
        let message: String
        /// What comes after the save, such as closing the test.
        let next: () -> Void
    }
    
    private var isSaved: Bool {
        test.measurements.allSatisfy { measurement in store.measurements.contains { $0.id == measurement.id } }
    }
    
    init(goingOnWith before: Measurement? = nil, onClose: @escaping () -> Void) {
        self.onClose = onClose
        _test = State(initialValue: ActivityTest(goingOnWith: before, running: .current))
    }
    
    var body: some View {
        ZStack {
            page.transition(.nextStep(reduceMotion: reduceMotion))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.paper.ignoresSafeArea())
        .tint(.ink)
        .onChange(of: test.running) { _, running in RunningActivity.current = running }
        .onDisappear(perform: meter.stop)
        // The person holds the phone by the camera, so tell the hand that a measurement is done.
        .sensoryFeedback(.success, trigger: [test.before?.id, test.after?.id])
        .alert("Could Not Save", isPresented: .isSet($failedSave), presenting: failedSave) { failed in
            // After this alert has closed. Otherwise closing it would also clear the next failure.
            Button("Try Again") { Task { save(then: failed.next) } }
            Button("Continue Without Saving", role: .cancel, action: failed.next)
        } message: { failed in
            Text(failed.message)
        }
    }
    
    @ViewBuilder
    private var page: some View {
        switch test.step {
        case .overview:
            TestOverview(onBegin: { go { $0.begin() } }, onClose: onClose)
        case .measuring(let stage):
            RecordingView(title: stage.label.shortName, onFinish: record, onCancel: { go { $0.goBack() } })
                .id(stage)
        case .ready:
            ReadyView(before: test.before, isSaved: isSaved, onStart: start, onMeasureAgain: measureBeforeAgain, onClose: onClose)
                .onAppear(perform: meter.prepare)
        case .active(let start):
            ActiveView(start: start, height: meter.height, onEnd: end, onCancel: { go { $0.goBack() } })
        case .result:
            if let comparison = test.comparison {
                TestResultView(
                    comparison: comparison, isSaved: isSaved, onEdit: edit, onFinish: { save(then: onClose) }
                )
            }
        }
    }
    
    // MARK: - Steps
    
    private func go(_ change: (inout ActivityTest) -> Void) {
        withAnimation(.settle) { change(&test) }
    }
    
    private func start() {
        meter.startFromHere()
        go { $0.startActivity(at: .now) }
    }
    
    private func end() {
        go { $0.endActivity(at: .now, bodyMass: Double(weight)) }
    }
    
    private func record(_ measurement: Measurement) {
        go { _ = $0.record(measurement, height: meter.height) }
        if test.step == .result { meter.stop() }
        save()
    }
    
    private func measureBeforeAgain() {
        go { $0.measureBeforeAgain() }
    }
    
    private func edit(_ change: (inout Measurement) -> Void) {
        if test.editAfter(change) != nil { save() }
    }
    
    /// Saves everything measured so far, also what could not be saved earlier. Tells the person
    /// when it fails. The test goes on either way.
    private func save(then next: @escaping () -> Void = {}) {
        do {
            try store.save(test.measurements, replacing: test.replaced)
            next()
        } catch {
            failedSave = FailedSave(message: error.localizedDescription, next: next)
        }
    }
}
