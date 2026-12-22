# Architecture

ClimbPulse is one iOS app target with no package dependencies. `Package.swift` is there only so that `swift test` can run the unit tests on a Mac without a simulator.

```text
ClimbPulse/
├── API/APIClient.swift          Placeholder upload client
├── Capture/
│   ├── PulseCamera.swift        Rear camera, torch, mean color of each frame
│   ├── PulseRecorder.swift      Rules of a recording: finger, pulse, countdown, end
│   ├── RecordingSession.swift   Connects the two for the screens
│   └── PPGProcessor.swift       Filter, period, beats, BPM, quality
├── Models/                      Measurement and PPGSample
├── Storage/MeasurementStore.swift
├── Views/                       SwiftUI screens
├── Testing/UITestFixtures.swift Launch-argument fixture only
└── ClimbPulseApp.swift
```

`ContentView` is a three-tab `TabView`: History, Record, and Profile. Record starts on `HomeView`. Start Measurement opens `MeasurementFlowView` full screen: `RecordingView` for the 30-second recording, then `ResultsView`. Saving or discarding the result closes it.

## Capture

A recording has three parts, so that its rules can be tested without a camera.

`PulseCamera` runs the hardware for one recording. It opens the rear wide camera with the 640x480 session preset and 32-bit BGRA frames. Once the session runs, it fixes the frame duration at 1/30 second and switches the torch on. Both must wait until then: adding the camera input resets the frame durations, and attaching the live preview to a running session switches the torch off, so a key-value observer switches it back on. Everything happens on one serial queue. A cancel during a slow start therefore runs after it, and the torch is always off at the end. An interruption, a camera error, or five seconds without a frame is reported.

Each frame is read across its whole area, every second pixel of every second row. The camera reports the mean red, the mean green, and the presentation time.

`PulseRecorder` decides what the frames mean. It is a plain value without a clock: time only passes with the timestamps of the frames.

| Phase | Until |
| --- | --- |
| Waiting for a finger | A frame looks like a lit fingertip. After 45 seconds it ends with "No Finger Found" |
| Finding the pulse | The last 10 seconds contain a pulse. After 45 seconds it ends with "No Pulse Found" |
| Measuring | 30 seconds have passed. It can be ended after 10 |

When the finger is gone for more than half a second, or the timestamps jump, it starts over. `RecordingSession` asks for camera permission, passes the frames on, locks exposure and white balance while measuring, and keeps the screen awake. Every recording ends with a result, a message with Try Again, or a cancel.

## Processing

`PPGProcessor` is described with its current constants in [PPG_VALIDATION.md](PPG_VALIDATION.md). The live BPM uses the last 10 seconds, the saved one the 30 seconds that were measured.

## Storage

`MeasurementStore` writes `measurements.json` in the app documents directory using ISO-8601 dates. The newest measurement comes first. The file is written before the list on screen changes, so a failed save is reported and nothing appears that is not on disk. An entry that cannot be decoded is skipped and the others still load. Before the next write, the original file is copied to `measurements-unreadable-<id>.json`, and History says so. Clear All deletes these copies too.

Tests and UI-test launch arguments can pass or select another directory. A normal launch does not.

## API

`APIClient.makeUploadRequest` builds `POST https://api.climbpulse.example.com/v1/measurements` with the measurement JSON. `uploadMeasurement` does not perform that request. It waits half a second and returns `true`. That return value is a stub, not a server response.

## Tests

`ClimbPulseTests` holds the unit tests. They run inside the app on a simulator, or directly on a Mac through `Package.swift`. `ClimbPulseUITests` launches the app. The shared scheme includes both.

`-ClimbPulseUITestIsolatedStorage` points the store at a temporary directory that is emptied at every launch. `-ClimbPulseShowFixtureResults` does the same and opens the app on the result of a synthetic 72 BPM measurement. Neither argument is set by a normal launch.
