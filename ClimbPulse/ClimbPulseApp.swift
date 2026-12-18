//
//  ClimbPulseApp.swift
//  ClimbPulse
//
//  Heart rate monitoring app using camera-based PPG.
//

import SwiftUI

@main
struct ClimbPulseApp: App {
    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-ClimbPulseShowFixtureResults") {
                // UI tests only. Normal launches never pass this argument.
                ResultsView(measurement: UITestFixtures.sampleMeasurement, onDismiss: {})
                    .environmentObject(MeasurementStore())
            } else {
                ContentView()
            }
            #else
            ContentView()
            #endif
        }
    }
}
