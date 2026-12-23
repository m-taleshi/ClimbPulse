//
//  RecordingSession.swift
//  ClimbPulse
//
//  Connects the camera to the recording rules and publishes both for the screens.
//

import AVFoundation
import Observation

/// Every value is separate and only changes when it is different. So thirty times a second only
/// the pulse line is drawn again, and not the whole screen.
@Observable
final class RecordingSession {
    
    private(set) var phase = PulseRecorder.Phase.waitingForFinger
    /// The heart rate over the last 10 seconds.
    private(set) var bpm: Int?
    private(set) var quality: SignalQuality?
    private(set) var secondsLeft = 0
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
    
    /// Starts a new recording. Also used to try again.
    /// - Parameter stage: The stage of a guided test. Nil for a single measurement.
    func start(for stage: ActivityTest.Stage?, lasting length: RecordingLength) {
        let previous = recording
        previous?.cancel()
        recorder = PulseRecorder(userId: Self.userId, stage: stage, duration: length.seconds)
        beatTracker = BeatTracker()
        publish()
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
        publish()
    }
    
    private func record() async {
        guard !Task.isCancelled else { return }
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
            switch event {
            case .frame(let frame):
                let wasMeasuring = recorder.phase == .measuring
                recorder.add(frame)
                let isMeasuring = recorder.phase == .measuring
                if isMeasuring != wasMeasuring { source.setExposure(locked: isMeasuring) }
            case .failed(let problem):
                recorder.fail(problem)
            }
            publish()
            if recorder.isOver { return }
        }
    }
    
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
