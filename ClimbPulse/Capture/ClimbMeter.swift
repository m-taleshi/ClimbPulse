//
//  ClimbMeter.swift
//  ClimbPulse
//
//  Measures how high someone climbs, with the barometer of the phone.
//

import CoreMotion
import Observation

@Observable
final class ClimbMeter {
    /// Meters above the place where the activity began. Nil while there is no measurement.
    private(set) var height: Double?
    
    @ObservationIgnored private let altimeter = CMAltimeter()
    @ObservationIgnored private var altitude: Double?
    @ObservationIgnored private var startAltitude: Double?
    @ObservationIgnored private var isMeasuring = false
    
    /// Starts the barometer. The first time, iOS asks for permission, so call it before the activity.
    func prepare() {
        guard CMAltimeter.isRelativeAltitudeAvailable(), altitude == nil else { return }
        altimeter.startRelativeAltitudeUpdates(to: .main) { [weak self] data, _ in
            guard let meters = data?.relativeAltitude.doubleValue else { return }
            MainActor.assumeIsolated { self?.update(meters) }
        }
    }
    
    /// Measures from here. Without a value yet, it begins at the next one.
    func startFromHere() {
        isMeasuring = true
        startAltitude = altitude
        height = altitude == nil ? nil : 0
    }
    
    /// Keeps the last height.
    func stop() {
        altimeter.stopRelativeAltitudeUpdates()
    }
    
    private func update(_ meters: Double) {
        altitude = meters
        guard isMeasuring else { return }
        let start = startAltitude ?? meters
        startAltitude = start
        height = meters - start
    }
    
    // See MeasurementStore. An isolated deinit aborts on the iOS 26.1 and 26.2 simulators.
    nonisolated deinit {}
}
