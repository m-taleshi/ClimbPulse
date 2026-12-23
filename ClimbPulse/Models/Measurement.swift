//
//  Measurement.swift
//  ClimbPulse
//
//  Data model for a complete heart rate measurement session.
//

import Foundation

/// Quality assessment of the PPG signal
nonisolated enum SignalQuality: String, Codable, Sendable {
    case good = "Good"
    case noisy = "Noisy"
}

/// A complete measurement record ready for local storage and future API upload.
struct Measurement: Codable, Equatable, Identifiable {
    let id: UUID
    let userId: String           // Anonymous user ID (persisted per device)
    let deviceModel: String      // e.g., "iPhone 14 Pro"
    let timestamp: Date          // When measurement was taken
    let duration: TimeInterval   // Recording duration in seconds
    let sampleRate: Double       // Approximate samples per second
    let bpm: Int                 // Final estimated heart rate
    let quality: SignalQuality   // Signal quality assessment
    let ppgData: [Double]        // Downsampled PPG values for storage
    
    // Added later. Missing in older files, so all of them are optional.
    
    /// The heart rate over the last 10 seconds, for every second of the recording.
    let heartRates: [Double?]?
    /// The heart rate of the first stretch of about 30 seconds. Nil when that had no clear pulse.
    let startBPM: Int?
    /// What the measurement was taken for.
    var label: RecordingLabel?
    var note: String?
    /// The activity right before this measurement. Only on the After of a guided test.
    var activity: Activity?
    
    /// When the recording began. `timestamp` is its end.
    var start: Date { timestamp.addingTimeInterval(-duration) }
    
    /// Whether it took longer than the usual 30 seconds.
    var isLong: Bool { duration > RecordingLength.usual.seconds + 1 }
    
    /// The heart rate of the first 30 seconds, for comparisons. After an activity the heart slows
    /// down, so the mean of a longer recording is lower than that of a usual one.
    var bpmAtStart: Int { isLong ? knownStart ?? bpm : bpm }
    
    /// False when `bpmAtStart` is that of the whole recording, because the start could not be read.
    var isStartKnown: Bool { !isLong || knownStart != nil }
    
    private var knownStart: Int? {
        // Each value stands for the 10 seconds before it.
        let start = heartRates?.prefix(Int(RecordingLength.usual.seconds) + 1).dropFirst(10) ?? []
        let known = start.compactMap { $0 }
        // A few values among many gaps are often wrong. All 30 seconds together say more then.
        guard !known.isEmpty, 2 * known.count >= start.count else { return startBPM }
        return Int((known.reduce(0, +) / Double(known.count)).rounded())
    }
    
    init(
        userId: String,
        timestamp: Date = Date(),
        duration: TimeInterval,
        sampleRate: Double,
        bpm: Int,
        quality: SignalQuality,
        ppgData: [Double],
        heartRates: [Double?]? = nil,
        startBPM: Int? = nil,
        label: RecordingLabel? = nil,
        note: String? = nil,
        activity: Activity? = nil
    ) {
        self.id = UUID()
        self.userId = userId
        self.deviceModel = Measurement.getDeviceModel()
        self.timestamp = timestamp
        self.duration = duration
        self.sampleRate = sampleRate
        self.bpm = bpm
        self.quality = quality
        self.ppgData = ppgData
        self.heartRates = heartRates
        self.startBPM = startBPM
        self.label = label
        self.note = note
        self.activity = activity
    }
    
    /// Get device model name
    private static func getDeviceModel() -> String {
        var systemInfo = utsname()
        uname(&systemInfo)
        let machineMirror = Mirror(reflecting: systemInfo.machine)
        let identifier = machineMirror.children.reduce("") { identifier, element in
            guard let value = element.value as? Int8, value != 0 else { return identifier }
            return identifier + String(UnicodeScalar(UInt8(value)))
        }
        return marketingName(for: identifier)
    }
    
    /// The names of all iPhones that run iOS 18, as Xcode lists them. Other devices keep their identifier.
    private static func marketingName(for identifier: String) -> String {
        let map: [String: String] = [
            "iPhone11,2": "iPhone XS",
            "iPhone11,4": "iPhone XS Max",
            "iPhone11,6": "iPhone XS Max",
            "iPhone11,8": "iPhone XR",
            "iPhone12,1": "iPhone 11",
            "iPhone12,3": "iPhone 11 Pro",
            "iPhone12,5": "iPhone 11 Pro Max",
            "iPhone12,8": "iPhone SE (2nd generation)",
            "iPhone13,1": "iPhone 12 mini",
            "iPhone13,2": "iPhone 12",
            "iPhone13,3": "iPhone 12 Pro",
            "iPhone13,4": "iPhone 12 Pro Max",
            "iPhone14,2": "iPhone 13 Pro",
            "iPhone14,3": "iPhone 13 Pro Max",
            "iPhone14,4": "iPhone 13 mini",
            "iPhone14,5": "iPhone 13",
            "iPhone14,6": "iPhone SE (3rd generation)",
            "iPhone14,7": "iPhone 14",
            "iPhone14,8": "iPhone 14 Plus",
            "iPhone15,2": "iPhone 14 Pro",
            "iPhone15,3": "iPhone 14 Pro Max",
            "iPhone15,4": "iPhone 15",
            "iPhone15,5": "iPhone 15 Plus",
            "iPhone16,1": "iPhone 15 Pro",
            "iPhone16,2": "iPhone 15 Pro Max",
            "iPhone17,1": "iPhone 16 Pro",
            "iPhone17,2": "iPhone 16 Pro Max",
            "iPhone17,3": "iPhone 16",
            "iPhone17,4": "iPhone 16 Plus",
            "iPhone17,5": "iPhone 16e",
            "iPhone18,1": "iPhone 17 Pro",
            "iPhone18,2": "iPhone 17 Pro Max",
            "iPhone18,3": "iPhone 17",
            "iPhone18,4": "iPhone Air",
            "iPhone18,5": "iPhone 17e",
            "iPhone19,2": "iPhone 18 Pro",
            "iPhone19,3": "iPhone 18 Pro Max",
            "iPhone19,4": "iPhone Duo",
            "iPhone19,7": "iPhone 18 Pro Max"
        ]
        return map[identifier] ?? identifier
    }
    
    /// Formatted date string for display
    var formattedDate: String {
        timestamp.formatted(date: .abbreviated, time: .shortened)
    }
    
    /// Convert to JSON Data for API upload
    func toJSON() -> Data? {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return try? encoder.encode(self)
    }
}
