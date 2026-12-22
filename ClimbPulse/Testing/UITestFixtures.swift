//
//  UITestFixtures.swift
//  ClimbPulse
//
//  Synthetic measurements for UI tests and screenshots. They are not camera recordings.
//
//  -ClimbPulseShowFixtureResults   opens the result of a 72 BPM measurement
//  -ClimbPulseSampleHistory        starts with some weeks of tests
//

import Foundation

#if DEBUG
enum UITestFixtures {
<<<<<<< HEAD
    
    /// The result to open the app with, when a UI test asks for it.
    static let launchResult: Measurement? =
        ProcessInfo.processInfo.arguments.contains("-ClimbPulseShowFixtureResults")
        ? measurement(bpm: 72, at: Date(timeIntervalSince1970: 1_700_000_000))
        : nil
    
    /// For previews.
    static let example = measurement(bpm: 72, at: .now, label: .resting)
    
    /// Fills the store, when the launch argument asks for it. That argument also makes the store
    /// use a temporary directory.
    static func addSampleHistory(to store: MeasurementStore, now: Date = .now) {
        guard ProcessInfo.processInfo.arguments.contains("-ClimbPulseSampleHistory"),
              store.measurements.isEmpty else { return }
        for measurement in sampleHistory(now: now) {
            try? store.save(measurement)
        }
    }
    
    /// Six tests on the same stairs over five weeks, and some measurements in between.
    private static func sampleHistory(now: Date) -> [Measurement] {
        let day: TimeInterval = 86_400
        let tests: [(daysAgo: Double, before: Int, after: Int, seconds: Double, effort: Int)] = [
            (36, 66, 141, 84, 8), (29, 64, 138, 81, 7), (22, 65, 139, 79, 7),
            (15, 62, 133, 76, 6), (8, 63, 131, 74, 6), (1, 61, 128, 72, 5)
        ]
        var measurements = tests.flatMap { test -> [Measurement] in
            let end = now.addingTimeInterval(-test.daysAgo * day - 5400)
            let activity = Activity(
                start: end.addingTimeInterval(-test.seconds), duration: test.seconds,
                height: 14.3, effort: test.effort, bodyMass: 70
            )
            return [
                measurement(bpm: test.before, at: end.addingTimeInterval(-test.seconds - 40), label: .before),
                measurement(
                    bpm: test.after, at: end.addingTimeInterval(39), label: .after, slowing: 14,
                    note: "Stairs, four floors", activity: activity
                )
            ]
        }
        measurements += [
            measurement(bpm: 58, at: now.addingTimeInterval(-0.08 * day), label: .resting, note: "After waking up"),
            measurement(bpm: 61, at: now.addingTimeInterval(-4 * day), label: .resting),
            measurement(
                bpm: 112, at: now.addingTimeInterval(-5 * day), label: RecordingLabel(rawValue: "After bouldering"),
                slowing: 8, note: "Gym, 45 min", quality: .noisy
            )
        ]
        return measurements.sorted { $0.timestamp < $1.timestamp }
    }
    
    /// - Parameter slowing: How many beats per minute the heart rate falls by during the 30 seconds.
    private static func measurement(
        bpm: Int,
        at timestamp: Date,
        label: RecordingLabel? = nil,
        slowing: Double = 0,
        note: String? = nil,
        activity: Activity? = nil,
        quality: SignalQuality = .good
    ) -> Measurement {
        let rates = (0..<30).map { second -> Double in
            let breathing = 1.2 * sin(Double(second) / 1.7 + Double(bpm))
            return ((Double(bpm) + slowing * (0.5 - Double(second) / 29) + breathing) * 10).rounded() / 10
        }
        return Measurement(
            userId: "uitest-fixture", timestamp: timestamp, duration: 30, sampleRate: 30, bpm: bpm,
            quality: quality, ppgData: waveform(rates: rates), heartRates: rates,
            label: label, note: note, activity: activity
        )
    }
    
    /// A pulse with a small second wave, at 15 points per second like a saved recording.
    private static func waveform(rates: [Double]) -> [Double] {
        var beat = 0.0
        return (0..<450).map { index in
            beat += rates[index / 15] / 60 / 15
            let phase = beat.truncatingRemainder(dividingBy: 1)
            return exp(-pow((phase - 0.25) / 0.1, 2)) + 0.35 * exp(-pow((phase - 0.55) / 0.12, 2))
=======
    static let sampleBPM = 72

    /// The result to open the app with, when a UI test asks for it.
    static let launchResult: Measurement? =
        ProcessInfo.processInfo.arguments.contains("-ClimbPulseShowFixtureResults") ? sampleMeasurement : nil

    static var sampleMeasurement: Measurement {
        Measurement(
            userId: "uitest-fixture",
            timestamp: Date(timeIntervalSince1970: 1_700_000_000),
            duration: 30,
            sampleRate: 30,
            bpm: sampleBPM,
            quality: .good,
            ppgData: waveform(bpm: sampleBPM, duration: 30)
        )
    }

    /// A pulse with a small second wave, at 15 points per second like a saved recording.
    private static func waveform(bpm: Int, duration: Double) -> [Double] {
        (0..<Int(duration * 15)).map { index in
            let beat = (Double(index) / 15 * Double(bpm) / 60).truncatingRemainder(dividingBy: 1)
            return exp(-pow((beat - 0.25) / 0.1, 2)) + 0.35 * exp(-pow((beat - 0.55) / 0.12, 2))
>>>>>>> origin/main
        }
    }
}
#endif
