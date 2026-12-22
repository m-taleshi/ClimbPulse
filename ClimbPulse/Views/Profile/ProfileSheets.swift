//
//  ProfileSheets.swift
//  ClimbPulse
//

import SwiftUI

struct BirthMonthSheet: View {
    @Binding var birthDate: Double?
    @State private var date: Date
    
    init(birthDate: Binding<Double?>) {
        _birthDate = birthDate
        let start = birthDate.wrappedValue.map { Date(timeIntervalSince1970: $0) }
        _date = State(initialValue: start ?? Calendar.current.date(byAdding: .year, value: -25, to: .now) ?? .now)
    }
    
    var body: some View {
        ValueSheet(title: "Birth Month & Year", canRemove: birthDate != nil) {
            MonthPicker(date: $date)
        } onSave: {
            birthDate = date.timeIntervalSince1970
        } onRemove: {
            birthDate = nil
        }
    }
}

struct NumberSheet: View {
    let title: String
    let unit: String
    let range: ClosedRange<Int>
    @Binding var value: String
    @State private var number: Int
    
    init(title: String, unit: String, range: ClosedRange<Int>, start: Int, value: Binding<String>) {
        self.title = title
        self.unit = unit
        self.range = range
        _value = value
        _number = State(initialValue: Int(value.wrappedValue) ?? start)
    }
    
    var body: some View {
        ValueSheet(title: title, canRemove: !value.isEmpty) {
            Picker(title, selection: $number) {
                ForEach(range, id: \.self) { Text("\($0) \(unit)") }
            }
            .pickerStyle(.wheel)
            .labelsHidden()
        } onSave: {
            value = "\(number)"
        } onRemove: {
            value = ""
        }
    }
}

/// A sheet with one wheel. Nothing changes until the person taps Save.
private struct ValueSheet<Wheel: View>: View {
    let title: String
    let canRemove: Bool
    @ViewBuilder let wheel: Wheel
    let onSave: () -> Void
    let onRemove: () -> Void
    
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            VStack {
                wheel
                if canRemove {
                    Button("Remove", role: .destructive) {
                        onRemove()
                        dismiss()
                    }
                    .frame(minHeight: 44)
                }
            }
            .frame(maxHeight: .infinity)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave()
                        dismiss()
                    }
                }
            }
        }
        .tint(.ink)
    }
}

/// Month and year without a day. SwiftUI has no such picker.
private struct MonthPicker: UIViewRepresentable {
    @Binding var date: Date
    
    func makeUIView(context: Context) -> UIDatePicker {
        let picker = UIDatePicker()
        picker.datePickerMode = .yearAndMonth
        picker.preferredDatePickerStyle = .wheels
        picker.maximumDate = .now
        picker.date = date
        picker.addTarget(context.coordinator, action: #selector(Coordinator.changed), for: .valueChanged)
        return picker
    }
    
    func updateUIView(_ picker: UIDatePicker, context: Context) {}
    
    func makeCoordinator() -> Coordinator { Coordinator(date: $date) }
    
    final class Coordinator: NSObject {
        private let date: Binding<Date>
        
        init(date: Binding<Date>) {
            self.date = date
        }
        
        @objc func changed(_ picker: UIDatePicker) {
            date.wrappedValue = picker.date
        }
        
        // See MeasurementStore. An isolated deinit aborts on the iOS 26.1 and 26.2 simulators.
        nonisolated deinit {}
    }
}
