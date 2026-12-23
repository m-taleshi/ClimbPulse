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

/// Gives navigation bars the type and the color of the pages. SwiftUI has no modifier for the type.
enum NavigationBarStyle {
    static func apply() {
        let bar = UINavigationBar.appearance()
        bar.scrollEdgeAppearance = appearance(background: .clear)
        // Text that scrolls under the bar does not show through its title. The hard scroll edge of
        // iOS 26 does this too, but then the bar keeps its colors when the phone switches to dark mode.
        bar.standardAppearance = appearance(background: .paper)
    }
    
    private static func appearance(background: UIColor) -> UINavigationBarAppearance {
        let appearance = UINavigationBarAppearance()
        appearance.configureWithTransparentBackground()
        appearance.backgroundColor = background
        appearance.largeTitleTextAttributes = attributes(size: 34, style: .largeTitle)
        appearance.titleTextAttributes = attributes(size: 17, style: .headline)
        return appearance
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
