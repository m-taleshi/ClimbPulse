//
//  Typography.swift
//  ClimbPulse
//

import SwiftUI
import UIKit

extension Font {
    /// The rounded system font in bold. For titles and measured numbers. Everything else uses
    /// the plain text styles.
    static func display(_ style: TextStyle) -> Font {
        .system(style, design: .rounded, weight: .bold)
    }
    
    static func display(size: CGFloat) -> Font {
        .system(size: size, weight: .bold, design: .rounded)
    }
}

/// Gives navigation bar titles the same type. SwiftUI has no modifier for it.
enum NavigationTitleStyle {
    static func apply() {
        let bar = UINavigationBar.appearance()
        bar.largeTitleTextAttributes = attributes(size: 34, style: .largeTitle)
        bar.titleTextAttributes = attributes(size: 17, style: .headline)
    }
    
    private static func attributes(size: CGFloat, style: UIFont.TextStyle) -> [NSAttributedString.Key: Any] {
        let system = UIFont.systemFont(ofSize: size, weight: .bold)
        let rounded = system.fontDescriptor.withDesign(.rounded) ?? system.fontDescriptor
        let font = UIFont(descriptor: rounded, size: size)
        return [
            .font: UIFontMetrics(forTextStyle: style).scaledFont(for: font),
            .foregroundColor: UIColor.ink
        ]
    }
}
