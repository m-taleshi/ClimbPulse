# Testing

The unit tests run on a Mac or on an iOS Simulator, the UI tests on a simulator. Neither shows that a fingertip recording works.

## Unit tests

`ClimbPulseTests` covers:

- Clean synthetic sines at every whole rate from 45 to 190 BPM, 30 Hz, 30 seconds, and other rates at 20, 24, and 60 Hz.
- Lifelike pulses from 42 to 186 BPM: a sharp dip per beat, a second wave of up to 60%, uneven beats, breathing drift, and noise.
- Very small and large amplitudes, slow drift, noise, clipping, and occasional spikes.
- Dropped frames, a 10-second gap, and timestamps that do not advance.
- Empty, flat, short, and out-of-range inputs, and 600 random scenes without a finger.
- The saved waveform keeps every beat up to 190 BPM.
- The rules of a recording: no finger, no pulse, a lifted finger, a pause in the frames, the exact 30 seconds, and ending early.
<<<<<<< HEAD
- The order of a test: cancelling, taking the Before again, closing the app, long activities, and which heights count.
- Pairing Before and After, labels, the CSV export, and the beats of the heart on the screen.
- Measurement JSON, also from version 1.0, store save/load/update/delete, a failed save, one damaged entry, and an unreadable file.
=======
- Measurement JSON, store save/load/delete, a failed save, one damaged entry, and an unreadable file.
>>>>>>> origin/main
- Placeholder API request method, URL, content type, and body.

The BPM must be within 1 BPM of the true rate. That is a statement about computed signals, not an accuracy claim for people.

Storage tests create a temporary directory and delete it. They do not call the documents-directory initializer.

The app asks for the camera when the first recording starts, not at launch. Unit tests never see the prompt. UI tests that start a recording answer it themselves.

API tests call `makeUploadRequest` only. They do not call `uploadMeasurement`, which sleeps and returns `true` without a network call.

## UI tests

`ClimbPulseUITests` checks:

<<<<<<< HEAD
- `MeasurementUITests`: one measurement from start to finish, labels, Discard, and a recording without camera access or without a camera.
- `ActivityTestUITests`: a whole Before & After test, cancelling at each step, the effort scale, a test that cannot be saved at first, and two single measurements that become a test.
- `HistoryUITests`: filters, own labels, deleting, Clear All, and comparing any two measurements.
- `AccessibilityUITests`: Apple's accessibility audit for missing descriptions, small touch areas, and wrong traits.
=======
- Record screen labels after launch.
- History empty state and the Profile form.
- The same record screen with the dark-appearance launch argument.
- Start Measurement without camera permission, and on the simulator, which has no camera. Both explain the problem and lead back.
- The result of a synthetic 72 BPM measurement, opened with `-ClimbPulseShowFixtureResults`: Save Result is visible without scrolling, saves, and closes the screen. Discard asks first and saves nothing. Clear All in History asks first.
>>>>>>> origin/main

They use a computed pulse, faster than real time, and a temporary store. The launch arguments are in [ARCHITECTURE.md](ARCHITECTURE.md#tests). Nothing here shows that a fingertip recording works, and no test compares colors or pictures. Look at a changed screen yourself: light and dark, a small iPhone, the largest text size, and Reduce Motion.

## Deinit on older simulator runtimes

The app target sets `SWIFT_DEFAULT_ACTOR_ISOLATION` to `MainActor`. That makes a class deinit call `swift_task_deinitOnExecutor`. On the iOS 26.1 simulator, with Xcode 27.2, releasing `MeasurementStore`, `PPGProcessor`, or the camera classes of that time aborted:

```text
pointer being freed was not allocated
swift::TaskLocal::StopLookupScope::~StopLookupScope()
swift_task_deinitOnExecutorImpl
<Class>.__deallocating_deinit
```

The same releases passed on the iOS 26.5 simulator, still with Xcode 27.2, before any deinit change. GitHub Actions run [50247118645](https://github.com/m-taleshi/ClimbPulse/actions/runs/50247118645) used Xcode 26.5 and the iOS 26.2 simulator, and every `MeasurementStoreTests` case aborted the same way. iOS 18.5 through 26.0, iOS 26.3, and iOS 26.4 were not run. The app minimum remains iOS 18.5.

<<<<<<< HEAD
`MeasurementStore`, `RecordingSession`, `ClimbMeter`, `APIClient`, `PreviewView`, and the coordinator of the month picker declare `nonisolated deinit`, so their own deinit does not call that runtime function. `PulseCamera` is not isolated to an actor, and `PPGProcessor` is a struct. `testReleasingTheRecordingSession` releases a `RecordingSession` and runs on an iOS 26.1 simulator without aborting. Give a new class a `nonisolated deinit` too.
=======
`MeasurementStore`, `RecordingSession`, `APIClient`, and `PreviewView` declare `nonisolated deinit`, so their own deinit does not call that runtime function. `PulseCamera` is not isolated to an actor, and `PPGProcessor` is a struct. `testReleasingTheRecordingSession` releases a `RecordingSession` and runs on an iOS 26.1 simulator without aborting. Give a new class a `nonisolated deinit` too.
>>>>>>> origin/main

## Commands

```bash
scripts/test.sh         # unit and UI tests on an iPhone simulator
scripts/test.sh core    # unit tests on the Mac itself, without a simulator
scripts/test.sh unit    # unit tests on an iPhone simulator
scripts/test.sh ui      # UI tests on an iPhone simulator
```

The script picks the first iPhone simulator of the newest installed iOS. Set `SIMULATOR` to a simulator id to use another one. It builds outside the repository and prints how many tests passed and failed.

`core` compiles everything except the screens and the camera for macOS through `Package.swift` and runs the same unit tests in seconds. Use it while you work, and the full suite before you open a pull request that changes the app.

Physical checks are a separate checklist in [DEVICE_TESTING.md](DEVICE_TESTING.md).

## Continuous integration

GitHub runs only what a pull request needs. It never starts a simulator.

| Change | What runs |
| --- | --- |
| Documentation, templates, media, other workflows | `changes` and `ci-result` on Linux. No macOS runner |
| The app, its tests, the Xcode project, `Package.swift`, `scripts/`, `ci.yml` | Also `build-and-test` on macOS: the core unit tests, then a build of the app and both test bundles |

There is no run on a push to `main` and no scheduled run. To check `main`, start the workflow by hand (Actions, CI, Run workflow). A newer push to a pull request cancels the older run.

`ci-result` is the check that `main` requires, together with `secret-and-private-data-scan` from `security.yml`. It passes when `build-and-test` passed or was not needed, so a documentation pull request never waits for a skipped macOS job.

`build-and-test` uses the newest Xcode 26 on the `macos-26-intel` image, because the arm64 one often had no runner free. If it ends with "The job was not acquired by Runner", GitHub had no macOS runner free. Nothing in the change failed. Re-run the failed jobs.
