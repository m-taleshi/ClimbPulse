//
//  FrameSource.swift
//  ClimbPulse
//

import AVFoundation

/// Where the frames of a recording come from: the camera, or a synthetic pulse in UI tests.
nonisolated protocol FrameSource: AnyObject, Sendable {
    /// Frames and problems, until `stop()`.
    var events: AsyncStream<FrameEvent> { get }
    /// For the live preview. Nil without a camera.
    var preview: AVCaptureSession? { get }
    
    func start()
    func setExposure(locked: Bool)
    func stop()
}

nonisolated enum FrameEvent: Sendable {
    case frame(PulseRecorder.Frame)
    case failed(RecordingProblem)
}
