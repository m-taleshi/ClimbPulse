//
//  CameraPreviewView.swift
//  ClimbPulse
//
//  Lightweight SwiftUI wrapper around AVCaptureVideoPreviewLayer so users can
//  see which camera is active and how their finger covers it.
//

import SwiftUI
import AVFoundation

struct CameraPreviewView: UIViewRepresentable {
    let session: AVCaptureSession?
    
    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.videoPreviewLayer.videoGravity = .resizeAspectFill
        view.videoPreviewLayer.connection?.videoOrientation = .portrait
        return view
    }
    
    func updateUIView(_ uiView: PreviewView, context: Context) {
        // SwiftUI calls this on every redraw, many times a second while recording.
        // Assigning a session reconfigures it, so only assign a different one.
        if uiView.videoPreviewLayer.session !== session {
            uiView.videoPreviewLayer.session = session
        }
    }
}

final class PreviewView: UIView {
    override class var layerClass: AnyClass {
        AVCaptureVideoPreviewLayer.self
    }
    
    var videoPreviewLayer: AVCaptureVideoPreviewLayer {
        // swiftlint:disable:next force_cast
        return layer as! AVCaptureVideoPreviewLayer
    }

    // See MeasurementStore. An isolated deinit aborts on the iOS 26.1 and 26.2 simulators.
    nonisolated deinit {}
}
