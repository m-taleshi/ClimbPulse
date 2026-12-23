//
//  RecordingLength.swift
//  ClimbPulse
//

import Foundation

/// How long a recording measures. It is chosen on the Measure tab and counts for every recording.
enum RecordingLength: Int, CaseIterable, Identifiable {
    case halfMinute = 30
    case oneMinute = 60
    case twoMinutes = 120
    case threeMinutes = 180
    
    static let key = "recording_length"
    static let usual = halfMinute
    
    var id: Self { self }
    var seconds: TimeInterval { TimeInterval(rawValue) }
    
    /// "30 seconds", "3 minutes"
    var name: String { text(width: .wide) }
    /// "30 sec", "3 min"
    var shortName: String { text(width: .abbreviated) }
    
    private func text(width: Duration.UnitsFormatStyle.UnitWidth) -> String {
        Duration.seconds(rawValue).formatted(.units(allowed: [.minutes, .seconds], width: width))
    }
}
