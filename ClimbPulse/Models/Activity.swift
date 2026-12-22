//
//  Activity.swift
//  ClimbPulse
//

import Foundation

/// What someone did between the Before and the After of a test, such as climbing stairs.
nonisolated struct Activity: Codable, Equatable, Sendable {
    let start: Date
    /// Seconds.
    let duration: TimeInterval
    /// Meters climbed, from the phone's barometer. Nil when the person did not go up, or when it
    /// could not be measured.
    var height: Double?
    /// How hard it felt, from 0 (no effort) to 10 (as hard as possible). Nil when not rated.
    var effort: Int?
    /// Kilograms, from the profile on the day of the activity.
    var bodyMass: Double?
    
    /// Mean climbing power in watts: body mass × gravity × height ÷ time. Only for a climb that is
    /// as fast as slow stair climbing. Otherwise lifting the body is not what the effort went into.
    var climbingPower: Double? {
        guard let height, let bodyMass, duration > 0, height / duration >= Self.slowestClimb else { return nil }
        return bodyMass * 9.807 * height / duration
    }
    
    /// Meters per second.
    private static let slowestClimb = 0.1
}

/// An activity that is going on. A long one can outlive the app in memory, so it is kept in UserDefaults.
struct RunningActivity: Codable, Equatable {
    /// The Before measurement of the test.
    let before: UUID
    let start: Date
    
    private static let key = "running_activity"
    
    static var current: RunningActivity? {
        get {
            UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode(Self.self, from: $0) }
        }
        set {
            UserDefaults.standard.set(newValue.flatMap { try? JSONEncoder().encode($0) }, forKey: key)
        }
    }
}
