//
//  RecordingLabel.swift
//  ClimbPulse
//

import Foundation

/// What a measurement was taken for. The four standard labels, or one that the person typed.
nonisolated struct RecordingLabel: RawRepresentable, Codable, Hashable, Sendable {
    let rawValue: String
    
    static let resting = RecordingLabel(rawValue: "Resting")
    static let before = RecordingLabel(rawValue: "Before exercise")
    static let after = RecordingLabel(rawValue: "After exercise")
    static let recovery = RecordingLabel(rawValue: "Recovery")
    static let standard = [resting, before, after, recovery]
    
    init(rawValue: String) {
        self.rawValue = rawValue
    }
    
    /// A label that someone typed. Nil without any text. A standard label is recognised in any case.
    init?(typed text: String) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        self = Self.standard.first { $0.rawValue.caseInsensitiveCompare(text) == .orderedSame }
            ?? RecordingLabel(rawValue: text)
    }
    
    var name: String { rawValue }
    
    /// For chart labels and other tight places.
    var shortName: String {
        switch self {
        case .before: "Before"
        case .after: "After"
        default: rawValue
        }
    }
    
    /// After exercise, when a Before exercise still waits for it.
    @MainActor static func suggested(after measurements: [Measurement], now: Date = .now) -> RecordingLabel? {
        Comparison.openBefore(in: measurements, now: now).map { _ in after }
    }
    
    /// The standard labels, then the typed ones that are in use, the most recent first.
    static func available(in measurements: [Measurement]) -> [RecordingLabel] {
        var labels = standard
        for label in measurements.compactMap(\.label) where !labels.contains(label) {
            labels.append(label)
        }
        return labels
    }
}
