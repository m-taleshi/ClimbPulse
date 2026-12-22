//
//  UITestFixtures.swift
//  ClimbPulse
//
//  Synthetic measurement used only when UI tests launch with
//  -ClimbPulseShowFixtureResults. It is not a camera recording.
//

import Foundation

#if DEBUG
enum UITestFixtures {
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
        }
    }
}
#endif
