//
//  Comparison.swift
//  ClimbPulse
//
//  Two measurements side by side: the Before and After of a test, or any two that someone picks.
//

import Foundation

struct Comparison: Hashable, Identifiable {
    /// The earlier one.
    let first: Measurement
    let second: Measurement
    
    /// In any order.
    init(_ one: Measurement, _ other: Measurement) {
        (first, second) = one.timestamp <= other.timestamp ? (one, other) : (other, one)
    }
    
    var id: UUID { second.id }
    var measurements: [Measurement] { [first, second] }
    var activity: Activity? { second.activity }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(first.id)
        hasher.combine(second.id)
    }
    
    // MARK: - Facts
    
    /// How many beats per minute the second measurement is above the first.
    var change: Int { second.bpmAtStart - first.bpmAtStart }
    /// Whether its numbers are not those of the whole recordings.
    var isAboutTheStart: Bool { measurements.contains(where: \.isLong) }
    /// Seconds from the end of the first measurement to the beginning of the second.
    var timeBetween: TimeInterval { max(second.start.timeIntervalSince(first.timestamp), 0) }
    /// Seconds from the end of the activity to the beginning of the second. Only a guided test knows.
    var delay: TimeInterval? {
        activity.map { max(second.start.timeIntervalSince($0.start) - $0.duration, 0) }
    }
    
    // MARK: - Tests
    
    /// Seconds. An After belongs to a Before or Resting that is not older than this. In a guided
    /// test they belong together after any time.
    static let longestTest: TimeInterval = 6 * 3600
    /// Seconds. A clock that runs for longer was forgotten.
    static let longestActivity: TimeInterval = 24 * 3600
    /// Seconds. An older Before says little about an activity that has not begun yet.
    static let longestWait: TimeInterval = 3600
    
    /// Every After with the measurement at rest that belongs to it. The newest test first.
    static func tests(in measurements: [Measurement]) -> [Comparison] {
        var tests: [Comparison] = []
        /// The Before of a guided test.
        var before: Measurement?
        /// The latest Before or Resting.
        var rest: Measurement?
        for measurement in measurements.sorted(by: { $0.timestamp < $1.timestamp }) {
            switch measurement.label {
            case .before?:
                (before, rest) = (measurement, measurement)
            case .resting?:
                rest = measurement
            case .after?:
                if let before, measurement.activity != nil {
                    tests.append(Comparison(before, measurement))
                } else if let rest, measurement.timestamp.timeIntervalSince(rest.timestamp) <= longestTest {
                    tests.append(Comparison(rest, measurement))
                }
                // Each of them belongs to one After only.
                (before, rest) = (nil, nil)
            default:
                break
            }
        }
        return tests.reversed()
    }
    
    /// The latest Before, when it still waits for its After.
    static func openBefore(in measurements: [Measurement], now: Date = .now) -> Measurement? {
        waitingBefore(in: measurements).flatMap { now.timeIntervalSince($0.timestamp) <= longestTest ? $0 : nil }
    }
    
    /// The latest Before without an After, however old it is.
    private static func waitingBefore(in measurements: [Measurement]) -> Measurement? {
        let newest = measurements
            .filter { $0.label == .before || $0.label == .after }
            .max { $0.timestamp < $1.timestamp }
        return newest?.label == .before ? newest : nil
    }
    
    /// The Before of a test to go on with: its activity is running, or it is recent.
    static func unfinishedTest(
        in measurements: [Measurement],
        running: RunningActivity?,
        now: Date = .now
    ) -> Measurement? {
        guard let before = waitingBefore(in: measurements) else { return nil }
        if let running, running.before == before.id, now.timeIntervalSince(running.start) <= longestActivity {
            return before
        }
        return now.timeIntervalSince(before.timestamp) <= longestWait ? before : nil
    }
}
