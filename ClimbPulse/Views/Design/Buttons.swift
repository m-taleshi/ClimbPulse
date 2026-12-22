//
//  Buttons.swift
//  ClimbPulse
//

import SwiftUI

/// The wide button at the bottom of a screen.
struct ActionButton: View {
    let title: String
    var symbol: String?
    var isProminent = true
    let action: () -> Void
    
    @Environment(\.dynamicTypeSize) private var typeSize
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let symbol { Image(systemName: symbol) }
                Text(title)
            }
            .font(.headline)
            .foregroundStyle(isProminent ? Color.paper : Color.ink)
            .lineLimit(typeSize.isAccessibilitySize ? 2 : 1)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity, minHeight: 34)
        }
        .glassButton(isProminent: isProminent)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .tint(.ink)
    }
}

/// Two buttons next to each other, or below each other when the text is large.
struct ActionPair<Buttons: View>: View {
    /// Below each other in portrait too, for long titles. In landscape there is no height for it.
    var isStacked = false
    @ViewBuilder let buttons: Buttons
    
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.verticalSizeClass) private var height
    
    var body: some View {
        if typeSize >= .xxLarge || (isStacked && height != .compact) {
            VStack(spacing: 10) { buttons }
        } else {
            HStack(spacing: 10) { buttons }
        }
    }
}

/// A round button with only a symbol. The title is for VoiceOver and for the large text viewer.
struct SymbolButton: View {
    let title: String
    let symbol: String
    let action: () -> Void
    
    var body: some View {
        Button(title, systemImage: symbol, action: action)
            .labelStyle(.iconOnly)
            .font(.headline)
            .foregroundStyle(Color.ink)
            .glassButton()
            .buttonBorderShape(.circle)
            .controlSize(.large)
            .tint(.ink)
            // Like the buttons of a system bar: it stays small and has the large content viewer.
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .accessibilityShowsLargeContentViewer { Label(title, systemImage: symbol) }
    }
}

extension View {
    /// Liquid Glass on iOS 26, the bordered system styles before.
    @ViewBuilder
    func glassButton(isProminent: Bool = false) -> some View {
        if #available(iOS 26, *) {
            if isProminent { buttonStyle(.glassProminent) } else { buttonStyle(.glass) }
        } else {
            if isProminent { buttonStyle(.borderedProminent) } else { buttonStyle(.bordered) }
        }
    }
    
    /// Buttons that stay at the bottom while the page scrolls under them.
    @ViewBuilder
    func bottomActions(@ViewBuilder _ actions: () -> some View) -> some View {
        let bar = actions()
            .readableColumn()
            .padding(.vertical, 10)
        if #available(iOS 26, *) {
            safeAreaBar(edge: .bottom) { bar }
                .scrollEdgeEffectStyle(.hard, for: .bottom)
        } else {
            safeAreaInset(edge: .bottom, spacing: 0) { bar.background(Color.paper) }
        }
    }
    
    /// A close button at the top left while the page scrolls under it.
    @ViewBuilder
    func closeBar(title: String = "Close", onClose: @escaping () -> Void) -> some View {
        let bar = SymbolButton(title: title, symbol: "xmark", action: onClose)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.top, 8)
        if #available(iOS 26, *) {
            safeAreaBar(edge: .top) { bar }
                .scrollEdgeEffectStyle(.hard, for: .top)
        } else {
            safeAreaInset(edge: .top, spacing: 0) { bar.padding(.bottom, 8).background(Color.paper) }
        }
    }
}
