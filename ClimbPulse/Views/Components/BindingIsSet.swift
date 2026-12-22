//
//  BindingIsSet.swift
//  ClimbPulse
//
//  Shows an alert while an optional message is set, and clears the message when it closes.
//

import SwiftUI

extension Binding where Value == Bool {
    static func isSet<Wrapped>(_ optional: Binding<Wrapped?>) -> Binding<Bool> {
        Binding(
            get: { optional.wrappedValue != nil },
            set: { if !$0 { optional.wrappedValue = nil } }
        )
    }
}
