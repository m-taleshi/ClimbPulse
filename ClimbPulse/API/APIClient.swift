//
//  APIClient.swift
//  ClimbPulse
//
//  Stub API client for future backend integration (FastAPI POST /v1/measurements).
//

import Foundation

/// API client for uploading measurements to the backend.
/// Currently a stub - implement actual network calls when backend is ready.
class APIClient {
    
    static let shared = APIClient()
    
    // TODO: Configure with actual backend URL
    private let baseURL = "https://api.climbpulse.example.com"
    
    private init() {}
    
    /// Upload a measurement to the backend.
    /// - Parameter measurement: The measurement to upload
    /// - Returns: True if upload successful, false otherwise
    /// Builds the upload request. This does not send it.
    /// The host is a placeholder and is not an operational backend.
    func makeUploadRequest(for measurement: Measurement) throws -> URLRequest {
        guard let url = URL(string: "\(baseURL)/v1/measurements") else {
            throw APIError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        guard let jsonData = measurement.toJSON() else {
            throw APIError.encodingFailed
        }
        request.httpBody = jsonData
        return request
    }
    
    func uploadMeasurement(_ measurement: Measurement) async throws -> Bool {
        let request = try makeUploadRequest(for: measurement)
        let jsonSize = request.httpBody?.count ?? 0
        
        // The URLSession call stays disabled until a real backend exists.
        // Returning true here is a stub result, not evidence that a server accepted the measurement.
        print("[API Stub] Would upload measurement: \(measurement.id)")
        print("   BPM: \(measurement.bpm), Quality: \(measurement.quality.rawValue)")
        print("   JSON size: \(jsonSize) bytes")
        
        try await Task.sleep(nanoseconds: 500_000_000)  // 0.5s simulated delay
        return true
    }
    
    /// Batch upload multiple measurements.
    func uploadMeasurements(_ measurements: [Measurement]) async throws -> Int {
        var successCount = 0
        
        for measurement in measurements {
            if try await uploadMeasurement(measurement) {
                successCount += 1
            }
        }
        
        return successCount
    }

    // See MeasurementStore. An isolated deinit aborts on the iOS 26.1 and 26.2 simulators.
    nonisolated deinit {}
}

// MARK: - API Errors

enum APIError: LocalizedError {
    case invalidURL
    case encodingFailed
    case invalidResponse
    case serverError(statusCode: Int)
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid API URL"
        case .encodingFailed:
            return "Failed to encode measurement data"
        case .invalidResponse:
            return "Invalid server response"
        case .serverError(let code):
            return "Server error (status: \(code))"
        }
    }
}


