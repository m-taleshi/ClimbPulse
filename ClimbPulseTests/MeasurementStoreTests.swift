//
//  MeasurementStoreTests.swift
//  ClimbPulseTests
//
//  Uses a temporary directory. These tests must not read or write the app's Documents file.
//

import XCTest
@testable import ClimbPulse

@MainActor
final class MeasurementStoreTests: XCTestCase {
    private var directory: URL!

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("ClimbPulseStoreTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: directory)
    }

    func testEmptyDirectoryLoadsNoMeasurements() {
        let store = ClimbPulse.MeasurementStore(directory: directory)
        XCTAssertTrue(store.measurements.isEmpty)
    }

    func testSaveLoadAndRelaunch() throws {
        let first = ClimbPulse.MeasurementStore(directory: directory)
        let measurement = sample(bpm: 68)
        try first.save(measurement)

        XCTAssertEqual(first.measurements.map(\.id), [measurement.id])

        let second = ClimbPulse.MeasurementStore(directory: directory)
        XCTAssertEqual(second.measurements.map(\.id), [measurement.id])
        XCTAssertEqual(second.measurements.first?.bpm, 68)
    }

    func testNewestMeasurementIsFirst() throws {
        let store = ClimbPulse.MeasurementStore(directory: directory)
        let older = sample(bpm: 60)
        let newer = sample(bpm: 80)
        try store.save(older)
        try store.save(newer)
        XCTAssertEqual(store.measurements.map(\.bpm), [80, 60])
    }

    func testDeleteRemovesOnlyThatMeasurement() throws {
        let store = ClimbPulse.MeasurementStore(directory: directory)
        let first = sample(bpm: 60)
        let second = sample(bpm: 70)
        try store.save(first)
        try store.save(second)

        try store.delete(second)
        XCTAssertEqual(store.measurements.map(\.id), [first.id])

        let reloaded = ClimbPulse.MeasurementStore(directory: directory)
        XCTAssertEqual(reloaded.measurements.map(\.id), [first.id])
    }

<<<<<<< HEAD
    func testUpdateChangesOnlyThatMeasurementAndIsSaved() throws {
        let store = ClimbPulse.MeasurementStore(directory: directory)
        var first = sample(bpm: 60)
        try store.save(first)
        try store.save(sample(bpm: 70))

        first.label = .recovery
        first.note = "Third floor"
        try store.update(first)

        let reloaded = ClimbPulse.MeasurementStore(directory: directory).measurements
        XCTAssertEqual(reloaded.map(\.bpm), [70, 60])
        XCTAssertEqual(reloaded.map(\.label), [nil, .recovery])
        XCTAssertEqual(reloaded.last?.note, "Third floor")
    }

    /// A guided test saves everything it has each time, so that an earlier failure is made good.
    func testSaveSeveralAddsUpdatesAndReplaces() throws {
        let store = ClimbPulse.MeasurementStore(directory: directory)
        let old = sample(bpm: 75)
        try store.save(old)
        try store.save(sample(bpm: 58))

        var before = ClimbPulse.Measurement.sample(62, .before)
        let after = ClimbPulse.Measurement.sample(128, .after, minute: 3)
        try store.save([before], replacing: [old.id])
        XCTAssertEqual(store.measurements.map(\.bpm), [62, 58])

        before.note = "Changed"
        try store.save([before, after], replacing: [old.id])
        let reloaded = ClimbPulse.MeasurementStore(directory: directory).measurements
        XCTAssertEqual(reloaded.map(\.bpm), [128, 62, 58])
        XCTAssertEqual(reloaded[1].note, "Changed")
    }

    func testDeleteSeveralAtOnce() throws {
        let store = ClimbPulse.MeasurementStore(directory: directory)
        let all = [60, 70, 80].map(sample)
        for measurement in all { try store.save(measurement) }
        try store.delete(all[0], all[2])
        XCTAssertEqual(ClimbPulse.MeasurementStore(directory: directory).measurements.map(\.bpm), [70])
    }

    func testClearAllRemovesPersistedFileContents() throws {
        let store = ClimbPulse.MeasurementStore(directory: directory)
=======
    func testClearAllRemovesPersistedFileContents() throws {
        let store = ClimbPulse.MeasurementStore(directory: directory)
>>>>>>> origin/main
        try store.save(sample(bpm: 66))
        try store.clearAll()
        XCTAssertTrue(ClimbPulse.MeasurementStore(directory: directory).measurements.isEmpty)
    }

    func testUnreadableFileIsKeptWhenTheNextMeasurementIsSaved() throws {
        try Data("not json".utf8).write(to: fileURL)
        let store = ClimbPulse.MeasurementStore(directory: directory)
        XCTAssertTrue(store.measurements.isEmpty)
        XCTAssertNotNil(store.loadProblem)

        try store.save(sample(bpm: 61))

        XCTAssertEqual(ClimbPulse.MeasurementStore(directory: directory).measurements.map(\.bpm), [61])
        XCTAssertEqual(try keptCopies(), ["not json"])
    }

    func testOneDamagedEntryDoesNotHideTheOthers() throws {
        let first = ClimbPulse.MeasurementStore(directory: directory)
        for bpm in [60, 70, 80] { try first.save(sample(bpm: bpm)) }
        let damaged = try String(contentsOf: fileURL, encoding: .utf8)
            .replacingOccurrences(of: "\"bpm\" : 70", with: "\"bpm\" : \"seventy\"")
        try Data(damaged.utf8).write(to: fileURL)

        let store = ClimbPulse.MeasurementStore(directory: directory)
        XCTAssertEqual(store.measurements.map(\.bpm), [80, 60])
        XCTAssertNotNil(store.loadProblem)

        try store.save(sample(bpm: 90))
        try store.save(sample(bpm: 95))

        let reloaded = ClimbPulse.MeasurementStore(directory: directory)
        XCTAssertEqual(reloaded.measurements.map(\.bpm), [95, 90, 80, 60])
        XCTAssertNil(reloaded.loadProblem)
        XCTAssertEqual(try keptCopies(), [damaged], "The original file is kept once")
    }

    func testClearAllAlsoRemovesTheKeptCopy() throws {
        try Data("not json".utf8).write(to: fileURL)
        let store = ClimbPulse.MeasurementStore(directory: directory)
        try store.save(sample(bpm: 61))
        XCTAssertEqual(try keptCopies().count, 1)

        try store.clearAll()

        XCTAssertEqual(try keptCopies(), [])
        XCTAssertNil(store.loadProblem)
        XCTAssertTrue(ClimbPulse.MeasurementStore(directory: directory).measurements.isEmpty)
    }

    func testFailedSaveThrowsAndDoesNotListTheMeasurement() {
        let store = ClimbPulse.MeasurementStore(directory: directory.appendingPathComponent("missing"))
        XCTAssertThrowsError(try store.save(sample(bpm: 72)))
        XCTAssertTrue(store.measurements.isEmpty)
    }

    private var fileURL: URL { directory.appendingPathComponent("measurements.json") }

    private func keptCopies() throws -> [String] {
        try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            .filter { $0.lastPathComponent.hasPrefix("measurements-unreadable-") }
            .map { try String(contentsOf: $0, encoding: .utf8) }
    }

    private func sample(bpm: Int) -> ClimbPulse.Measurement {
        ClimbPulse.Measurement(
            userId: "store-test",
            timestamp: Date(timeIntervalSince1970: TimeInterval(1_735_000_000 + bpm)),
            duration: 30,
            sampleRate: 30,
            bpm: bpm,
            quality: .noisy,
            ppgData: [0.1, 0.2, 0.3]
        )
    }
}
