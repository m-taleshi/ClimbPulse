//
//  MeasurementExport.swift
//  ClimbPulse
//
//  Measurements as a table for a spreadsheet or statistics program.
//

import Foundation

struct MeasurementExport {
    let measurements: [Measurement]
    
    /// Comma-separated values, one row per measurement, the oldest first.
    var csv: String {
        let header = [
            "recorded_at", "label", "bpm", "signal_quality", "duration_s", "sample_rate_hz",
            "activity_duration_s", "height_climbed_m", "climbing_power_w", "effort_0_10", "body_mass_kg",
            "note", "device"
        ]
        let rows = measurements.sorted { $0.timestamp < $1.timestamp }.map { measurement in
            [
                measurement.timestamp.formatted(.iso8601),
                measurement.label?.name ?? "",
                String(measurement.bpm),
                measurement.quality.rawValue,
                number(measurement.duration),
                number(measurement.sampleRate),
                number(measurement.activity?.duration),
                number(measurement.activity?.height),
                number(measurement.activity?.climbingPower),
                measurement.activity?.effort.map(String.init) ?? "",
                number(measurement.activity?.bodyMass),
                measurement.note ?? "",
                measurement.deviceModel
            ]
        }
        return ([header] + rows).map { $0.map(field).joined(separator: ",") }.joined(separator: "\r\n") + "\r\n"
    }
    
    /// One decimal with a point, whatever the language of the phone.
    private func number(_ value: Double?) -> String {
        guard let value else { return "" }
        return String((value * 10).rounded() / 10)
    }
    
    /// Quotes a field that would break the table. A leading = + - @ would run as a formula in
    /// a spreadsheet, so an apostrophe goes in front of it.
    private func field(_ text: String) -> String {
        var text = text
        if let first = text.first, "=+-@".contains(first), Double(text) == nil { text = "'" + text }
        guard text.contains(where: { ",\"\n\r".contains($0) }) else { return text }
        return "\"" + text.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}
