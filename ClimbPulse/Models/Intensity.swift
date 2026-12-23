//
//  Intensity.swift
//  ClimbPulse
//
//  How hard an activity was for the heart, estimated from the heart rate before and after it.
//  docs/PPG_VALIDATION.md has the sources and the limits of this estimate.
//

import Foundation

nonisolated struct Intensity: Hashable {
    /// The levels of the American College of Sports Medicine, by the share of the heart-rate reserve.
    enum Level: Int, CaseIterable, Comparable {
        case veryLight, light, moderate, vigorous, nearMaximal
        
        /// The smallest share that belongs to this level.
        var start: Double {
            switch self {
            case .veryLight: 0
            case .light: 0.3
            case .moderate: 0.4
            case .vigorous: 0.6
            case .nearMaximal: 0.9
            }
        }
        
        init(share: Double) {
            self = Self.allCases.last { share >= $0.start } ?? .veryLight
        }
        
        static func < (one: Self, other: Self) -> Bool { one.rawValue < other.rawValue }
    }
    
    /// Why there is no estimate.
    enum Obstacle: Error, Equatable {
        case noBirthMonth, tooYoung, notAtRest, noRise, tooLate
    }
    
    let before: Int
    let after: Int
    /// The highest heart rate expected at this age.
    let highest: Double
    /// True when the heart had time to slow down before the After, or when nobody knows. The
    /// activity was then at least this hard.
    let isAtLeast: Bool
    
    private static let adultAge = 18
    /// BPM. A heart that beats faster is not at rest.
    private static let highestRest = 100
    /// Seconds from the end of the activity. An After that begins later is too low by much.
    private static let promptStart: TimeInterval = 30
    /// BPM. The standard error of the highest heart rate for one person.
    private static let errorOfHighest = 10.0
    
    /// - Parameters:
    ///   - age: Whole years on the day of the test.
    ///   - delay: Seconds from the end of the activity to the beginning of the After, if known.
    init(before: Int, after: Int, age: Int?, delay: TimeInterval?) throws(Obstacle) {
        // First what a birth month would not change, so that nobody adds one for nothing.
        guard after > before else { throw .noRise }
        guard before <= Self.highestRest else { throw .notAtRest }
        guard let age else { throw .noBirthMonth }
        guard age >= Self.adultAge else { throw .tooYoung }
        self.before = before
        self.after = after
        highest = 208 - 0.7 * Double(age)
        isAtLeast = (delay ?? .infinity) > Self.promptStart
        // "At least very light" says nothing.
        if isAtLeast, levels.lowerBound == .veryLight { throw .tooLate }
    }
    
    /// How far the heart rate went on its way from the Before to the highest one, from 0 to 1.
    var share: Double { share(of: highest) }
    
    /// Two levels when the error of the highest heart rate can change the level. Only the lower
    /// one is known when the activity was at least this hard.
    var levels: ClosedRange<Level> {
        let easiest = Level(share: share(of: highest + Self.errorOfHighest))
        let hardest = Level(share: share(of: highest - Self.errorOfHighest))
        return easiest...(isAtLeast ? easiest : hardest)
    }
    
    /// The heart rate at which a level begins.
    func heartRate(at level: Level) -> Double { Double(before) + level.start * (highest - Double(before)) }
    
    private func share(of highest: Double) -> Double {
        min(Double(after - before) / max(highest - Double(before), 1), 1)
    }
}

extension Comparison {
    /// A measurement at rest and one after an activity. Only then its change tells how hard that was.
    var isTest: Bool {
        (first.label == .before || first.label == .resting) && second.label == .after
    }
    
    /// - Parameter birthDate: Any day in the month of birth, in seconds since 1970, as in the profile.
    func intensity(birthDate: Double?) -> Result<Intensity, Intensity.Obstacle> {
        let age = birthDate.flatMap { birth in
            Calendar.current.dateComponents([.year], from: Date(timeIntervalSince1970: birth), to: second.timestamp).year
        }
        return Result { () throws(Intensity.Obstacle) in
            // Without its start, a long After is like one that began too late.
            try Intensity(
                before: first.bpmAtStart, after: second.bpmAtStart, age: age, delay: second.isStartKnown ? delay : nil
            )
        }
    }
}
