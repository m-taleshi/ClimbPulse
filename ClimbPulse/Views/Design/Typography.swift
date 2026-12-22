//
//  Typography.swift
//  ClimbPulse
//

import SwiftUI
import UIKit

extension Font {
    /// The system font, wide and heavy. For titles and measured numbers. Everything else uses
    /// the plain text styles.
    static func display(_ style: TextStyle) -> Font {
        .system(style, weight: .heavy).width(.expanded)
    }
    
    static func display(size: CGFloat) -> Font {
        .system(size: size, weight: .heavy).width(.expanded)
    }
}

/// Gives navigation bar titles the same type. SwiftUI has no modifier for it.
enum NavigationTitleStyle {
    static func apply() {
        let bar = UINavigationBar.appearance()
        bar.largeTitleTextAttributes = attributes(size: 32, style: .largeTitle)
        bar.titleTextAttributes = attributes(size: 16, style: .headline)
    }
    
    private static func attributes(size: CGFloat, style: UIFont.TextStyle) -> [NSAttributedString.Key: Any] {
        let font = UIFont.systemFont(ofSize: size, weight: .heavy, width: .expanded)
        return [
            .font: UIFontMetrics(forTextStyle: style).scaledFont(for: font),
            .foregroundColor: UIColor.ink
        ]
    }
}
