//
//  RecordingSession.swift
//  ClimbPulse
//
//  Connects the camera to the recording rules and publishes both for the screens.
//

import AVFoundation
import Combine
import UIKit

final class RecordingSession: ObservableObject {
    
    @Published private(set) var recorder = PulseRecorder(userId: RecordingSession.userId)
    /// The running camera, for the live preview.
    @Published private(set) var preview: AVCaptureSession?
    
    private var recording: Task<Void, Never>?
    
    /// Starts a new recording. Also used to try again.
    func start() {
        let previous = recording
        previous?.cancel()
        recorder = PulseRecorder(userId: Self.userId)
        recording = Task {
            await previous?.value
            await record()
        }
    }
    
    /// Ends the recording and keeps nothing. The camera and the flash switch off.
    func cancel() {
        recording?.cancel()
    }
    
    /// Ends the measurement with what has been recorded so far.
    func finishEarly() {
        recorder.finish()
    }
    
    private func record() async {
        guard !Task.isCancelled else { return }
        guard await AVCaptureDevice.requestAccess(for: .video) else { return recorder.fail(.accessDenied) }
        guard !Task.isCancelled else { return }
        
        let camera = PulseCamera()
        preview = camera.session
        // Nothing touches the screen for 30 seconds. It must not lock.
        UIApplication.shared.isIdleTimerDisabled = true
        defer {
            camera.stop()
            preview = nil
            UIApplication.shared.isIdleTimerDisabled = false
        }
        
        camera.start()
        for await event in camera.events {
            switch event {
            case .frame(let frame):
                let wasMeasuring = recorder.phase == .measuring
                recorder.add(frame)
                let isMeasuring = recorder.phase == .measuring
                if isMeasuring != wasMeasuring { camera.setExposure(locked: isMeasuring) }
            case .failed(let problem):
                recorder.fail(problem)
            }
            if recorder.isOver { return }
        }
    }
    
    /// A random id for this installation. It does not identify the person.
    private static var userId: String {
        let key = "climbpulse_user_id"
        if let id = UserDefaults.standard.string(forKey: key) { return id }
        let id = UUID().uuidString
        UserDefaults.standard.set(id, forKey: key)
        return id
    }
    
    // See MeasurementStore. An isolated deinit aborts on the iOS 26.1 and 26.2 simulators.
    nonisolated deinit {}
}
