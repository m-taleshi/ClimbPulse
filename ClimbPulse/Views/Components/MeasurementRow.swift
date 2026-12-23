//
//  MeasurementRow.swift
//  ClimbPulse
//

import SwiftUI

/// One measurement in a list.
struct MeasurementRow: View {
    let measurement: Measurement
    /// Also shows the day, outside a list that is sorted by days.
    var showsDay = false
    
    @Environment(\.dynamicTypeSize) private var typeSize
    
    var body: some View {
        // With very large text the number goes below the name.
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 14))
        HStack(spacing: 14) {
            Image(systemName: measurement.label?.symbol ?? "heart")
                .font(.title3)
                .foregroundStyle(measurement.color)
                .frame(width: 32)
                .accessibilityHidden(true)
            layout {
                VStack(alignment: .leading, spacing: 2) {
                    Text(measurement.label?.name ?? "No label")
                        .font(.headline)
                        .foregroundStyle(measurement.label == nil ? Color.inkSoft : Color.ink)
                    Text(details)
                        .font(.subheadline)
                        .foregroundStyle(Color.inkSoft)
                        .lineLimit(typeSize.isAccessibilitySize ? 5 : 2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                heartRate
            }
        }
        .padding(.vertical, 4)
        .frame(minHeight: 44)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
    
    private var heartRate: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(measurement.bpm, format: .number)
                .font(.display(.title2))
                .monospacedDigit()
            Text("BPM")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.inkSoft)
        }
        .foregroundStyle(Color.ink)
        .fixedSize()
    }
    
    private var details: String {
        let time = showsDay ? measurement.timestamp.relativeDayAndTime : measurement.timestamp.formatted(date: .omitted, time: .shortened)
        let length = measurement.isLong ? measurement.duration.inWords : nil
        return [time, length, measurement.quality == .noisy ? "Noisy signal" : nil, measurement.note]
            .compactMap { $0 }
            .joined(separator: ", ")
    }
}

extension Date {
    /// "Today", "Yesterday", or the date.
    var relativeDay: String {
        Self.relativeDayFormatter.string(from: self)
    }
    
    var relativeDayAndTime: String {
        "\(relativeDay) at \(formatted(date: .omitted, time: .shortened))"
    }
    
    private static let relativeDayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        formatter.doesRelativeDateFormatting = true
        return formatter
    }()
}
