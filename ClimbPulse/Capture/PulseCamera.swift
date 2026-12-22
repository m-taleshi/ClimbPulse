//
//  PulseCamera.swift
//  ClimbPulse
//
//  Runs the rear camera with the flash on and reports the mean color of every frame.
//

import AVFoundation

/// The camera for one recording. Create a new one for the next.
///
/// The session and the device are only used on `sessionQueue`. A `stop()` during a slow start
/// therefore runs after it, and always leaves the camera and the flash off.
<<<<<<< HEAD
nonisolated final class PulseCamera: NSObject, FrameSource, @unchecked Sendable {
    
    let events: AsyncStream<FrameEvent>
    var preview: AVCaptureSession? { session }
    
    private let session = AVCaptureSession()
    private let eventSource: AsyncStream<FrameEvent>.Continuation
=======
nonisolated final class PulseCamera: NSObject, @unchecked Sendable {
    
    enum Event: Sendable {
        case frame(PulseRecorder.Frame)
        case failed(RecordingProblem)
    }
    
    /// For the live preview.
    let session = AVCaptureSession()
    /// Frames and problems, until `stop()`.
    let events: AsyncStream<Event>
    
    private let eventSource: AsyncStream<Event>.Continuation
>>>>>>> origin/main
    private let sessionQueue = DispatchQueue(label: "jyu.ClimbPulse.camera.session")
    private let frameQueue = DispatchQueue(label: "jyu.ClimbPulse.camera.frames")
    private let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)
    /// Used on `sessionQueue`.
    private var torchObservation: NSKeyValueObservation?
    /// Used on `frameQueue`.
    private var hasNewFrame = false
    
    override init() {
        (events, eventSource) = AsyncStream.makeStream()
        super.init()
    }
    
    func start() {
        sessionQueue.async { [self] in
            guard let device else { return report(.noCamera) }
            do {
                try connect(device)
            } catch {
                return report(.cameraFailed)
            }
            NotificationCenter.default.addObserver(
                self, selector: #selector(sessionWasInterrupted),
                name: AVCaptureSession.wasInterruptedNotification, object: session
            )
            NotificationCenter.default.addObserver(
                self, selector: #selector(sessionFailed),
                name: AVCaptureSession.runtimeErrorNotification, object: session
            )
            session.startRunning()
            
            // Only now set the frame rate and the torch. Adding the input to the session
            // resets the frame durations, and starting it can switch the torch off.
            configure(device) {
                let supports30 = $0.activeFormat.videoSupportedFrameRateRanges.contains {
                    $0.minFrameRate <= 30 && $0.maxFrameRate >= 30
                }
                if supports30 {
                    $0.activeVideoMinFrameDuration = CMTime(value: 1, timescale: 30)
                    $0.activeVideoMaxFrameDuration = CMTime(value: 1, timescale: 30)
                }
            }
            setExposure(locked: false)
            // Attaching the preview to the running session switches the torch off as well.
            torchObservation = device.observe(\.isTorchActive, options: [.new]) { [weak self] _, change in
                guard change.newValue == false else { return }
                self?.sessionQueue.async { [weak self] in
                    guard let self, torchObservation != nil else { return }
                    setTorch(on: true)
                }
            }
            setTorch(on: true)
            frameQueue.async { [self] in checkForFrames() }
        }
    }
    
    func stop() {
        eventSource.finish()
        sessionQueue.async { [self] in
            NotificationCenter.default.removeObserver(self)
            torchObservation = nil
            setTorch(on: false)
            session.stopRunning()
        }
    }
    
    /// Lock exposure and white balance once a pulse is found: the fingertip is in place and lit
    /// by then, and a camera that adapts to every heartbeat would flatten the signal.
    func setExposure(locked: Bool) {
        sessionQueue.async { [self] in
            guard let device else { return }
            configure(device) {
                let exposure: AVCaptureDevice.ExposureMode = locked ? .locked : .continuousAutoExposure
                if $0.isExposureModeSupported(exposure) { $0.exposureMode = exposure }
                let whiteBalance: AVCaptureDevice.WhiteBalanceMode = locked ? .locked : .continuousAutoWhiteBalance
                if $0.isWhiteBalanceModeSupported(whiteBalance) { $0.whiteBalanceMode = whiteBalance }
            }
        }
    }
    
    // MARK: - Session
    
    private func connect(_ device: AVCaptureDevice) throws {
        let input = try AVCaptureDeviceInput(device: device)
        let output = AVCaptureVideoDataOutput()
        output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        output.alwaysDiscardsLateVideoFrames = false
        output.setSampleBufferDelegate(self, queue: frameQueue)
        
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.sessionPreset = .vga640x480
        guard session.canAddInput(input), session.canAddOutput(output) else {
            throw AVError(.sessionConfigurationChanged)
        }
        session.addInput(input)
        session.addOutput(output)
    }
    
    private func setTorch(on: Bool) {
        guard let device, device.hasTorch else { return }
        configure(device) {
            guard on else { return $0.torchMode = .off }
            do {
                // Slightly dimmed, so that the fingertip does not saturate the sensor.
                try $0.setTorchModeOn(level: 0.6)
            } catch {
                // A hot phone can refuse that level.
                try $0.setTorchModeOn(level: AVCaptureDevice.maxAvailableTorchLevel)
            }
        }
    }
    
    private func configure(_ device: AVCaptureDevice, _ change: (AVCaptureDevice) throws -> Void) {
        do {
            try device.lockForConfiguration()
            defer { device.unlockForConfiguration() }
            try change(device)
        } catch {
            print("Camera setting not applied: \(error)")
        }
    }
    
    // MARK: - Problems
    
    private func report(_ problem: RecordingProblem) {
        eventSource.yield(.failed(problem))
    }
    
    /// Another app took the camera, or ClimbPulse went to the background.
    @objc private func sessionWasInterrupted() { report(.interrupted) }
    @objc private func sessionFailed() { report(.cameraFailed) }
    
    /// Reports a problem when no frame arrives for five seconds.
    private func checkForFrames() {
        frameQueue.asyncAfter(deadline: .now() + 5) { [weak self] in
            guard let self else { return }
            guard hasNewFrame else { return report(.cameraFailed) }
            hasNewFrame = false
            checkForFrames()
        }
    }
}

