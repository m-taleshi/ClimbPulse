# Architecture

ClimbPulse is one iOS app target with no package dependencies. `Package.swift` is there only so that `swift test` can run the unit tests on a Mac without a simulator.

```text
ClimbPulse/
├── API/APIClient.swift          Placeholder upload client
├── Capture/
│   ├── FrameSource.swift        Where frames come from: the camera or a computed pulse
│   ├── PulseCamera.swift        Rear camera, torch, mean color of each frame
│   ├── PulseRecorder.swift      Rules of a recording: finger, pulse, countdown, end
│   ├── RecordingSession.swift   Connects the two for the screens
│   ├── PulseReader.swift        Chooses the heart rate, and checks a noisy one
│   ├── PPGProcessor.swift       Clear signals: filter, period, beats, BPM, quality
│   ├── StairTestMethod.swift    Noisy signals: the method of our stair-test research
│   ├── ButterworthFilter.swift  The filter of that method
│   ├── BeatTracker.swift        Beats for the heart on the screen, not for the result
│   └── ClimbMeter.swift         Meters climbed, from the barometer
├── Models/                      Measurement, labels, ActivityTest, Comparison, single beats, intensity, CSV export
├── Storage/MeasurementStore.swift
├── Testing/                     Computed pulse and sample data, Debug builds only
├── Views/
│   ├── Measure/                 Start page, recording, result of one measurement
│   ├── ActivityTest/            The guided Before & After test
│   ├── Compare/                 Tests over time, one test, any two measurements
│   ├── History/                 Saved measurements, filters, export
│   ├── Profile/                 Facts about the person, How It Works
│   ├── Charts/                  Stairs, heart-rate curves, violins, the whole pulse
│   ├── Report/                  A measurement or a test on one page, as a PDF
│   ├── Components/              Rows, label picker, note field
│   └── Design/                  Type, spacing, motion, buttons, the heart
└── ClimbPulseApp.swift
```

`ContentView` has four tabs: Measure, Compare, History, and Profile. Measure opens one of two flows full screen. Measure Once is `MeasurementFlowView`: a recording, then its result, which is saved with a label in one tap. Before & After is `TestFlowView`.

## A test

`ActivityTest` holds the order of a guided test. It has no camera and no clock, so it is tested without them.

| Step | What happens |
| --- | --- |
| Overview | Says what will come |
| Before | A recording. It is saved at once |
| Ready | Waits for Start. Asks for motion access the first time |
| Activity | The clock runs. The screen stays on for 10 minutes and may lock after that |
| After | A recording. It is saved with the time, the height, and the body weight from the profile |
| Result | The comparison, with an optional effort from 0 to 10 and a note |

The start of a running activity is kept in `UserDefaults` until the After is there. An app that was closed meanwhile opens on the running clock again, for up to 24 hours. Before each save, the test compares itself with the file and writes what is missing, so an earlier failed save is made good.

A test is not stored as such. `Comparison.tests` pairs every After with the latest Before or Resting that has no other After. The After of a guided test always counts. Two measurements that were labelled by hand count when they are at most 6 hours apart. Changing a label therefore changes the pairs.

## Plots and reports

The page of a measurement shows the whole recording: the heart rate with five to eight time marks (`TimeAxis`), and the pulse in rows of ten seconds (`PulseRows`), so that closer waves are a faster heart in every recording.

Compare shows results and no raw signals: the heart rate from beat to beat as two violins (`BeatRates`, `Violin`), and how hard the activity was (`Intensity`). Both are calculated from the saved measurements when the page opens. [PPG_VALIDATION.md](PPG_VALIDATION.md) explains them.

Share Report draws one page of A4 or US Letter (`ReportPage`). The page of a measurement has the same two plots as the app. The page of a test has the violins, both heart-rate curves, and the words for how hard it was, but not the expected highest heart rate or the levels in the plot, because they would tell the age. The texts come first, and the plots share the rest of the page. The PDF is made when the person shares it, and the app sends it nowhere itself.

## Design

The staircase of the app icon carries the data: landings are as high as the heart rate, about 20 beats per minute a step, and the time of a recording is a staircase that the heart climbs. Colors are in the asset catalog, for light and dark. A label always has a color, a symbol, and a word. Text follows the text size setting, and movement stops with Reduce Motion. On iOS 26, buttons and bars use Liquid Glass; `Design/Buttons.swift` and `Design/Metrics.swift` hold the fallback for iOS 18.

