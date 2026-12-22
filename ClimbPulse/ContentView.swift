//
//  ContentView.swift
//  ClimbPulse
//
//  The four tabs.
//

import SwiftUI

struct ContentView: View {
    private enum Page {
        case measure, compare, history, profile
    }
    
    @State private var page = Page.measure
    
    var body: some View {
        TabView(selection: $page) {
            Tab("Measure", systemImage: "heart.fill", value: .measure) { MeasureView() }
            Tab("Compare", systemImage: "stairs", value: .compare) { CompareView() }
            Tab("History", systemImage: "calendar", value: .history) { HistoryView() }
            Tab("Profile", systemImage: "person.crop.circle", value: .profile) { ProfileView() }
        }
        .tint(.ink)
    }
}

#Preview {
    ContentView()
        .environment(MeasurementStore())
}
