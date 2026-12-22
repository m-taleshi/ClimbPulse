//
//  MeasurementStore.swift
//  ClimbPulse
//
//  Local storage for measurements using JSON files in the app's documents directory.
//

import Foundation
import Observation

/// Manages local persistence of measurements.
@MainActor
@Observable
final class MeasurementStore {
    
    /// Newest first. Changes only after the file has been written.
<<<<<<< HEAD
    private(set) var measurements: [Measurement] = []
    /// Set when the saved file, or a part of it, could not be read at launch.
    private(set) var loadProblem: String?
    
    @ObservationIgnored private let fileName = "measurements.json"
=======
    @Published private(set) var measurements: [Measurement] = []
    /// Set when the saved file, or a part of it, could not be read at launch.
    @Published private(set) var loadProblem: String?
    
    private let fileName = "measurements.json"
>>>>>>> origin/main
    private let unreadableCopyPrefix = "measurements-unreadable-"
    /// The file on disk holds entries that are missing from `measurements`.
    private var fileHasUnreadableEntries = false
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
<<<<<<< HEAD
    /// Temporary directory used only when a UI test passes one of these launch arguments.
    /// It is emptied first, so every launch starts without measurements, and synthetic ones
    /// never end up between real ones.
=======
    /// Temporary directory used only when a UI test passes an isolation launch argument.
    /// It is emptied first, so every launch starts without measurements.
>>>>>>> origin/main
    static func launchIsolatedDirectory() -> URL? {
        let arguments = ProcessInfo.processInfo.arguments
        let wantsIsolation = [
            "-ClimbPulseUITestIsolatedStorage",
            "-ClimbPulseShowFixtureResults",
            "-ClimbPulseSyntheticPulse",
            "-ClimbPulseSampleHistory"
        ].contains(where: arguments.contains)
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
    func save(_ measurement: Measurement) throws {
        try write([measurement] + measurements)
    }
    
<<<<<<< HEAD
    /// Save several measurements in one step. Those that are already stored are updated.
    /// - Parameter replaced: Measurements to delete in the same step.
    func save(_ list: [Measurement], replacing replaced: [UUID] = []) throws {
        let stored = Set(measurements.map(\.id))
        let kept = measurements
            .filter { !replaced.contains($0.id) }
            .map { old in list.first { $0.id == old.id } ?? old }
        let updated = list.filter { !stored.contains($0.id) }.sorted { $0.timestamp > $1.timestamp } + kept
        if updated != measurements { try write(updated) }
    }
    
    /// Save changes to a stored measurement, such as another label.
    func update(_ measurement: Measurement) throws {
        try write(measurements.map { $0.id == measurement.id ? measurement : $0 })
    }
    
    /// Delete one or more measurements.
    func delete(_ removed: Measurement...) throws {
        let ids = Set(removed.map(\.id))
        try write(measurements.filter { !ids.contains($0.id) })
    }
    
=======
    /// Delete a measurement by ID.
    func delete(_ measurement: Measurement) throws {
        try write(measurements.filter { $0.id != measurement.id })
    }
    
>>>>>>> origin/main
    /// Delete all measurements, and the copies of files that could not be read.
    func clearAll() throws {
        try write([], keepingUnreadableEntries: false)
        let folder = fileURL().deletingLastPathComponent()
        for file in try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
        where file.lastPathComponent.hasPrefix(unreadableCopyPrefix) {
            try FileManager.default.removeItem(at: file)
        }
        loadProblem = nil
    }
    
    // MARK: - Private Methods
    
    /// Get URL for storage file.
    private func fileURL() -> URL {
        let base = storageDirectory
            ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return base.appendingPathComponent(fileName)
    }
    
    /// Load measurements from disk. A damaged entry is skipped, the others still load.
    private func loadMeasurements() {
        let url = fileURL()
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        do {
            let entries = try decoder.decode([Entry].self, from: Data(contentsOf: url))
            measurements = entries.compactMap(\.measurement)
            let unreadable = entries.count - measurements.count
            if unreadable > 0 {
                fileHasUnreadableEntries = true
                loadProblem = "\(unreadable) of \(entries.count) saved measurements could not be read. The original file is kept on this device."
            }
        } catch {
            fileHasUnreadableEntries = true
            loadProblem = "Your saved measurements could not be read. The original file is kept on this device."
        }
    }
    
    /// Write the list to disk first, then publish it. If writing fails, nothing changes.
    private func write(_ updated: [Measurement], keepingUnreadableEntries: Bool = true) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = .prettyPrinted
        let data = try encoder.encode(updated)
        
        let url = fileURL()
        if fileHasUnreadableEntries && keepingUnreadableEntries {
            let copy = url.deletingLastPathComponent()
                .appendingPathComponent("\(unreadableCopyPrefix)\(UUID().uuidString).json")
            try FileManager.default.copyItem(at: url, to: copy)
        }
        try data.write(to: url, options: .atomic)
        fileHasUnreadableEntries = false
        measurements = updated
    }
}

/// One entry of the saved file. Empty when the entry is damaged, so the rest can still load.
private struct Entry: Decodable {
    let measurement: Measurement?
    
    init(from decoder: Decoder) throws {
        measurement = try? Measurement(from: decoder)
    }
}
