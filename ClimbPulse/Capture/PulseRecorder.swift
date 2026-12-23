//
//  PulseRecorder.swift
//  ClimbPulse
//
//  The rules of one recording: wait for a finger, find its pulse, measure for 30 seconds.
//  It only sees numbers, so it is tested without a camera.
//

import Foundation

struct PulseRecorder {
    
    /// The mean color of one camera frame, 0 to 255.
    nonisolated struct Frame: Sendable {
        let timestamp: TimeInterval
        let red: Double
        let green: Double
        
        /// Almost only red light gets through a fingertip on the flash.
        var showsFinger: Bool { red >= 40 && red > 2 * green }
    }
    
    enum Phase: Equatable {
        case waitingForFinger
        case findingPulse
        case measuring
        case finished(Measurement)
        case failed(RecordingProblem)
    }
    
    /// Seconds that are measured once the pulse is found.
    static let duration: TimeInterval = 30
    /// Seconds after which a measurement can be ended early.
    static let shortestDuration: TimeInterval = 10
    /// Seconds after which the recording gives up on finding a finger, and then on finding its pulse.
    static let searchLimit: TimeInterval = 45
    /// Seconds without a finger, or without a frame, after which the recording starts over.
    static let longestGap: TimeInterval = 0.5
    
    let userId: String
    /// The stage of a guided test. Nil for a single measurement.
    let stage: ActivityTest.Stage?
    
    private(set) var phase = Phase.waitingForFinger
    /// The heart rate over the last 10 seconds.
    private(set) var liveReading: PulseReader.Reading?
    /// The filtered signal of the last 6 seconds.
    private(set) var waveform: [PPGSample] = []
    
    private let reader = PulseReader()
    /// The light in which the pulse was last found.
    private var light = Light.green
    /// The frames with the finger. Times are camera timestamps in seconds.
    private var frames: [Frame] = []
    private var lastFrame: TimeInterval?
    private var searchStart: TimeInterval?
    private var measuringStart: TimeInterval = 0
    private var nextReading: TimeInterval = 0
    /// The live heart rate at every second of the measurement.
    private var heartRates: [Double?] = []
    
    init(userId: String, stage: ActivityTest.Stage? = nil) {
        self.userId = userId
        self.stage = stage
    }
    
    var isOver: Bool {
        switch phase {
        case .finished, .failed: true
        case .waitingForFinger, .findingPulse, .measuring: false
        }
    }
    
    /// Seconds measured so far. 0 until the pulse is found.
    var elapsed: TimeInterval {
        guard phase == .measuring, let last = frames.last else { return 0 }
        return last.timestamp - measuringStart
    }
    
    var secondsLeft: Int { Int((Self.duration - elapsed).rounded(.up)) }
    var canFinishEarly: Bool { elapsed >= Self.shortestDuration }
    
    mutating func add(_ frame: Frame) {
        guard !isOver else { return }
        
        // Seconds since the camera last saw the finger, and since its last frame.
        let gaps = [frames.last?.timestamp, lastFrame].compactMap { $0 }.map { frame.timestamp - $0 }
        if gaps.contains(where: { $0 < 0 || $0 > Self.longestGap }) {
            // Nothing measured so far can be used.
            self = PulseRecorder(userId: userId, stage: stage)
        }
        lastFrame = frame.timestamp
        
        if frame.showsFinger {
            if phase == .waitingForFinger {
                phase = .findingPulse
                searchStart = nil
            }
            read(frame)
        }
        let start = searchStart ?? frame.timestamp
        searchStart = start
        if phase != .measuring, frame.timestamp - start >= Self.searchLimit {
            fail(phase == .findingPulse ? .noPulse : .noFinger)
        }
    }
    
    /// Ends the measurement with the frames so far.
    mutating func finish() {
        guard phase == .measuring else { return }
        let measured = frames.filter { $0.timestamp >= measuringStart }
        guard let reading = reader.reading(of: measured, trying: settings), elapsed > 0 else { return fail(.noPulse) }
        phase = .finished(Measurement(
            userId: userId,
            duration: elapsed,
            sampleRate: Double(measured.count - 1) / elapsed,
            bpm: Int(reading.bpm.rounded()),
            quality: reading.quality,
            ppgData: reader.storedWaveform(of: measured, in: reading.light),
            heartRates: heartRates
        ))
    }
    
    mutating func fail(_ problem: RecordingProblem) {
        guard !isOver else { return }
        phase = .failed(problem)
    }
    
    private mutating func read(_ frame: Frame) {
        frames.append(frame)
        waveform = reader.waveform(of: frames, in: light, lastSeconds: 6)
        
        if phase == .measuring, elapsed >= Self.duration { return finish() }
        guard frame.timestamp >= nextReading else { return }
        nextReading = frame.timestamp + 1
        liveReading = reader.reading(of: frames, trying: settings, lastSeconds: 10)
        light = liveReading?.light ?? light
        if phase == .findingPulse, liveReading != nil {
            phase = .measuring
            measuringStart = frame.timestamp
        }
        if phase == .measuring {
            heartRates.append(liveReading.map { ($0.bpm * 10).rounded() / 10 })
        }
    }
    
    /// Of the stair-test method. After an activity the pulse is fast, so the settings for it come first.
    private var settings: [StairTestMethod.Settings] {
        stage == .after ? [.after, .before] : [.before, .after]
    }
}

/// Why a recording ended without a result.
nonisolated enum RecordingProblem: Equatable, Sendable {
    case accessDenied
    case noCamera
    case cameraFailed
    case interrupted
    case noFinger
    case noPulse
    
    var title: String {
        switch self {
        case .accessDenied: "Camera Access Is Off"
        case .noCamera: "No Camera Found"
        case .cameraFailed: "The Camera Stopped"
        case .interrupted: "Recording Interrupted"
        case .noFinger: "No Finger Found"
        case .noPulse: "No Pulse Found"
        }
    }
    
    var advice: String {
        switch self {
        case .accessDenied: "ClimbPulse reads your pulse with the camera. Allow the camera in Settings, then try again."
        case .noCamera: "This device has no rear camera that ClimbPulse can use."
        case .cameraFailed: "Close other apps that use the camera, then try again."
        case .interrupted: "Keep ClimbPulse open until the 30 seconds are over."
        case .noFinger: "Rest the pad of your index finger on the main camera and the flash. Both must be covered."
        case .noPulse: "Press lightly and hold still. Pressing hard stops the blood flow, and cold fingers have a weak pulse."
        }
    }
}
