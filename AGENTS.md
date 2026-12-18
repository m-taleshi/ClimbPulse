# ClimbPulse

You are in a native iOS research app. It estimates heart rate from a fingertip using the rear camera and flashlight. Processing and storage stay on the phone. There are no package dependencies.

Read this file before editing. It is the source of truth for agents. The README is the human summary.

## Map

| Path | Role |
| --- | --- |
| `ClimbPulse/Capture/CameraManager.swift` | Rear wide camera, torch, 30 fps, mean green channel |
| `ClimbPulse/Capture/PPGProcessor.swift` | Detrend, filter, peaks, BPM, quality. Do not retune it to make a test pass |
| `ClimbPulse/Models/` | `Measurement` and `PPGSample` |
| `ClimbPulse/Storage/MeasurementStore.swift` | `measurements.json` in the app documents directory |
| `ClimbPulse/API/APIClient.swift` | Builds a JSON request and does not send it |
| `ClimbPulse/Views/` | SwiftUI screens. Record is the home tab |
| `ClimbPulseTests/` | Unit tests. Storage tests use a temporary directory |
| `ClimbPulseUITests/` | Navigation tests. They launch with isolated storage |
| `docs/PPG_VALIDATION.md` | Estimator behaviour and its limits |
| `docs/TESTING.md` | How to run the tests |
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

## Build and test

```bash
xcodebuild -project ClimbPulse.xcodeproj -scheme ClimbPulse \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY= test
```

Use a simulator name that exists locally. Report the command and whether it passed. Do not report a test as passed unless it ran.

## Changing the repository

Keep changes small and on one branch from `dev`, then one pull request back to `dev`.

- Look for an open issue before starting. Reuse it.
- Open a new issue only when the change needs a public record: the estimator, signing, storage format, or a release. Do not open an issue per screen, per file, or per chore.
- Do not stack long-lived branches.
- Wait for the `build-and-test` and security checks. Do not bypass a failure.
- Merging into `dev` does not close an issue. Close an issue when its outcome is done.

Stop and ask the owner before merging into `main`, tagging a release, changing `MARKETING_VERSION`, uploading to TestFlight or App Store Connect, force-pushing, rewriting history, or changing repository visibility.

Routine work on the current branch does not need another question.
