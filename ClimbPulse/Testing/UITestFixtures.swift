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
            ppgData: [0.1, 0.5, 1.0, 0.5, 0.1, 0.5, 1.0]
        )
    }
}
#endif
