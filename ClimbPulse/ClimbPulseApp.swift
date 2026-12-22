//
//  ClimbPulseApp.swift
//  ClimbPulse
//
//  Heart rate monitoring app using camera-based PPG.
//

import SwiftUI

@main
struct ClimbPulseApp: App {
    @State private var store: MeasurementStore
    
    init() {
        let store = MeasurementStore()
        #if DEBUG
        UITestFixtures.addSampleHistory(to: store)
        #endif
        _store = State(initialValue: store)
        NavigationTitleStyle.apply()
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
<<<<<<< HEAD
                .environment(store)
=======
>>>>>>> origin/main
        }
    }
}
