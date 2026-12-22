//
//  PPGSample.swift
//  ClimbPulse
//

import Foundation

/// The brightness of one camera frame.
nonisolated struct PPGSample: Equatable, Sendable {
    /// Seconds. The start is up to the camera, so only differences mean something.
    let timestamp: TimeInterval
    let value: Double
}
