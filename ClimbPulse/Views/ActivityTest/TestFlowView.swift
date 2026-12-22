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
        let retry: () throws -> Void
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
            Button("Try Again") { save(failed.retry) }
            Button("Continue Without Saving", role: .cancel) {}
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
            ReadyView(before: test.before, onStart: start, onMeasureAgain: measureBeforeAgain, onClose: onClose)
                .onAppear(perform: meter.prepare)
        case .active(let start):
            ActiveView(start: start, height: meter.height, onEnd: end, onCancel: { go { $0.goBack() } })
        case .result:
            if let comparison = test.comparison {
                TestResultView(comparison: comparison, onEdit: edit, onClose: onClose)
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
        var labelled = measurement
        go { labelled = $0.record(measurement, height: meter.height) }
        if test.step == .result { meter.stop() }
        save { [labelled] in try store.save(labelled) }
    }
    
    private func measureBeforeAgain() {
        var replaced: Measurement?
        go { replaced = $0.measureBeforeAgain() }
        if let replaced { save { try store.delete(replaced) } }
    }
    
    private func edit(_ change: (inout Measurement) -> Void) {
        if let after = test.editAfter(change) { save { try store.update(after) } }
    }
    
    /// Tells the person when it fails. The test goes on either way.
    private func save(_ write: @escaping () throws -> Void) {
        do {
            try write()
        } catch {
            failedSave = FailedSave(message: error.localizedDescription, retry: write)
        }
    }
}
