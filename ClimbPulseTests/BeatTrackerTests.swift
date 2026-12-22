//
//  BeatTrackerTests.swift
//  ClimbPulseTests
//

import XCTest
@testable import ClimbPulse

final class BeatTrackerTests: XCTestCase {
    /// Runs like the app: every frame filters the last six seconds and asks for a new beat.
    func testTheHeartBeatsOncePerPulseWave() {
        for bpm in [48.0, 72, 110, 150, 185] {
            let (samples, trueBPM) = SyntheticPPG.pulse(bpm: bpm, duration: 26)
            let processor = PPGProcessor()
            var tracker = BeatTracker()
            var beats = 0
            for end in samples.indices where samples[end].timestamp >= 6 {
                let waveform = processor.waveform(of: Array(samples[...end]), lastSeconds: 6)
                if tracker.hasNewBeat(in: waveform, bpm: bpm) { beats += 1 }
            }
            // It looks one second back at the start, so it sees 21 seconds.
            XCTAssertEqual(Double(beats), trueBPM * 21 / 60, accuracy: 1.5, "\(bpm) BPM")
        }
    }

    func testNothingBeatsWithoutASignal() {
        var tracker = BeatTracker()
        XCTAssertFalse(tracker.hasNewBeat(in: [], bpm: 70))
        XCTAssertFalse(tracker.hasNewBeat(in: (0..<180).map { PPGSample(timestamp: Double($0) / 30, value: 0) }, bpm: 70))
    }
}
