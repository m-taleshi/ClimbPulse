//
//  Comparison+Text.swift
//  ClimbPulse
//

import Foundation

extension Comparison {
    /// "+63 BPM"
    var signedChange: String { (change > 0 ? "+\(change)" : change < 0 ? "−\(-change)" : "0") + " BPM" }
    
    /// The result in one sentence. It describes and does not judge.
    var summary: String {
        switch change {
        case 1...: "Your heart rate rose by \(change) BPM."
        case 0: "Your heart rate was the same."
        default: "Your heart rate was \(-change) BPM lower."
        }
    }
    
    /// Which part of the recordings the numbers are from, when that is not all of them.
    var startText: String? {
        let unknown = measurements.filter { !$0.isStartKnown }.map(name)
        return switch unknown.count {
        case 1: "The first 30 seconds of \(unknown[0]) could not be read. Its number is from the whole recording."
        case 2: "The first 30 seconds could not be read. The numbers are from the whole recordings."
        default: isAboutTheStart ? "The numbers are from the first 30 seconds, so that tests can be compared." : nil
        }
    }
    
    /// "Moderate to vigorous", for a test of a person who gave a birth month.
    func intensityWords(birthDate: Double?) -> String? {
        isTest ? try? intensity(birthDate: birthDate).get().words : nil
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
}

extension Intensity {
    /// "Moderate to vigorous", or "At least moderate" for a heart that had time to slow down.
    var words: String {
        guard !isAtLeast else { return "At least \(levels.lowerBound.name)" }
        let lowest = levels.lowerBound.capitalizedName
        return levels.lowerBound == levels.upperBound ? lowest : "\(lowest) to \(levels.upperBound.name)"
    }
    
    /// The estimates are rounded, because they are not exact.
    var roundedHighest: Int { Int((highest / 5).rounded()) * 5 }
    var roundedShare: String { ((share * 20).rounded() / 20).wholePercent }
    
    var explanation: String {
        let rise = "Your heart rate rose from \(before) to \(after) BPM."
        guard Double(after) < highest else {
            return "\(rise) The highest one expected at your age is around \(roundedHighest)."
        }
        return "\(rise) That is about \(roundedShare) of the way to the highest one expected at your age, around \(roundedHighest)."
    }
}

extension Intensity.Level {
    var name: String {
        switch self {
        case .veryLight: "very light"
        case .light: "light"
        case .moderate: "moderate"
        case .vigorous: "vigorous"
        case .nearMaximal: "near maximal"
        }
    }
    
    var capitalizedName: String { name.capitalizedFirst }
}

extension String {
    /// The same text with a capital first letter.
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}

extension Double {
    /// 0.638 is "64%".
    var wholePercent: String { formatted(.percent.precision(.fractionLength(0))) }
    
    /// 14.3 is "14.3 m".
    var inMeters: String { "\(formatted(.number.precision(.fractionLength(1)))) m" }
    
    /// Seconds as "1 min, 12 sec".
    var inWords: String {
        Duration.seconds(rounded()).formatted(
            // Rounded down, because 23 hr 59 min 50 sec would become "24 hr, 0 min".
            .units(
                allowed: [.days, .hours, .minutes, .seconds], width: .abbreviated, maximumUnitCount: 2,
                fractionalPart: .hide(rounded: .down)
            )
        )
    }
}
