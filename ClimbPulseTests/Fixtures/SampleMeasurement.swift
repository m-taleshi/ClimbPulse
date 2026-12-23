//
//  SampleMeasurement.swift
//  ClimbPulseTests
//

import Foundation
@testable import ClimbPulse

extension ClimbPulse.Measurement {
    static let sampleDay = Date(timeIntervalSince1970: 1_735_000_000)
    
    /// - Parameter minute: When the measurement ended, in minutes of a made-up day.
    static func sample(
        _ bpm: Int,
        _ label: RecordingLabel? = nil,
        minute: Double = 0,
        duration: TimeInterval = 30,
        heartRates: [Double?]? = nil,
        startBPM: Int? = nil,
        quality: SignalQuality = .good,
        note: String? = nil,
        activity: Activity? = nil
    ) -> ClimbPulse.Measurement {
        ClimbPulse.Measurement(
            userId: "test", timestamp: sampleDay.addingTimeInterval(minute * 60),
            duration: duration, sampleRate: 30, bpm: bpm, quality: quality, ppgData: [0.1, 0.2, 0.3],
            heartRates: heartRates, startBPM: startBPM, label: label, note: note, activity: activity
        )
    }
}
