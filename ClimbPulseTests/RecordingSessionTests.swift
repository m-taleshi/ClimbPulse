//
//  RecordingSessionTests.swift
//  ClimbPulseTests
//

#if os(iOS)
import XCTest
@testable import ClimbPulse

@MainActor
final class RecordingSessionTests: XCTestCase {
    func testReleasingTheRecordingSession() {
        // On the iOS 26.1 simulator an isolated deinit aborts the process. See docs/TESTING.md.
        weak var released: RecordingSession?
        do {
            let session = RecordingSession()
            released = session
        }
        XCTAssertNil(released)
    }
}
#endif