## Capture

A recording has three parts, so that its rules can be tested without a camera.

`PulseCamera` runs the hardware for one recording. It opens the rear wide camera with the 640x480 session preset and 32-bit BGRA frames. Once the session runs, it fixes the frame duration at 1/30 second and switches the torch on. Both must wait until then: adding the camera input resets the frame durations, and attaching the live preview to a running session switches the torch off, so a key-value observer switches it back on. The screen keeps the preview attached for the same reason and only covers it while measuring. Everything happens on one serial queue. A cancel during a slow start therefore runs after it, and the torch is always off at the end. An interruption, a camera error, or five seconds without a frame is reported.

Each frame is read across its whole area, every second pixel of every second row. The camera reports the mean red, the mean green, and the presentation time.

`PulseRecorder` decides what the frames mean. It is a plain value without a clock: time only passes with the timestamps of the frames.

| Phase | Until |
| --- | --- |
| Waiting for a finger | A frame looks like a lit fingertip. After 45 seconds it ends with "No Finger Found" |
| Finding the pulse | The last 10 seconds contain a pulse. After 45 seconds it ends with "No Pulse Found" |
| Measuring | 30 seconds have passed, or the longer time that was chosen (`RecordingLength`). It can be ended after 10 |

When the finger is gone for more than half a second, or the timestamps jump, it starts over. `RecordingSession` asks for camera permission, passes the frames on, and locks exposure and white balance while measuring. Its values are separate, so that thirty times a second only the pulse line is drawn again. Every recording ends with a result, a message that says what to do, or a cancel.

## Processing

`PulseReader` gives `PulseRecorder` the heart rate. In a clear signal `PPGProcessor` counts the beats. A noisy one is read with `StairTestMethod`, and the result has to pass a check. [PPG_VALIDATION.md](PPG_VALIDATION.md) describes the steps and the current constants. The live BPM uses the last 10 seconds, the saved one everything that was measured. `PulseRecorder` reads a longer recording in stretches of about 30 seconds.

## Storage

`MeasurementStore` writes `measurements.json` in the app documents directory using ISO-8601 dates. The newest measurement comes first. The file is written before the list on screen changes, so a failed save is reported and nothing appears that is not on disk. An entry that cannot be decoded is skipped and the others still load. Before the next write, the original file is copied to `measurements-unreadable-<id>.json`, and History says so. Clear All deletes these copies too.

A measurement can also have a label, a note, the heart rate at every second, and the activity before it. They are optional in the file, so measurements from earlier versions still load.

Tests and UI-test launch arguments can pass or select another directory. A normal launch does not.

## API

`APIClient.makeUploadRequest` builds `POST https://api.climbpulse.example.com/v1/measurements` with the measurement JSON. `uploadMeasurement` does not perform that request. It waits half a second and returns `true`. That return value is a stub, not a server response.

## Tests

`ClimbPulseTests` holds the unit tests. They run inside the app on a simulator, or directly on a Mac through `Package.swift`. `ClimbPulseUITests` launches the app. The shared scheme includes both.

Debug builds know these launch arguments. Each of them except `-ClimbPulseSyntheticSpeed`, which only works together with `-ClimbPulseSyntheticPulse`, points the store at a temporary directory that is emptied at every launch. A normal launch sets none.

| Argument | Effect |
| --- | --- |
| `-ClimbPulseUITestIsolatedStorage` | Only the temporary directory |
| `-ClimbPulseShowFixtureResults` | Opens the result of a synthetic 72 BPM measurement |
| `-ClimbPulseSampleHistory` | Six tests over five weeks, and some single measurements |
| `-ClimbPulseSyntheticPulse 62,134-112` | A computed pulse instead of the camera, one rate per recording. `134-112` falls from 134 towards 112 |
| `-ClimbPulseSyntheticSpeed 10` | Makes the computed pulse ten times as fast as real time |

The profile is kept in `UserDefaults`, so an argument can also set it for one launch: `-profile_birthdate "<real>581126400</real>"` is a birth month of June 1988.
