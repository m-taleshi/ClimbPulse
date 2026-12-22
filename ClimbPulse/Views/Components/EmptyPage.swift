//
//  EmptyPage.swift
//  ClimbPulse
//

import SwiftUI

/// Says what will be on a page that has nothing to show yet.
struct EmptyPage<Actions: View>: View {
    let title: String
    let symbol: String
    let text: String
    @ViewBuilder var actions: Actions
    
    var body: some View {
        ContentUnavailableView {
            Label {
                Text(title).font(.display(.title2))
            } icon: {
                Image(systemName: symbol)
            }
            .foregroundStyle(Color.ink)
        } description: {
            Text(text).foregroundStyle(Color.inkSoft)
        } actions: {
            actions
        }
    }
}

extension EmptyPage where Actions == EmptyView {
    init(title: String, symbol: String, text: String) {
        self.init(title: title, symbol: symbol, text: text) {}
    }
}
