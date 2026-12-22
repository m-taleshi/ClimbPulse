//
//  ActivityTest.swift
//  ClimbPulse
//
//  The order of a test: measure, do an activity, measure again.
//  It knows no camera and no clock, so it is tested without them.
//

import Foundation

struct ActivityTest {
    
    enum Stage {
        case before, after
        
        var label: RecordingLabel {
            switch self {
            case .before: .before
            case .after: .after
            }
        }
    }
    
    enum Step: Equatable {
        case overview
        case measuring(Stage)
        /// The Before is saved. The activity has not begun.
        case ready
        case active(since: Date)
        /// The After is saved.
        case result
    }
    
    /// Seconds. The air pressure also changes with the weather, so the barometer is not used for longer.
    static let longestClimb: TimeInterval = 600
    /// Meters. Less is not told apart from the noise and the drift of the barometer.
    static let lowestClimb = 2.0
    
    private(set) var step = Step.overview
    private(set) var before: Measurement?
    private(set) var after: Measurement?
    private var activity: Activity?
    
    /// - Parameters:
    ///   - before: Go on with this measurement instead of taking a new one.
    ///   - running: The activity that was going on when the app was left.
    init(goingOnWith before: Measurement? = nil, running: RunningActivity? = nil) {
        self.before = before
        guard let before else { return }
        step = running?.before == before.id ? .active(since: running?.start ?? before.timestamp) : .ready
    }
    
    /// What has been measured, once there is something to compare.
    var comparison: Comparison? {
        guard let before, let after else { return nil }
        return Comparison(before, after)
    }
    
    /// To save while the activity goes on.
    var running: RunningActivity? {
        guard case .active(let start) = step, let before else { return nil }
        return RunningActivity(before: before.id, start: start)
    }
    
    mutating func begin() {
        guard step == .overview else { return }
        step = .measuring(.before)
    }
    
    mutating func startActivity(at time: Date) {
        guard step == .ready else { return }
        step = .active(since: time)
    }
    
    mutating func endActivity(at time: Date, bodyMass: Double?) {
        guard case .active(let start) = step else { return }
        activity = Activity(start: start, duration: max(time.timeIntervalSince(start), 0), bodyMass: bodyMass)
        step = .measuring(.after)
    }
    
    /// Labels a finished recording and goes to the next step.
    /// - Parameter height: Meters climbed. Asked for after the measurement, because the barometer
    ///   lags a few seconds behind.
    /// - Returns: The measurement to save.
    mutating func record(_ measurement: Measurement, height: Double?) -> Measurement {
        guard case .measuring(let stage) = step else { return measurement }
        var measurement = measurement
        measurement.label = stage.label
        switch stage {
        case .before:
            before = measurement
            step = .ready
        case .after:
            if let height, height >= Self.lowestClimb, let activity, activity.duration <= Self.longestClimb {
                self.activity?.height = (height * 10).rounded() / 10
            }
            measurement.activity = activity
            after = measurement
            step = .result
        }
        return measurement
    }
    
    /// Changes the After, such as its note, once it is saved.
    /// - Returns: The measurement to save again. Nil when nothing changed.
    mutating func editAfter(_ change: (inout Measurement) -> Void) -> Measurement? {
        guard var edited = after else { return nil }
        change(&edited)
        guard edited != after else { return nil }
        after = edited
        return edited
    }
    
    /// Takes the Before again.
    /// - Returns: The measurement to delete.
    mutating func measureBeforeAgain() -> Measurement? {
        guard step == .ready else { return nil }
        defer { before = nil }
        step = .measuring(.before)
        return before
    }
    
    /// One step back, when a recording or the activity is cancelled. Everything saved stays.
    mutating func goBack() {
        switch step {
        case .measuring(.before): step = .overview
        case .active: step = .ready
        case .measuring(.after): step = activity.map { .active(since: $0.start) } ?? .ready
        case .overview, .ready, .result: break
        }
    }
}
