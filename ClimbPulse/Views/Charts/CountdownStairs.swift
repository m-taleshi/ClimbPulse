//
//  CountdownStairs.swift
//  ClimbPulse
//

import SwiftUI

/// Time as a staircase. The heart walks up while measuring.
struct CountdownStairs<Heart: View>: View {
    /// From 0 to 1. Expected once per second; the way in between is animated.
    /// Before the countdown it is nil: the heart is large and there are no stairs.
    let progress: Double?
    let heartSize: CGFloat
    @ViewBuilder let heart: Heart
    
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    private let lineWidth: CGFloat = 9
    
    var body: some View {
        GeometryReader { geometry in
            let stairs = CountdownPath(topInset: heartSize + lineWidth)
            let rect = CGRect(origin: .zero, size: geometry.size)
            let place = stairs.place(at: progress ?? 0, in: rect, heartSize: heartSize)
            let style = StrokeStyle(lineWidth: lineWidth, lineJoin: .miter)
            let isCounting = progress != nil
            let walk = Animation.linear(duration: 1)
            
            Group {
                stairs
                    .stroke(Color.hairline, style: style)
                stairs
                    .trim(from: 0, to: place.share)
                    .stroke(Color.ink, style: style)
                    .animation(walk, value: progress)
            }
            .opacity(isCounting ? 1 : 0)
            .animation(.settle, value: isCounting)
            
            let size = isCounting ? heartSize : min(rect.width, rect.height)
            let x = isCounting ? place.point.x : rect.midX
            let y = isCounting ? place.point.y - heartSize / 2 - lineWidth / 2 - 3 : rect.midY
            heart
                .frame(width: size, height: size)
                .animation(.settle, value: isCounting)
                .offset(x: x - size / 2)
                .animation(progress == 0 ? .settle : walk, value: progress)
                .offset(y: y - size / 2)
                .animation(reduceMotion || progress == 0 ? .settle : .hop, value: y)
        }
        .accessibilityHidden(true)
    }
}

/// Ten steps with the same size.
nonisolated struct CountdownPath: Shape {
    static let steps = 10
    /// Room above the highest step.
    let topInset: CGFloat
    
    func path(in rect: CGRect) -> Path {
        Path { path in
            let tread = rect.width / CGFloat(Self.steps)
            for step in 0..<Self.steps {
                let start = CGPoint(x: rect.minX + CGFloat(step) * tread, y: height(of: step, in: rect))
                if step == 0 { path.move(to: start) } else { path.addLine(to: start) }
                path.addLine(to: CGPoint(x: start.x + tread, y: start.y))
            }
        }
    }
    
    /// Where the heart stands at a time, and which share of the line is behind it.
    func place(at progress: Double, in rect: CGRect, heartSize: CGFloat) -> (point: CGPoint, share: CGFloat) {
        // A first layout can come without any room.
        guard rect.width > 0 else { return (rect.origin, 0) }
        let progress = min(max(progress, 0), 1)
        let x = heartSize / 2 + progress * (rect.width - heartSize)
        let step = min(Int(x / rect.width * CGFloat(Self.steps)), Self.steps - 1)
        let riser = abs(height(of: 1, in: rect) - height(of: 0, in: rect))
        let length = rect.width + riser * CGFloat(Self.steps - 1)
        let share = progress == 1 ? 1 : (x + CGFloat(step) * riser) / length
        return (CGPoint(x: x, y: height(of: step, in: rect)), share)
    }
    
    private func height(of step: Int, in rect: CGRect) -> CGFloat {
        let top = rect.minY + topInset
        let bottom = rect.maxY - 6
        let share = CGFloat(step) / CGFloat(Self.steps - 1)
        return bottom - (bottom - top) * share
    }
}

#Preview {
    CountdownStairs(progress: 0.45, heartSize: 44) { BeatingHeart(beats: 0) }
        .padding()
        .background(Color.paper)
}
