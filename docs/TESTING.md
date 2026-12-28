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
- The stair-test method gives the same results as its original code in Python, and its filter the same as SciPy.
- The choice between the two: clear pulses are read by the beat count, fast pulses in noise are found, a slow pulse is not read as two or three beats, a count of every second beat is not used, noise gives no BPM, and neither does most irregular movement at 110 swings a minute.
- The rules of a recording: no finger, no pulse, a lifted finger, a pause in the frames, the exact 30 seconds, and ending early.
- Longer recordings: the chosen time, a heart that slows down from 160 to 95 BPM, and noise in part of the recording. Compare uses their first 30 seconds.
- The order of a test: cancelling, taking the Before again, closing the app, long activities, and which heights count.
- Pairing Before and After, labels, the CSV export, and the beats of the heart on the screen.
- Single beats: their times within 16 ms up to 130 BPM and 30 ms up to 185 BPM on smooth computed pulses without noise, a missed beat, a second wave, and signals that are too noisy to show.
- How hard an activity was: every limit, two words when the highest heart rate is uncertain, and each reason to give no estimate.
- The time marks and pulse rows of recordings from a few seconds to many minutes.
- The report, on a simulator only: one page of A4 and of US Letter, also with long notes and long recordings, and without the age or a number that would tell it.
- Measurement JSON, also from version 1.0, store save/load/update/delete, a failed save, one damaged entry, and an unreadable file.
- Placeholder API request method, URL, content type, and body.
- The website runs the method in JavaScript. On a Mac, `WebsiteTests` gives both versions the same signals: heart rate, quality, beats, and the words for the effort must be equal.

The BPM of a clear pulse must be within 1 BPM of the true rate. The noisy pulses in these tests must be within 5, but others are further off. `scripts/test.sh noise` prints how far, for the [table of noisy signals](PPG_VALIDATION.md#regression-baseline). These are statements about computed signals, not accuracy claims for people.

Storage tests create a temporary directory and delete it. They do not call the documents-directory initializer.

The app asks for the camera when the first recording starts, not at launch. Unit tests never see the prompt. UI tests that start a recording answer it themselves.

API tests call `makeUploadRequest` only. They do not call `uploadMeasurement`, which sleeps and returns `true` without a network call.

## UI tests

`ClimbPulseUITests` checks:

- `MeasurementUITests`: one measurement from start to finish, one of 3 minutes, labels, Discard, and a recording without camera access or without a camera.
- `ActivityTestUITests`: a whole Before & After test with a title that stays readable, cancelling at each step, the effort scale, a test that cannot be saved at first, and two single measurements that become a test.
- `HistoryUITests`: filters, own labels, deleting, and Clear All.
- `CompareUITests`: how hard a test was and its explanation, the same without a birth month, and comparing any two measurements.
- `AccessibilityUITests`: Apple's accessibility audit for missing descriptions, small touch areas, and wrong traits. The colors of the bars and buttons after a switch to dark mode and back.

They use a computed pulse, faster than real time, and a temporary store. The launch arguments are in [ARCHITECTURE.md](ARCHITECTURE.md#tests). Nothing here shows that a fingertip recording works. Only the tests of dark mode and of the title look at colors, and no test compares pictures. Look at a changed screen yourself: light and dark, a small iPhone, the largest text size, Reduce Motion, and Reduce Transparency.

## Deinit on older simulator runtimes

The app target sets `SWIFT_DEFAULT_ACTOR_ISOLATION` to `MainActor`. That makes a class deinit call `swift_task_deinitOnExecutor`. On the iOS 26.1 simulator, with Xcode 27.2, releasing `MeasurementStore`, `PPGProcessor`, or the camera classes of that time aborted:

```text
pointer being freed was not allocated
swift::TaskLocal::StopLookupScope::~StopLookupScope()
swift_task_deinitOnExecutorImpl
<Class>.__deallocating_deinit
```

The same releases passed on the iOS 26.5 simulator, still with Xcode 27.2, before any deinit change. GitHub Actions run [50247118645](https://github.com/m-taleshi/ClimbPulse/actions/runs/50247118645) used Xcode 26.5 and the iOS 26.2 simulator, and every `MeasurementStoreTests` case aborted the same way. iOS 18.5 through 26.0, iOS 26.3, and iOS 26.4 were not run. The app minimum remains iOS 18.5.

`MeasurementStore`, `RecordingSession`, `ClimbMeter`, `APIClient`, `PreviewView`, and the coordinator of the month picker declare `nonisolated deinit`, so their own deinit does not call that runtime function. `PulseCamera` is not isolated to an actor, and `PPGProcessor` is a struct. `testReleasingTheRecordingSession` releases a `RecordingSession` and runs on an iOS 26.1 simulator without aborting. Give a new class a `nonisolated deinit` too.

## Commands

```bash
scripts/test.sh         # unit and UI tests on an iPhone simulator
scripts/test.sh core    # unit tests on the Mac itself, without a simulator
scripts/test.sh unit    # unit tests on an iPhone simulator
scripts/test.sh ui      # UI tests on an iPhone simulator
```

The script picks the first iPhone simulator of the newest installed iOS. Set `SIMULATOR` to a simulator id to use another one. It builds outside the repository and prints how many tests passed and failed.

`core` compiles everything except the screens and the camera for macOS through `Package.swift` and runs the unit tests in about a minute, without those that need iOS, such as the report. Use it while you work, and the full suite before you open a pull request that changes the app.

Physical checks are a separate checklist in [DEVICE_TESTING.md](DEVICE_TESTING.md).

## Continuous integration

GitHub runs only what a pull request needs. It never starts a simulator.

| Change | What runs |
| --- | --- |
| Documentation, templates, media, other workflows | `changes` and `ci-result` on Linux. No macOS runner |
| The app, its tests, the Xcode project, `Package.swift`, `scripts/`, `docs/site/method.js`, `ci.yml` | Also `build-and-test` on macOS: the core unit tests, then a build of the app and both test bundles |

`ci.yml` does not run on a push to `main`, only the scan of `security.yml` does. There is no scheduled run. To check `main`, start the workflow by hand (Actions, CI, Run workflow). A newer push to a pull request cancels the older run.

`ci-result` is the check that `main` requires, together with `secret-and-private-data-scan` from `security.yml`. It passes when `build-and-test` passed or was not needed, so a documentation pull request never waits for a skipped macOS job.

`build-and-test` uses the newest Xcode 26 on the `macos-26-intel` image, because the arm64 one often had no runner free. If it ends with "The job was not acquired by Runner", GitHub had no macOS runner free. Nothing in the change failed. Re-run the failed jobs.
