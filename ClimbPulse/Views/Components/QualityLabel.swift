//
//  QualityLabel.swift
//  ClimbPulse
//

import SwiftUI

/// Says in words how regular the pulse signal was.
struct QualityLabel: View {
    let quality: SignalQuality
    
    var body: some View {
        switch quality {
        case .good:
            Label("Good signal", systemImage: "checkmark.circle.fill")
        case .noisy:
            Label("Noisy signal. Some beats were hard to find.", systemImage: "exclamationmark.triangle.fill")
        }
    }
}
