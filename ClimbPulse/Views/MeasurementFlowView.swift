//
//  MeasurementFlowView.swift
//  ClimbPulse
//
//  One measurement from start to finish: the recording, then its result.
//

import SwiftUI

struct MeasurementFlowView: View {
    @ObservedObject var cameraManager: CameraManager
    let onClose: () -> Void
    
    @State private var result: Measurement?
    
    init(cameraManager: CameraManager, result: Measurement? = nil, onClose: @escaping () -> Void) {
        self.cameraManager = cameraManager
        self.onClose = onClose
        _result = State(initialValue: result)
    }
    
    var body: some View {
        if let result {
            ResultsView(measurement: result, onClose: onClose)
        } else {
            RecordingView(cameraManager: cameraManager) { measurement in
                if let measurement {
                    result = measurement
                } else {
                    onClose()
                }
            }
        }
    }
}
