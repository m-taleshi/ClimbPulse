//
//  PulseRecorder.swift
//  ClimbPulse
//
//  The rules of one recording: wait for a finger, find its pulse, measure for the chosen time.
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
    
    /// Seconds after which a measurement can be ended early.
    static let shortestDuration: TimeInterval = 10
    /// Seconds after which the recording gives up on finding a finger, and then on finding its pulse.
    static let searchLimit: TimeInterval = 45
    /// Seconds without a finger, or without a frame, after which the recording starts over.
    static let longestGap: TimeInterval = 0.5
    /// Seconds that are read at once. The beat count expects one steady rate, and a heart that slows
    /// down after an activity does not keep one for much longer.
    static let stretch: TimeInterval = 30
    
    let userId: String
    /// Seconds to measure once the pulse is found.
    let duration: TimeInterval
    
    private(set) var phase = Phase.waitingForFinger
    /// The heart rate over the last 10 seconds.
    private(set) var liveReading: PPGProcessor.Reading?
    /// The filtered signal of the last 6 seconds.
    private(set) var waveform: [PPGSample] = []
    
    private let processor = PPGProcessor()
    /// Times are camera timestamps in seconds.
    private var samples: [PPGSample] = []
    private var lastFrame: TimeInterval?
    private var searchStart: TimeInterval?
    private var measuringStart: TimeInterval = 0
    private var nextReading: TimeInterval = 0
    /// The live heart rate at every second of the measurement.
    private var heartRates: [Double?] = []
    
    init(userId: String, duration: TimeInterval = RecordingLength.usual.seconds) {
        self.userId = userId
        self.duration = duration
    }
    
    var isOver: Bool {
        switch phase {
        case .finished, .failed: true
        case .waitingForFinger, .findingPulse, .measuring: false
        }
    }
    
    /// Seconds measured so far. 0 until the pulse is found.
    var elapsed: TimeInterval {
        guard phase == .measuring, let last = samples.last else { return 0 }
        return last.timestamp - measuringStart
    }
    
    var secondsLeft: Int { Int((duration - elapsed).rounded(.up)) }
    var canFinishEarly: Bool { elapsed >= Self.shortestDuration }
    
    mutating func add(_ frame: Frame) {
        guard !isOver else { return }
        
        // Seconds since the camera last saw the finger, and since its last frame.
        let gaps = [samples.last?.timestamp, lastFrame].compactMap { $0 }.map { frame.timestamp - $0 }
        if gaps.contains(where: { $0 < 0 || $0 > Self.longestGap }) {
            // Nothing measured so far can be used.
            self = PulseRecorder(userId: userId, duration: duration)
        }
        lastFrame = frame.timestamp
        
        if frame.showsFinger {
            if phase == .waitingForFinger {
                phase = .findingPulse
                searchStart = nil
            }
            add(PPGSample(timestamp: frame.timestamp, value: frame.green))
        }
        let start = searchStart ?? frame.timestamp
        searchStart = start
        if phase != .measuring, frame.timestamp - start >= Self.searchLimit {
            fail(phase == .findingPulse ? .noPulse : .noFinger)
        }
    }
    
    /// Ends the measurement with the samples so far.
    mutating func finish() {
        guard phase == .measuring else { return }
        let measured = samples.filter { $0.timestamp >= measuringStart }
        guard elapsed > 0, let reading = reading(of: measured) else { return fail(.noPulse) }
        phase = .finished(Measurement(
            userId: userId,
            duration: elapsed,
            sampleRate: Double(measured.count - 1) / elapsed,
            bpm: Int(reading.bpm.rounded()),
            quality: reading.quality,
            ppgData: processor.storedWaveform(of: measured),
            heartRates: heartRates
        ))
    }
    
    mutating func fail(_ problem: RecordingProblem) {
        guard !isOver else { return }
        phase = .failed(problem)
    }
    
    /// The mean heart rate of the measured samples, read in stretches of about 30 seconds. At least
    /// half of them must show a pulse. The signal is good when four of five stretches are.
    private func reading(of measured: [PPGSample]) -> PPGProcessor.Reading? {
        let count = max(Int((elapsed / Self.stretch).rounded()), 1)
        let readings = (0..<count).compactMap { index in
            let stretch = measured[(measured.count * index / count)..<(measured.count * (index + 1) / count)]
            return processor.reading(of: Array(stretch))
        }
        guard !readings.isEmpty, 2 * readings.count >= count else { return nil }
        let good = readings.filter { $0.quality == .good }.count
        return PPGProcessor.Reading(
            bpm: readings.map(\.bpm).reduce(0, +) / Double(readings.count),
            quality: Double(good) >= 0.8 * Double(count) ? .good : .noisy
        )
    }
    
    private mutating func add(_ sample: PPGSample) {
        samples.append(sample)
        waveform = processor.waveform(of: samples, lastSeconds: 6)
        
        if phase == .measuring, elapsed >= duration { return finish() }
        guard sample.timestamp >= nextReading else { return }
        nextReading = sample.timestamp + 1
        liveReading = processor.reading(of: samples, lastSeconds: 10)
        if phase == .findingPulse, liveReading != nil {
            phase = .measuring
            measuringStart = sample.timestamp
        }
        if phase == .measuring {
            heartRates.append(liveReading.map { ($0.bpm * 10).rounded() / 10 })
        }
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
        case .interrupted: "Keep ClimbPulse open until the recording is over."
        case .noFinger: "Rest the pad of your index finger on the main camera and the flash. Both must be covered."
        case .noPulse: "Press lightly and hold still. Pressing hard stops the blood flow, and cold fingers have a weak pulse."
        }
    }
}
