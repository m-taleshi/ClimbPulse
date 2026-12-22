//
//  KeepsScreenAwake.swift
//  ClimbPulse
//

import SwiftUI

extension View {
    /// The phone does not lock by itself while this view is on the screen.
    func keepsScreenAwake(_ isOn: Bool = true) -> some View {
        modifier(KeepsScreenAwake(isOn: isOn))
    }
}

private struct KeepsScreenAwake: ViewModifier {
    let isOn: Bool
    @State private var id = UUID()
    
    func body(content: Content) -> some View {
        content
            .onChange(of: isOn, initial: true) { _, isOn in
                if isOn { Self.holders.insert(id) } else { Self.holders.remove(id) }
            }
            .onDisappear { Self.holders.remove(id) }
    }
    
    /// Views that keep the screen awake can follow each other, so there can be two for a moment.
    private static var holders: Set<UUID> = [] {
        didSet { UIApplication.shared.isIdleTimerDisabled = !holders.isEmpty }
    }
}
