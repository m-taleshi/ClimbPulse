//
//  RecordingProblemView.swift
//  ClimbPulse
//

import SwiftUI

/// Shown instead of the recording when it cannot go on.
struct RecordingProblemView: View {
    let problem: RecordingProblem
    let onRetry: () -> Void
    let onClose: () -> Void
    
    @Environment(\.openURL) private var openURL
    
    var body: some View {
        GeometryReader { screen in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Image(systemName: symbol)
                        .font(.system(size: 52))
                        .foregroundStyle(Color.heart)
                        .padding(.bottom, 8)
                        .accessibilityHidden(true)
                    Text(problem.title)
                        .font(.display(.title))
                        .foregroundStyle(Color.ink)
                    Text(problem.advice)
                        .font(.title3)
                        .foregroundStyle(Color.inkSoft)
                }
                .fixedSize(horizontal: false, vertical: true)
                .readableColumn()
                .padding(.vertical, 32)
                .frame(minHeight: screen.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .bottomActions {
            ActionPair(isStacked: true) {
                if problem == .accessDenied {
                    ActionButton(title: "Open Settings", symbol: "gear") {
                        if let settings = URL(string: UIApplication.openSettingsURLString) { openURL(settings) }
                    }
                } else if problem != .noCamera {
                    ActionButton(title: "Try Again", symbol: "arrow.clockwise", action: onRetry)
                }
                ActionButton(title: "Close", symbol: "xmark", isProminent: false, action: onClose)
            }
        }
    }
    
    private var symbol: String {
        switch problem {
        case .accessDenied, .noCamera, .cameraFailed: "video.slash.fill"
        case .interrupted: "pause.circle.fill"
        case .noFinger: "hand.point.up.left.fill"
        case .noPulse: "heart.slash.fill"
        }
    }
}

#Preview {
    RecordingProblemView(problem: .noPulse, onRetry: {}, onClose: {})
        .background(Color.paper)
}
