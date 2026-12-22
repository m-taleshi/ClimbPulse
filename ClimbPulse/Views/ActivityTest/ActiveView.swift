//
//  ActiveView.swift
//  ClimbPulse
//

import SwiftUI

/// The clock during the activity. The button is large, for a hand that is on the move.
struct ActiveView: View {
    let start: Date
    /// Meters climbed. Nil without a barometer.
    let height: Double?
    let onEnd: () -> Void
    let onCancel: () -> Void
    
    @ScaledMetric(relativeTo: .largeTitle) private var clockSize = 92
    @State private var isShort = true
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    
    var body: some View {
        Group {
            if verticalSizeClass == .compact {
                HStack(spacing: 40) {
                    VStack(alignment: .leading, spacing: 16) {
                        clock
                        endButton
                    }
                    stairs
                }
            } else {
                ViewThatFits(in: .vertical) {
                    VStack(alignment: .leading, spacing: 24) {
                        clock
                        stairs
                        endButton
                    }
                    // Very large text needs the room of the drawing.
                    VStack(alignment: .leading, spacing: 24) {
                        clock
                        Spacer(minLength: 0)
                        endButton
                    }
                }
            }
        }
        .foregroundStyle(Color.ink)
        .readableColumn()
        .padding(.vertical, 12)
        .closeBar(title: "Stop the Clock", onClose: onCancel)
        .background(Color.paper.ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .statusBarHidden()
        .keepsScreenAwake(isShort)
        .task {
            // After a climb-long time the phone may lock. The clock goes by the date, so it stays right.
            let left = ActivityTest.longestClimb + start.timeIntervalSinceNow
            isShort = left > 0
            try? await Task.sleep(for: .seconds(max(left, 0)))
            if !Task.isCancelled { isShort = false }
        }
        .sensoryFeedback(.start, trigger: start, condition: { _, _ in true })
    }
    
    // MARK: - Parts
    
    private var clock: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(start, style: .timer)
                .font(.display(size: min(clockSize, 120)))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .accessibilityLabel("Activity time")
            Text(status)
                .font(.title2.weight(.semibold))
                .monospacedDigit()
                .minimumScaleFactor(0.6)
                .contentTransition(.numericText(value: height ?? 0))
                .animation(.settle, value: status)
                .foregroundStyle(Color.inkSoft)
        }
    }
    
    private var stairs: some View {
        EndlessStairs().frame(minHeight: 120)
    }
    
    private var endButton: some View {
        Button(action: onEnd) {
            VStack(spacing: 4) {
                Text("I’m Done")
                    .font(.display(.title))
                Text("Measure After")
                    .font(.headline)
            }
            .minimumScaleFactor(0.6)
            .foregroundStyle(Color.paper)
            .frame(maxWidth: .infinity, minHeight: verticalSizeClass == .compact ? 76 : 116)
        }
        .glassButton(isProminent: true)
        .buttonBorderShape(.roundedRectangle(radius: 32))
    }
    
    private var status: String {
        guard isShort, let height, height >= ActivityTest.lowestClimb else { return "Measure again as soon as you stop" }
        return "\(height.formatted(.number.precision(.fractionLength(0)))) meters up"
    }
}

/// Stairs that pass by while the heart hops from step to step.
private struct EndlessStairs: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    private let step = CGSize(width: 58, height: 34)
    private let secondsPerStep = 0.62
    private let heartSize: CGFloat = 52
    
    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { timeline in
            let steps = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate / secondsPerStep
            let phase = steps.truncatingRemainder(dividingBy: 1)
            GeometryReader { geometry in
                let middle = CGPoint(x: geometry.size.width * 0.4, y: geometry.size.height * 0.62)
                line(phase: phase, middle: middle, width: geometry.size.width)
                    .stroke(Color.ink, style: StrokeStyle(lineWidth: 9, lineJoin: .miter))
                BeatingHeart(beats: 0)
                    .frame(width: heartSize, height: heartSize)
                    .position(x: middle.x, y: middle.y - heartSize / 2 - 8 - 22 * sin(.pi * phase))
            }
        }
        .mask {
            LinearGradient(
                stops: [
                    .init(color: .clear, location: 0), .init(color: .black, location: 0.18),
                    .init(color: .black, location: 0.82), .init(color: .clear, location: 1)
                ],
                startPoint: .leading, endPoint: .trailing
            )
        }
        .clipped()
        .accessibilityHidden(true)
    }
    
    /// The step under the heart sinks away to the lower left while the next one takes its place.
    private func line(phase: Double, middle: CGPoint, width: CGFloat) -> Path {
        Path { path in
            let count = Int(width / step.width) + 3
            for number in -count...count {
                let position = CGFloat(number) - eased(phase)
                let start = CGPoint(x: middle.x + (position - 0.5) * step.width, y: middle.y - position * step.height)
                if number == -count { path.move(to: start) } else { path.addLine(to: start) }
                path.addLine(to: CGPoint(x: start.x + step.width, y: start.y))
            }
        }
    }
    
    private func eased(_ phase: Double) -> Double {
        phase * phase * (3 - 2 * phase)
    }
}

#Preview {
    ActiveView(start: .now, height: 8.4, onEnd: {}, onCancel: {})
}
