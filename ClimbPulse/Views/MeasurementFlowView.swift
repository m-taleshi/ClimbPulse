//
//  MeasurementFlowView.swift
//  ClimbPulse
//
//  One measurement from start to finish: the recording, then its result.
//

import SwiftUI

struct MeasurementFlowView: View {
    let onClose: () -> Void
    
    @StateObject private var recording = RecordingSession()
    @State private var result: Measurement?
    
    init(result: Measurement? = nil, onClose: @escaping () -> Void) {
        self.onClose = onClose
        _result = State(initialValue: result)
    }
    
    var body: some View {
        Group {
            if let result {
                ResultsView(measurement: result, onClose: onClose)
            } else {
                RecordingView(recording: recording, onFinish: { result = $0 }, onCancel: onClose)
            }
        }
        // The person holds the phone by the camera, so tell the hand that it is done.
        .sensoryFeedback(.success, trigger: result?.id)
    }
}
