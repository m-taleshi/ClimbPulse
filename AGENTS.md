# ClimbPulse

ClimbPulse is a native iOS research app. It estimates heart rate from a fingertip using the rear camera and flashlight. Processing and storage stay on the phone. There are no package dependencies.

This file is the working guide for anyone who changes the repository, by hand or with a coding tool. Read it before editing. [README.md](README.md) is the overview and [CONTRIBUTING.md](CONTRIBUTING.md) the process.

## Map

| Path | Role |
| --- | --- |
| `ClimbPulse/Capture/PulseCamera.swift` | Rear wide camera, torch, 30 fps, mean color of each frame |
| `ClimbPulse/Capture/PulseRecorder.swift` | Rules of a recording, without a camera: finger, pulse, countdown, how it ends |
| `ClimbPulse/Capture/RecordingSession.swift` | Connects the two for the screens |
| `ClimbPulse/Capture/PulseReader.swift` | Chooses the heart rate: the beat count of a clear signal, or the stair-test method and a check |
| `ClimbPulse/Capture/PPGProcessor.swift` | Beat count: detrend, filter, peaks, BPM, quality. Do not retune it to make a test pass |
| `ClimbPulse/Capture/StairTestMethod.swift` | The method of our stair-test research. It must keep the results of the original code, so do not change it here |
| `ClimbPulse/Capture/ClimbMeter.swift` | Meters climbed, from the barometer |
| `ClimbPulse/Models/` | `Measurement`, labels, `ActivityTest` (the order of a test), `Comparison` (which measurements belong together), `BeatRates` (single beats), `Intensity` (how hard an activity was) |
| `ClimbPulse/Storage/MeasurementStore.swift` | `measurements.json` in the app documents directory |
| `ClimbPulse/API/APIClient.swift` | Builds a JSON request and does not send it |
| `ClimbPulse/Views/` | SwiftUI screens. Four tabs, Measure is the first. Type, motion and buttons are in `Design/`, colors in `Assets.xcassets` |
| `ClimbPulseTests/` | Unit tests. Storage tests use a temporary directory |
| `ClimbPulseUITests/` | UI tests with a computed pulse and isolated storage |
| `scripts/test.sh` | Runs the tests on a Mac. `Package.swift` exists only for its `core` and `noise` modes |
| `docs/index.html`, `docs/site/` | The website. A merge to `main` puts it online. Plain files: no build step, no library, nothing loaded from another server |
| `docs/site/method.js` | The method in JavaScript, for the website. `WebsiteTests` compares it with the app, so change both together |
| `docs/PPG_VALIDATION.md` | Estimator behaviour and its limits |
| `docs/TESTING.md` | Tests and what CI runs |
| `docs/DEVICE_TESTING.md` | Physical iPhone checklist |

The app target is iOS 18.5, Swift 5, SwiftUI, bundle id `jyu.ClimbPulse`. The shared scheme is `ClimbPulse`.

## Facts that constrain the work

- A passing synthetic BPM test is not clinical validation. Do not write copy that claims accuracy, certification, or a validated error rate.
- Simulator results are not fingertip results. Say which one you ran.
- Do not send measurement JSON anywhere. Do not commit recordings, participant data, certificates, or provisioning profiles.
- Tests that touch storage use a temporary directory.
- Do not add a package dependency.
- Do not change the bundle id, the Apple team, signing, or the iOS minimum unless the owner asks.
- Newer Apple APIs than iOS 18.5 need an availability check and a fallback.
- The person who makes and approves a change is its author. Do not add co-author trailers or credits for tools or bots.

## Build and test

```bash
scripts/test.sh core   # unit tests without a simulator, the same as on GitHub
scripts/test.sh        # everything, with the UI tests, on an iPhone simulator
scripts/test.sh noise  # prints the table of noisy signals in docs/PPG_VALIDATION.md
```

GitHub only builds the app and runs the core tests, so run the full suite here before a pull request that changes the app. Report the command and whether it passed. Do not report a test as passed unless it ran.

## Changing the repository

Branch from `main`, keep the branch to one topic, and open a pull request to `main`. Only the maintainer merges. People from outside agree on a change with the maintainer first, see `CONTRIBUTING.md`. A new contributor gets a row in `AUTHORS.md`.

- `ci-result` and `secret-and-private-data-scan` must pass. Do not bypass a failure. If `build-and-test` was cancelled because no macOS runner was available, re-run it.
- Pull requests are squash-merged, and the branch is deleted after the merge.

Stop and ask the owner before tagging a release, changing `MARKETING_VERSION`, uploading to TestFlight or App Store Connect, force-pushing, rewriting history, or changing repository settings or visibility.

Routine work on the current branch does not need another question.
