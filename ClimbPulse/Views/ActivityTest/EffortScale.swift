//
//  EffortScale.swift
//  ClimbPulse
//

import SwiftUI

/// Rates effort from 0 to 10 on a staircase. Tap a step, or slide along it.
struct EffortScale: View {
    @Binding var effort: Int?
    
    private let highest = 10
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            GeometryReader { geometry in
                HStack(alignment: .bottom, spacing: 3) {
                    ForEach(0...highest, id: \.self) { step in
                        Rectangle()
                            .fill(isReached(step) ? Color.ink : Color.hairline)
                            .frame(height: geometry.size.height * (0.16 + 0.84 * CGFloat(step) / CGFloat(highest)))
                    }
                }
                .frame(maxHeight: .infinity, alignment: .bottom)
                .contentShape(.rect)
                .onTapGesture { location in effort = step(at: location.x, width: geometry.size.width) }
                .simultaneousGesture(
                    // The page scrolls up and down, also with a finger on the steps.
                    DragGesture(minimumDistance: 12).onChanged { touch in
                        guard abs(touch.translation.width) > abs(touch.translation.height) else { return }
                        effort = step(at: touch.location.x, width: geometry.size.width)
                    }
                )
            }
            .frame(height: 96)
            .animation(.settle, value: effort)
            
            Text(effort.map { "\($0) of 10, \(Self.words(for: $0))" } ?? "Optional. Tap a step, from no effort to as hard as possible.")
                .foregroundStyle(effort == nil ? Color.inkSoft : Color.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .sensoryFeedback(.selection, trigger: effort)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Effort")
        .accessibilityValue(effort.map { "\($0) of 10, \(Self.words(for: $0))" } ?? "Not rated")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: effort = min((effort ?? -1) + 1, highest)
            case .decrement: effort = max((effort ?? 1) - 1, 0)
            @unknown default: break
            }
        }
    }
    
    private func step(at x: CGFloat, width: CGFloat) -> Int {
        min(max(Int(x / max(width, 1) * CGFloat(highest + 1)), 0), highest)
    }
    
    private func isReached(_ step: Int) -> Bool {
        effort.map { step <= $0 } ?? false
    }
    
    private static func words(for effort: Int) -> String {
        switch effort {
        case 0: "no effort"
        case 1...2: "easy"
        case 3...4: "somewhat hard"
        case 5...6: "hard"
        case 7...9: "very hard"
        default: "as hard as possible"
        }
    }
}

#Preview {
    @Previewable @State var effort: Int? = 6
    EffortScale(effort: $effort).padding().background(Color.paper)
}
