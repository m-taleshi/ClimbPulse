//
//  BeatingHeart.swift
//  ClimbPulse
//

import AVFoundation
import SwiftUI

/// The heart of the app. It beats once whenever `beats` changes.
struct BeatingHeart: View {
    let beats: Int
    /// Fills the heart with the live camera image. A finger on the lens makes it glow red.
    var camera: AVCaptureSession?
    
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    var body: some View {
        let isStill = reduceMotion
        Group {
            if let camera {
                CameraPreviewView(session: camera)
                    .background(Color.raised)
            } else {
                Color.heart
            }
        }
        .mask {
            Image(systemName: "heart.fill")
                .resizable()
                .scaledToFit()
        }
        .keyframeAnimator(initialValue: 1.0, trigger: beats) { content, strength in
            content
                .scaleEffect(isStill ? 1 : strength)
                .opacity(isStill ? 2 - strength : 1)
        } keyframes: { _ in
            // The two quick thrusts of a heartbeat.
            CubicKeyframe(1.17, duration: 0.09)
            CubicKeyframe(1.04, duration: 0.08)
            CubicKeyframe(1.12, duration: 0.08)
            SpringKeyframe(1.0, duration: 0.3, spring: .init(response: 0.3, dampingRatio: 0.7))
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    @Previewable @State var beats = 0
    BeatingHeart(beats: beats)
        .frame(width: 160, height: 160)
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(0.9))
                beats += 1
            }
        }
}
