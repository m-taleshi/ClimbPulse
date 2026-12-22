//
//  Metrics.swift
//  ClimbPulse
//

import SwiftUI

enum Metrics {
    /// Space between two sections of a page.
    static let section: CGFloat = 40
    /// Text and controls do not get wider than this on an iPad.
    static let readableWidth: CGFloat = 620
}

extension View {
    /// The large title of a page. On an iPad it stands in the middle, above the column of text.
    func pageTitle(_ title: String) -> some View {
        modifier(PageTitle(title: title))
    }
    
    /// Keeps the rows of a list in the same column as the text of the other pages.
    func readableRows() -> some View {
        modifier(ReadableRows())
    }
    
    /// The words inside a chart have little room, so they stop growing at some point. What they say
    /// is also in the text around the chart.
    func chartTextSize() -> some View {
        dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }
    
    /// The background of every page. Text that scrolls under the bar at the top does not show
    /// through its title.
    @ViewBuilder
    func pageBackground() -> some View {
        if #available(iOS 26, *) {
            background(Color.paper).scrollEdgeEffectStyle(.hard, for: .top)
        } else {
            background(Color.paper).toolbarBackground(Color.paper, for: .navigationBar, .tabBar)
        }
    }
    
    /// The system page margins, so that content lines up with the title of the page. On wide
    /// screens it is a column in the middle.
    func readableColumn() -> some View {
        frame(maxWidth: Metrics.readableWidth, alignment: .leading)
            .scenePadding(.horizontal)
            .frame(maxWidth: .infinity)
    }
}

private struct PageTitle: ViewModifier {
    let title: String
    @Environment(\.horizontalSizeClass) private var width
    
    func body(content: Content) -> some View {
        content
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(width == .regular ? .inline : .large)
    }
}

private struct ReadableRows: ViewModifier {
    @State private var margin: CGFloat = 0
    
    func body(content: Content) -> some View {
        content
            .contentMargins(.horizontal, margin > 0 ? margin : nil, for: .scrollContent)
            .onGeometryChange(for: CGFloat.self) { geometry in
                max((geometry.size.width - Metrics.readableWidth) / 2 - 20, 0)
            } action: { margin = $0 }
    }
}
