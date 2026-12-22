//
//  BeatTracker.swift
//  ClimbPulse
//
//  Notices each heartbeat in the live pulse line, so that the heart on the screen beats along.
//  Only for the animation. The heart rate comes from PPGProcessor.
//

import Foundation

nonisolated struct BeatTracker: Sendable {
    private var lastBeat = -Double.infinity
    
    /// True once for every beat, about a tenth of a second after it.
    mutating func hasNewBeat(in waveform: [PPGSample], bpm: Double) -> Bool {
        guard let end = waveform.last?.timestamp, waveform.count > 4, bpm > 0 else { return false }
        let level = waveform.reduce(0) { $0 + $1.value } / Double(waveform.count)
        // After this time a peak is a new beat, not the second wave of the last one.
        let earliest = max(lastBeat + 0.6 * 60 / bpm, end - 1)
        
        // The newest points can still move, because the filters see no later ones yet.
        let newPeaks = (1..<waveform.count - 3).filter {
            waveform[$0].timestamp >= earliest
                && waveform[$0].value > level
                && waveform[$0].value >= waveform[$0 - 1].value
                && waveform[$0].value > waveform[$0 + 1].value
        }
        guard let beat = newPeaks.max(by: { waveform[$0].value < waveform[$1].value }) else { return false }
        lastBeat = waveform[beat].timestamp
        return true
    }
}
