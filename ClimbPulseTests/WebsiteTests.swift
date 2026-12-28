//
//  WebsiteTests.swift
//  ClimbPulseTests
//
//  The website shows the method at work, with a copy of it in JavaScript. It has to give the same
//  results as the app. All signals are computed.
//

#if os(macOS)
import JavaScriptCore
import XCTest
@testable import ClimbPulse

/// Only on a Mac: a simulator cannot always read the files next to the code.
@MainActor
final class WebsiteTests: XCTestCase {
    private var page: JSValue!

    override func setUpWithError() throws {
        let repository = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let code = try String(contentsOf: repository.appending(path: "docs/site/method.js"), encoding: .utf8)
        let website = try XCTUnwrap(JSContext())
        website.exceptionHandler = { _, error in XCTFail("JavaScript: \(error?.toString() ?? "unknown error")") }
        website.evaluateScript(code)
        page = website.evaluateScript("ClimbPulse")
    }

    func testTheSameHeartRates() throws {
        var qualities: Set<SignalQuality?> = []
        for bpm in [48.0, 72, 104, 128, 156, 184] {
            for (wander, seed) in [(0.0, 1), (0.8, 3), (1.6, 5)] as [(Double, UInt64)] {
                let pulse = SyntheticPPG.noisyPulse(bpm: bpm, wander: wander, noise: 0.5, seed: seed).samples
                let isBefore = bpm < 110, name = "\(bpm) BPM, wandering \(wander)"
                let frames = pulse.map { PulseRecorder.Frame(timestamp: $0.timestamp, red: $0.value, green: 0) }
                let app = PulseReader().reading(of: frames, trying: isBefore ? [.before, .after] : [.after, .before])
                let copy = call("read", [
                    pulse.map { ["time": $0.timestamp, "value": $0.value] }, isBefore ? ["before", "after"] : ["after", "before"]
                ]).toDictionary()
                XCTAssertEqual(copy?["bpm"] as? Double ?? 0, app?.bpm ?? 0, accuracy: 0.0001, name)
                XCTAssertEqual(copy?["quality"] as? String, app?.quality.rawValue, name)
                qualities.insert(app?.quality)
            }
        }
        // Otherwise the test would not have seen both methods, and a signal without a result.
        XCTAssertEqual(qualities, [.good, .noisy, nil])
    }

    func testTheSameBeats() throws {
        for (bpm, noise) in [(58.0, 0.0), (92, 0.3), (165, 0.6)] {
            let values = SyntheticPPG.noisyPulse(bpm: bpm, wander: 0, noise: noise, seed: 7).samples.map { -$0.value }
            let duration = Double(values.count - 1) / 30
            let app = BeatRates(values: values, duration: duration, bpm: Int(bpm)).rates
            let copy = try XCTUnwrap(call("beatRates", [values, duration, bpm]).toArray() as? [Double])
            XCTAssertGreaterThan(app.count, 8)
            XCTAssertEqual(copy.count, app.count, "\(bpm) BPM")
            for (one, other) in zip(copy, app) { XCTAssertEqual(one, other, accuracy: 0.0001, "\(bpm) BPM") }
        }
    }

    func testTheSameLevels() throws {
        let names: [Intensity.Level: String] = [
            .veryLight: "very light", .light: "light", .moderate: "moderate", .vigorous: "vigorous", .nearMaximal: "near maximal"
        ]
        var found = 0
        for before in stride(from: 48, through: 104, by: 7) {
            for after in stride(from: 46, through: 200, by: 7) {
                for (age, delay) in [(17, 5.0), (18, 5), (40, 5), (40, 30), (40, 31), (85, 12)] {
                    let app = try? Intensity(before: before, after: after, age: age, delay: delay)
                    let copy = call("intensity", [before, after, age, delay]).toDictionary()
                    let name = "from \(before) to \(after) at the age of \(age), \(delay) seconds later"
                    XCTAssertEqual(copy?["easiest"] as? String, app.flatMap { names[$0.levels.lowerBound] }, name)
                    XCTAssertEqual(copy?["hardest"] as? String, app.flatMap { names[$0.levels.upperBound] }, name)
                    XCTAssertEqual(copy?["highest"] as? Double, app?.highest, name)
                    XCTAssertEqual(copy?["isAtLeast"] as? Bool, app?.isAtLeast, name)
                    found += app == nil ? 0 : 1
                }
            }
        }
        XCTAssertGreaterThan(found, 300)

        let app = try Intensity(before: 61, after: 128, age: 40, delay: 5)
        let limits = try XCTUnwrap(call("limits", [61, 40]).toArray() as? [[String: Any]])
        XCTAssertEqual(limits.map { $0["name"] as? String }, Intensity.Level.allCases.dropFirst().map { names[$0] })
        XCTAssertEqual(limits.map { $0["bpm"] as? Double }, Intensity.Level.allCases.dropFirst().map { app.heartRate(at: $0) })
    }

    private func call(_ function: String, _ arguments: [Any]) -> JSValue {
        page.invokeMethod(function, withArguments: arguments)
    }
}
#endif
