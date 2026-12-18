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
        first.save(measurement)

        XCTAssertEqual(first.measurements.map(\.id), [measurement.id])

        let second = ClimbPulse.MeasurementStore(directory: directory)
        XCTAssertEqual(second.measurements.map(\.id), [measurement.id])
        XCTAssertEqual(second.measurements.first?.bpm, 68)
    }

    func testNewestMeasurementIsFirst() {
        let store = ClimbPulse.MeasurementStore(directory: directory)
        let older = sample(bpm: 60)
        let newer = sample(bpm: 80)
        store.save(older)
        store.save(newer)
        XCTAssertEqual(store.measurements.map(\.bpm), [80, 60])
    }

    func testDeleteByIdentityAndIndex() {
        let store = ClimbPulse.MeasurementStore(directory: directory)
        let first = sample(bpm: 60)
        let second = sample(bpm: 70)
        store.save(first)
        store.save(second)

        store.delete(second)
        XCTAssertEqual(store.measurements.map(\.id), [first.id])

        store.delete(at: IndexSet(integer: 0))
        XCTAssertTrue(store.measurements.isEmpty)

        let reloaded = ClimbPulse.MeasurementStore(directory: directory)
        XCTAssertTrue(reloaded.measurements.isEmpty)
    }

    func testClearAllRemovesPersistedFileContents() {
        let store = ClimbPulse.MeasurementStore(directory: directory)
        store.save(sample(bpm: 66))
        store.clearAll()
        XCTAssertTrue(ClimbPulse.MeasurementStore(directory: directory).measurements.isEmpty)
    }

    func testCorruptFileLoadsAsEmpty() throws {
        let url = directory.appendingPathComponent("measurements.json")
        try Data("not json".utf8).write(to: url)
        let store = ClimbPulse.MeasurementStore(directory: directory)
        XCTAssertTrue(store.measurements.isEmpty)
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
