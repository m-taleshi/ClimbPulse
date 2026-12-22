//
//  SyntheticCamera.swift
//  ClimbPulse
//
//  A computed pulse instead of the camera, for UI tests and for the simulator, which has none.
//  It is not a camera recording.
//
//  -ClimbPulseSyntheticPulse 62,134-112   the heart rate of each recording in turn.
//                                         134-112 falls from 134 towards 112.
//  -ClimbPulseSyntheticSpeed 10           ten times as fast as real time
//

import AVFoundation

#if DEBUG
nonisolated final class SyntheticCamera: FrameSource, @unchecked Sendable {
    
    let events: AsyncStream<FrameEvent>
    let preview: AVCaptureSession? = nil
    
    private let eventSource: AsyncStream<FrameEvent>.Continuation
    private let rates: ClosedRange<Double>
    private let speed: Double
    private var frames: Task<Void, Never>?
    
    @MainActor private static var recordings = 0
    
    /// The camera for the next recording. Nil when the app was launched without the argument.
    @MainActor static func next() -> SyntheticCamera? {
        let defaults = UserDefaults.standard
        guard let rates = defaults.string(forKey: "ClimbPulseSyntheticPulse")?.split(separator: ","),
              !rates.isEmpty else { return nil }
        let rate = rates[min(recordings, rates.count - 1)].split(separator: "-").compactMap { Double($0) }
        recordings += 1
        guard let first = rate.first, let last = rate.last else { return nil }
        let speed = defaults.double(forKey: "ClimbPulseSyntheticSpeed")
        return SyntheticCamera(rates: min(first, last)...max(first, last), speed: speed > 0 ? speed : 1)
    }
    
    private init(rates: ClosedRange<Double>, speed: Double) {
        (events, eventSource) = AsyncStream.makeStream()
        self.rates = rates
        self.speed = speed
    }
    
    func start() {
        frames = Task.detached { [eventSource, rates, speed] in
            let clock = ContinuousClock()
            let begin = clock.now
            var beat = 0.0
            for index in 0... {
                let time = Double(index) / 30
                try? await clock.sleep(until: begin + .seconds(time / speed))
                if Task.isCancelled { return }
                
                // The finger arrives after two seconds.
                guard time > 2 else {
                    eventSource.yield(.frame(.init(timestamp: time, red: 98, green: 95)))
                    continue
                }
                let rate = rates.lowerBound + (rates.upperBound - rates.lowerBound) * exp(-(time - 2) / 20)
                beat += rate / 60 / 30
                eventSource.yield(.frame(.init(timestamp: time, red: 150, green: 40 - Self.blood(at: beat, time: time))))
            }
        }
    }
    
    func setExposure(locked: Bool) {}
    
    func stop() {
        frames?.cancel()
        eventSource.finish()
    }
    
    /// A main wave and a smaller second one in every beat, on top of slow breathing.
    private static func blood(at beat: Double, time: Double) -> Double {
        let phase = beat.truncatingRemainder(dividingBy: 1)
        return 4 * exp(-pow((phase - 0.2) / 0.11, 2))
            + 1.5 * exp(-pow((phase - 0.55) / 0.14, 2))
            + 0.8 * sin(2 * .pi * 0.22 * time)
    }
}
#endif
