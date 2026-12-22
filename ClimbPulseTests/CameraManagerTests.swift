//
//  CameraManagerTests.swift
//  ClimbPulseTests
//

#if os(iOS)
import XCTest
@testable import ClimbPulse

@MainActor
final class CameraManagerTests: XCTestCase {
    func testReleasingTheCameraManager() {
        // On the iOS 26.1 simulator an isolated deinit aborts the process. See docs/TESTING.md.
        weak var released: CameraManager?
        do {
            let manager = CameraManager()
            released = manager
        }
        XCTAssertNil(released)
    }
}
#endif
