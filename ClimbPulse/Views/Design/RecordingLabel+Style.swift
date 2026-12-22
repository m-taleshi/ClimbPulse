//
//  RecordingLabel+Style.swift
//  ClimbPulse
//

import Charts
import SwiftUI

/// Color, symbol and chart shape always come together, so nothing depends on color alone.
/// The three colors were checked for color-blind readers on the light and the dark background.
extension RecordingLabel {
    var color: Color {
        switch self {
        case .before: .stageBefore
        case .after: .stageAfter
        case .recovery: .stageRecovery
        default: .inkSoft
        }
    }
    
    var symbol: String {
        switch self {
        case .resting: "chair.fill"
        case .before: "figure.stand"
        case .after: "figure.stairs"
        case .recovery: "figure.cooldown"
        default: "tag.fill"
        }
    }
    
    var chartShape: BasicChartSymbolShape {
        switch self {
        case .before: .circle
        case .after: .triangle
        case .recovery: .square
        default: .diamond
        }
    }
}

extension Measurement {
    /// The color of the label. Without a label it is the text color.
    var color: Color { label?.color ?? .ink }
}

/// The mark that a label has in every chart, next to its name.
struct LabelMark: View {
    let label: RecordingLabel
    
    @ScaledMetric(relativeTo: .subheadline) private var size = 10
    
    var body: some View {
        label.chartShape
            .fill(label.color)
            .frame(width: size, height: size)
    }
}
