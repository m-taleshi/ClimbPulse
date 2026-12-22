//
//  ReadyView.swift
//  ClimbPulse
//

import SwiftUI

/// The Before is saved. The next tap starts the clock.
struct ReadyView: View {
    let before: Measurement?
    let onStart: () -> Void
    let onMeasureAgain: () -> Void
    let onClose: () -> Void
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                if let before {
                    VStack(alignment: .leading, spacing: 2) {
                        Label("Before is saved", systemImage: "checkmark.circle.fill")
                            .font(.headline)
                            .foregroundStyle(Color.inkSoft)
                        HeartRateText(bpm: before.bpm)
                        if before.quality == .noisy {
                            QualityLabel(quality: .noisy)
                                .foregroundStyle(Color.inkSoft)
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 10) {
                    Text("Now your activity")
                        .font(.display(.title))
                        .accessibilityAddTraits(.isHeader)
                    Text("Start the clock with your first step. You can lock the phone meanwhile, the time goes on.")
                        .font(.title3)
                        .foregroundStyle(Color.inkSoft)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(Color.ink)
            .readableColumn()
            .padding(.vertical, 24)
        }
        .closeBar(onClose: onClose)
        .bottomActions {
            ActionPair(isStacked: true) {
                ActionButton(title: "Start", symbol: "stopwatch", action: onStart)
                ActionButton(title: "Measure Before Again", isProminent: false, action: onMeasureAgain)
            }
        }
    }
}
