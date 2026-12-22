# Architecture

ClimbPulse is one iOS app target with no package dependencies. `Package.swift` is there only so that `swift test` can run the unit tests on a Mac without a simulator.

```text
ClimbPulse/
├── API/APIClient.swift          Placeholder upload client
├── Capture/CameraManager.swift  Rear camera, torch, frame samples
├── Capture/PPGProcessor.swift   Filter, peaks, BPM, quality
├── Models/                      Measurement and PPGSample
├── Storage/MeasurementStore.swift
├── Views/                       SwiftUI screens
├── Testing/UITestFixtures.swift Launch-argument fixture only
└── ClimbPulseApp.swift
```

`ContentView` is a three-tab `TabView`: History, Record, and Profile. Record starts on `HomeView`. Start Measurement opens `MeasurementFlowView` full screen: `RecordingView` for the 30-second recording, then `ResultsView`. Saving or discarding the result closes it.

## Capture

`CameraManager` opens the rear wide camera with the 640x480 session preset and 32-bit BGRA frames. Once the session runs, it fixes the frame duration at 1/30 second and switches the torch on. Both must wait until then: adding the camera input resets the frame durations, and attaching the live preview to a running session switches the torch off, so a key-value observer switches it back on while recording. Exposure and white balance adapt until the first BPM is detected, then lock for the measured window.

Each frame is subsampled with a stride of 2. The code sums the green and red channels and returns the average green value. The red average is calculated and discarded. A comment mentions a centered region of interest; the loop walks the full frame.

The torch is set to `min(0.6, maxAvailableTorchLevel)` while recording and turned off afterwards.

Samples are smoothed with an exponential blend. The blend weight is 0.18 when the new value jumps by more than 60, otherwise 0.32. Consecutive stored samples are then limited to a change of 18. Timestamps come from the frame presentation time, relative to the first frame.

Until two samples exist, the estimated sample rate is 30 Hz. After that it is `sampleCount / (lastTimestamp - firstTimestamp)`.

## Processing

`PPGProcessor` is described with its current constants in [PPG_VALIDATION.md](PPG_VALIDATION.md). Live BPM uses the raw sample buffer. The saved measurement uses `cleanedSignal` before the final BPM and quality call.

## Storage

`MeasurementStore` writes `measurements.json` in the app documents directory using ISO-8601 dates. The newest measurement comes first. The file is written before the list on screen changes, so a failed save is reported and nothing appears that is not on disk. An entry that cannot be decoded is skipped and the others still load. Before the next write, the original file is copied to `measurements-unreadable-<id>.json`, and History says so. Clear All deletes these copies too.

Tests and UI-test launch arguments can pass or select another directory. A normal launch does not.

## API

`APIClient.makeUploadRequest` builds `POST https://api.climbpulse.example.com/v1/measurements` with the measurement JSON. `uploadMeasurement` does not perform that request. It waits half a second and returns `true`. That return value is a stub, not a server response.

## Tests

`ClimbPulseTests` holds the unit tests. They run inside the app on a simulator, or directly on a Mac through `Package.swift`. `ClimbPulseUITests` launches the app. The shared scheme includes both.

`-ClimbPulseUITestIsolatedStorage` points the store at a temporary directory that is emptied at every launch. `-ClimbPulseShowFixtureResults` does the same and opens the app on the result of a synthetic 72 BPM measurement. Neither argument is set by a normal launch.
