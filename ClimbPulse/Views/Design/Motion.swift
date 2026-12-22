//
//  Motion.swift
//  ClimbPulse
//

import SwiftUI

extension Animation {
    /// For things that arrive, grow, or change places.
    static let settle = Animation.spring(response: 0.5, dampingFraction: 0.78)
    /// For the heart, one step up. It lands with a small bounce.
    static let hop = Animation.spring(response: 0.36, dampingFraction: 0.55)
}

extension AnyTransition {
    /// The next step comes from below when the last one is gone, so that two texts never lie on
    /// top of each other. With Reduce Motion it only fades in.
    static func nextStep(reduceMotion: Bool) -> AnyTransition {
        let arrival = reduceMotion ? AnyTransition.opacity : .opacity.combined(with: .offset(y: 40))
        return .asymmetric(
            insertion: arrival.animation(.settle.delay(0.14)),
            removal: .opacity.animation(.easeOut(duration: 0.14))
        )
    }
}
