//
//  FlowLayout.swift
//  ClimbPulse
//

import SwiftUI

/// Places views next to each other and starts a new line when there is no more room.
nonisolated struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    var lineSpacing: CGFloat = 8
    
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let lines = lines(of: subviews, width: proposal.width ?? .infinity)
        return CGSize(
            width: lines.map(\.width).max() ?? 0,
            height: lines.reduce(0) { $0 + $1.height } + lineSpacing * CGFloat(max(lines.count - 1, 0))
        )
    }
    
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        let width = proposal.width ?? bounds.width
        for line in lines(of: subviews, width: width) {
            var x = bounds.minX
            for index in line.items {
                let size = subviews[index].sizeThatFits(ProposedViewSize(width: width, height: nil))
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += line.height + lineSpacing
        }
    }
    
    private struct Line {
        var items: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }
    
    private func lines(of subviews: Subviews, width: CGFloat) -> [Line] {
        var lines = [Line()]
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(ProposedViewSize(width: width, height: nil))
            if let last = lines.last, !last.items.isEmpty, last.width + spacing + size.width > width {
                lines.append(Line())
            }
            var line = lines.removeLast()
            line.width += size.width + (line.items.isEmpty ? 0 : spacing)
            line.height = max(line.height, size.height)
            line.items.append(index)
            lines.append(line)
        }
        return lines
    }
}