// MARK: - Frames

nonisolated extension PulseCamera: AVCaptureVideoDataOutputSampleBufferDelegate {
    
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        hasNewFrame = true
        guard let pixels = sampleBuffer.imageBuffer, let color = Self.meanColor(of: pixels) else { return }
        eventSource.yield(.frame(PulseRecorder.Frame(
            timestamp: sampleBuffer.presentationTimeStamp.seconds,
            red: color.red,
            green: color.green
        )))
    }
    
    /// Every second pixel of every second row is enough for a stable mean.
    private static func meanColor(of pixels: CVPixelBuffer) -> (red: Double, green: Double)? {
        CVPixelBufferLockBaseAddress(pixels, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pixels, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(pixels) else { return nil }
        
        let bytes = base.assumingMemoryBound(to: UInt8.self)
        let bytesPerRow = CVPixelBufferGetBytesPerRow(pixels)
        var red = 0, green = 0, count = 0
        for y in stride(from: 0, to: CVPixelBufferGetHeight(pixels), by: 2) {
            for x in stride(from: 0, to: CVPixelBufferGetWidth(pixels), by: 2) {
                // Blue, green, red, alpha
                let pixel = y * bytesPerRow + x * 4
                green += Int(bytes[pixel + 1])
                red += Int(bytes[pixel + 2])
                count += 1
            }
        }
        guard count > 0 else { return nil }
        return (Double(red) / Double(count), Double(green) / Double(count))
    }
}
