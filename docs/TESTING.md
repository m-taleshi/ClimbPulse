# Testing

The unit tests run on a Mac or on an iOS Simulator, the UI tests on a simulator. Neither shows that a fingertip recording works.

## Unit tests

`ClimbPulseTests` covers:

- Clean synthetic sines at 45, 60, 75, 90, 120, 150, and 180 BPM, 30 Hz, 20 seconds.
- 75 BPM at 20 Hz and 60 Hz.
- Amplitude, slow drift, small noise, clipping, and occasional spikes.
- Empty, flat, short, and out-of-range inputs.
- Signal-quality labels for a clean sine, a flat line, and noise without a pulse.
- Downsampling and filtered display length.
- Measurement JSON, store save/load/delete, a failed save, one damaged entry, and an unreadable file.
- Placeholder API request method, URL, content type, and body.

The BPM tolerance for those clean cases is one sample of peak spacing, plus half a BPM for integer rounding:

```text
tolerance = bpm^2 / (60 * sampleRate) + 0.5
```

At 30 Hz that is about 2.5 BPM at 60 BPM and about 18.5 BPM at 180 BPM. A passing result means the current estimator stayed inside that bound on the synthetic series. It is not an accuracy claim for people.

Two behaviors are limitations, not hidden failures:

- `testZeroTimestampsAreNotRejected` is an expected failure. The estimator still returns a BPM when every timestamp is zero. [Issue 6](https://github.com/m-taleshi/ClimbPulse/issues/6).
- `testDroppedSamplesAreAKnownGapLimitation` asserts that dropping samples changes the estimate, because gaps are not read from timestamps.

Storage tests create a temporary directory and delete it. They do not call the documents-directory initializer.

Unit tests run inside the app process, so the record screen requests camera permission the same way a normal launch does. On the iOS 26.1 simulator, `APIClientTests` still finished after camera permission for `jyu.ClimbPulse` was reset. UI tests dismiss or deny the system prompt themselves.

API tests call `makeUploadRequest` only. They do not call `uploadMeasurement`, which sleeps and returns `true` without a network call.

## UI tests

`ClimbPulseUITests` checks:

- Record screen labels after launch.
- History empty state and the Profile form.
- The same record screen with the dark-appearance launch argument.
- The in-app camera alert on the launch after the system permission is denied.
- The result of a synthetic 72 BPM measurement, opened with `-ClimbPulseShowFixtureResults`: Save Result is visible without scrolling, saves, and closes the screen. Discard asks first and saves nothing. Clear All in History asks first.

UI tests pass `-ClimbPulseUITestIsolatedStorage`, so they do not read or write an existing measurement file.

The dark-appearance test checks that the record screen is still there. It does not sample pixel colors.

## Deinit on older simulator runtimes

The app target sets `SWIFT_DEFAULT_ACTOR_ISOLATION` to `MainActor`. That makes a class deinit call `swift_task_deinitOnExecutor`. On the iOS 26.1 simulator, with Xcode 27.2, releasing `MeasurementStore`, `PPGProcessor`, `RecordingState`, or `CameraManager` aborted:

```text
pointer being freed was not allocated
swift::TaskLocal::StopLookupScope::~StopLookupScope()
swift_task_deinitOnExecutorImpl
<Class>.__deallocating_deinit
```

The same releases passed on the iOS 26.5 simulator, still with Xcode 27.2, before any deinit change. GitHub Actions run [50247118645](https://github.com/m-taleshi/ClimbPulse/actions/runs/50247118645) used Xcode 26.5 and the iOS 26.2 simulator, and every `MeasurementStoreTests` case aborted the same way. iOS 18.5 through 26.0, iOS 26.3, and iOS 26.4 were not run. The app minimum remains iOS 18.5.

`MeasurementStore`, `CameraManager`, `RecordingState`, `APIClient`, and `PreviewView` declare `nonisolated deinit`, so their own deinit does not call that runtime function. After that change, the `MeasurementStore` tests and a direct `RecordingState` release passed on iOS 26.1. `PPGProcessor` still aborts there, and releasing a `CameraManager` aborts while it releases its `PPGProcessor`. That remainder is [issue 16](https://github.com/m-taleshi/ClimbPulse/issues/16).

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
