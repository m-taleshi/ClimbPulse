//
//  RecordingSession.swift
//  ClimbPulse
//
//  Connects the camera to the recording rules and publishes both for the screens.
//

import AVFoundation
<<<<<<< HEAD
import Observation

/// Every value is separate and only changes when it is different. So thirty times a second only
/// the pulse line is drawn again, and not the whole screen.
@Observable
final class RecordingSession {
    
    private(set) var phase = PulseRecorder.Phase.waitingForFinger
    /// The heart rate over the last 10 seconds.
    private(set) var bpm: Int?
    private(set) var quality: SignalQuality?
    private(set) var secondsLeft = Int(PulseRecorder.duration)
    private(set) var canFinishEarly = false
    /// The filtered signal of the last seconds.
    private(set) var waveform: [PPGSample] = []
    /// Goes up with every heartbeat.
    private(set) var beats = 0
    /// The running camera, for the live preview.
    private(set) var preview: AVCaptureSession?
    
    @ObservationIgnored private var recorder = PulseRecorder(userId: RecordingSession.userId)
    @ObservationIgnored private var beatTracker = BeatTracker()
    @ObservationIgnored private var recording: Task<Void, Never>?
=======
import Combine
import UIKit

final class RecordingSession: ObservableObject {
    
    @Published private(set) var recorder = PulseRecorder(userId: RecordingSession.userId)
    /// The running camera, for the live preview.
    @Published private(set) var preview: AVCaptureSession?
    
    private var recording: Task<Void, Never>?
>>>>>>> origin/main
    
    /// Starts a new recording. Also used to try again.
    func start() {
        let previous = recording
        previous?.cancel()
        recorder = PulseRecorder(userId: Self.userId)
<<<<<<< HEAD
        beatTracker = BeatTracker()
        publish()
=======
>>>>>>> origin/main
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
<<<<<<< HEAD
        publish()
=======
>>>>>>> origin/main
    }
    
    private func record() async {
        guard !Task.isCancelled else { return }
<<<<<<< HEAD
        guard let source = await openSource() else {
            recorder.fail(.accessDenied)
            return publish()
        }
        guard !Task.isCancelled else { return }
        
        preview = source.preview
        defer {
            source.stop()
            preview = nil
        }
        
        source.start()
        for await event in source.events {
=======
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
>>>>>>> origin/main
            switch event {
            case .frame(let frame):
                let wasMeasuring = recorder.phase == .measuring
                recorder.add(frame)
                let isMeasuring = recorder.phase == .measuring
<<<<<<< HEAD
                if isMeasuring != wasMeasuring { source.setExposure(locked: isMeasuring) }
            case .failed(let problem):
                recorder.fail(problem)
            }
            publish()
=======
                if isMeasuring != wasMeasuring { camera.setExposure(locked: isMeasuring) }
            case .failed(let problem):
                recorder.fail(problem)
            }
>>>>>>> origin/main
            if recorder.isOver { return }
        }
    }
    
<<<<<<< HEAD
    /// Asks for the camera. Nil without permission.
    private func openSource() async -> (any FrameSource)? {
        #if DEBUG
        if let synthetic = SyntheticCamera.next() { return synthetic }
        #endif
        guard await AVCaptureDevice.requestAccess(for: .video) else { return nil }
        return PulseCamera()
    }
    
    private func publish() {
        waveform = recorder.waveform
        if let reading = recorder.liveReading, beatTracker.hasNewBeat(in: recorder.waveform, bpm: reading.bpm) {
            beats += 1
        }
        set(\.phase, to: recorder.phase)
        set(\.bpm, to: recorder.liveReading.map { Int($0.bpm.rounded()) })
        set(\.quality, to: recorder.liveReading?.quality)
        set(\.secondsLeft, to: recorder.secondsLeft)
        set(\.canFinishEarly, to: recorder.canFinishEarly)
    }
    
    private func set<Value: Equatable>(_ property: ReferenceWritableKeyPath<RecordingSession, Value>, to value: Value) {
        if self[keyPath: property] != value { self[keyPath: property] = value }
    }
    
=======
>>>>>>> origin/main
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
