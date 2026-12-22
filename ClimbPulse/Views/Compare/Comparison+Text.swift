//
//  Comparison+Text.swift
//  ClimbPulse
//

import Foundation

extension Comparison {
    /// The result in one sentence. It describes and does not judge.
    var summary: String {
        switch change {
        case 1...: "Your heart rate rose by \(change) BPM."
        case 0: "Your heart rate was the same."
        default: "Your heart rate was \(-change) BPM lower."
        }
    }
    
    /// The label, or the place in the order when both have the same one.
    func name(of measurement: Measurement) -> String {
        if first.label != second.label, let label = measurement.label { return label.shortName }
        return measurement.id == first.id ? "First" : "Second"
    }
    
    /// How long the activity took: the clock of a guided test, or the time between the measurements.
    var activityTime: String {
        activity.map { $0.duration.inWords } ?? "\(timeBetween.inWords) between"
    }
    
    /// Both heart rates as text for someone else.
    var shareText: String {
        var lines = [
            "ClimbPulse, \(second.timestamp.formatted(date: .abbreviated, time: .shortened))",
            "\(name(of: first)): \(first.bpm) BPM",
            "\(name(of: second)): \(second.bpm) BPM",
            activity == nil ? "Time between: \(timeBetween.inWords)" : "Activity: \(activityTime)"
        ]
        if let height = activity?.height { lines.append("Height climbed: \(height.inMeters)") }
        if let note = second.note { lines.append(note) }
        return lines.joined(separator: "\n")
    }
}

extension Double {
    /// 0.638 is "64%".
    var wholePercent: String { formatted(.percent.precision(.fractionLength(0))) }
    
    /// 14.3 is "14.3 m".
    var inMeters: String { "\(formatted(.number.precision(.fractionLength(1)))) m" }
    
    /// Seconds as "1 min, 12 sec".
    var inWords: String {
        Duration.seconds(rounded()).formatted(
            .units(allowed: [.days, .hours, .minutes, .seconds], width: .abbreviated, maximumUnitCount: 2)
        )
    }
}
