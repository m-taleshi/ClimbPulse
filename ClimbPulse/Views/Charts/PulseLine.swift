//
//  PulseLine.swift
//  ClimbPulse
//

import SwiftUI

/// The live pulse. The newest point is on the right, and older ones fade out.
struct PulseLine: View {
    /// This view reads the samples itself, so only it is drawn again for every camera frame.
    let recording: RecordingSession
    var color = Color.heart
    
    private let seconds = 5.0
    private let headSize: CGFloat = 11
    
    var body: some View {
        let samples = recording.waveform
        Canvas { context, size in
            guard let end = samples.last?.timestamp, samples.count > 2 else { return }
            let strongest = max(samples.reduce(0) { max($0, abs($1.value)) }, 1)
            let width = size.width - headSize
            let points = samples.filter { $0.timestamp > end - seconds }.map { sample in
                CGPoint(
                    x: width * (1 - (end - sample.timestamp) / seconds),
                    y: size.height / 2 - sample.value / strongest * (size.height / 2 - headSize)
                )
            }
            context.stroke(
                Path { $0.addLines(points) },
                with: .color(color),
                style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round)
            )
            if let head = points.last {
                let dot = CGRect(x: head.x - headSize / 2, y: head.y - headSize / 2, width: headSize, height: headSize)
                context.fill(Path(ellipseIn: dot), with: .color(.ink))
            }
        }
        .mask {
            LinearGradient(
                stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.3)],
                startPoint: .leading, endPoint: .trailing
            )
        }
        .accessibilityHidden(true)
    }
}
