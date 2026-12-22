//
//  MeasurementStore.swift
//  ClimbPulse
//
//  Local storage for measurements using JSON files in the app's documents directory.
//

import Foundation
import SwiftUI
import Combine

/// Manages local persistence of measurements.
@MainActor
class MeasurementStore: ObservableObject {
    
    @Published var measurements: [Measurement] = []
    
    private let fileName = "measurements.json"
    /// When set, measurements are read and written in this directory instead of the app documents directory.
    private let storageDirectory: URL?
    
    /// Creates a store. Pass `directory` from tests so they never touch the app's real measurement file.
    /// UI-test launch arguments also select a temporary directory. Normal launches keep using Documents.
    init(directory: URL? = nil) {
        #if DEBUG
        if let directory {
            storageDirectory = directory
        } else if let isolated = Self.launchIsolatedDirectory() {
            storageDirectory = isolated
        } else {
            storageDirectory = nil
        }
        #else
        storageDirectory = directory
        #endif
        loadMeasurements()
    }

    #if DEBUG
    /// Temporary directory used only when a UI test passes an isolation launch argument.
    /// It is emptied first, so every launch starts without measurements.
    static func launchIsolatedDirectory() -> URL? {
        let arguments = ProcessInfo.processInfo.arguments
        let wantsIsolation = arguments.contains("-ClimbPulseUITestIsolatedStorage")
            || arguments.contains("-ClimbPulseShowFixtureResults")
        guard wantsIsolation else { return nil }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("ClimbPulseUITests", isDirectory: true)
        try? FileManager.default.removeItem(at: url)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
    #endif

    // An isolated deinit calls swift_task_deinitOnExecutor. On the iOS 26.1 and 26.2
    // simulators that function aborts in TaskLocal::StopLookupScope while freeing a pointer.
    nonisolated deinit {}
    
    // MARK: - Public Methods
    
    /// Save a new measurement.
    func save(_ measurement: Measurement) {
        measurements.insert(measurement, at: 0)  // Most recent first
        persistMeasurements()
    }
    
    /// Delete a measurement by ID.
    func delete(_ measurement: Measurement) {
        measurements.removeAll { $0.id == measurement.id }
        persistMeasurements()
    }
    
    /// Delete measurement at index.
    func delete(at offsets: IndexSet) {
        measurements.remove(atOffsets: offsets)
        persistMeasurements()
    }
    
    /// Clear all measurements.
    func clearAll() {
        measurements = []
        persistMeasurements()
    }
    
    // MARK: - Private Methods
    
    /// Get URL for storage file.
    private func fileURL() -> URL {
        let base = storageDirectory
            ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return base.appendingPathComponent(fileName)
    }
    
    /// Load measurements from disk.
    private func loadMeasurements() {
        let url = fileURL()
        
        guard FileManager.default.fileExists(atPath: url.path) else {
            measurements = []
            return
        }
        
        do {
            let data = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            measurements = try decoder.decode([Measurement].self, from: data)
        } catch {
            print("Failed to load measurements: \(error)")
            measurements = []
        }
    }
    
    /// Save measurements to disk.
    private func persistMeasurements() {
        let url = fileURL()
        
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = .prettyPrinted
            let data = try encoder.encode(measurements)
            try data.write(to: url, options: .atomic)
        } catch {
            print("Failed to save measurements: \(error)")
        }
    }
}
