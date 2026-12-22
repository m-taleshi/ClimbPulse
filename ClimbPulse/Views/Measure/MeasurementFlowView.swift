//
//  MeasurementFlowView.swift
//  ClimbPulse
//
//  One measurement from start to finish: the recording, then its result.
//

import SwiftUI

struct MeasurementFlowView: View {
    let onClose: () -> Void
    
    @Environment(MeasurementStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var result: Measurement?
    
    init(result: Measurement? = nil, onClose: @escaping () -> Void) {
        self.onClose = onClose
        _result = State(initialValue: result)
    }
    
    var body: some View {
        ZStack {
            if let result {
                ResultView(measurement: result, onClose: onClose)
                    .transition(.nextStep(reduceMotion: reduceMotion))
            } else {
                RecordingView(onFinish: showResult, onCancel: onClose)
                    .transition(.opacity)
            }
        }
        .background(Color.paper.ignoresSafeArea())
        // The person holds the phone by the camera, so tell the hand that it is done.
        .sensoryFeedback(.success, trigger: result?.id)
    }
    
    private func showResult(_ measurement: Measurement) {
        var measurement = measurement
        measurement.label = .suggested(after: store.measurements)
        withAnimation(.settle) { result = measurement }
    }
}
