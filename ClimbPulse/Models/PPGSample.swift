//
//  PPGSample.swift
//  ClimbPulse
//

import Foundation

/// The brightness of one camera frame.
nonisolated struct PPGSample: Equatable, Sendable {
    /// Seconds since the recording started.
    let timestamp: TimeInterval
    let value: Double
}
