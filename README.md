# ClimbPulse

<p align="center">
  <img src="logo.png" width="120" alt="ClimbPulse logo"/>
</p>

ClimbPulse is a research app for measuring heart rate from a fingertip with an iPhone camera. The rear camera and flashlight stay on the phone, the green channel is averaged into a pulse signal, and the app estimates beats per minute. It is meant to be read, repeated, and modified by researchers and by coding agents.

[![CI](https://github.com/m-taleshi/ClimbPulse/actions/workflows/ci.yml/badge.svg)](https://github.com/m-taleshi/ClimbPulse/actions/workflows/ci.yml)
[![Security scan](https://github.com/m-taleshi/ClimbPulse/actions/workflows/security.yml/badge.svg)](https://github.com/m-taleshi/ClimbPulse/actions/workflows/security.yml)

This is not a medical device. The repository does not claim clinical accuracy or a validated error rate on people. A synthetic test is not a study.

Agents: read [AGENTS.md](AGENTS.md) first. It is the map of this repository.

## What you can do with it

- Record a 30 second fingertip measurement on an iPhone.
- Watch the waveform and a Good or Noisy quality label while recording.
- Keep each measurement on the phone and share a text summary.
- Inspect the capture and the estimator. Both are short Swift files, with no package dependencies.
- Replay known pulse rates in unit tests. The fixtures live in `ClimbPulseTests/Fixtures/`.

Camera frames are reduced to the pulse series on device. Nothing in the current app sends a measurement to a server. The API client builds a request and then returns success without transmitting it.

## Run it

iOS 18.5 or later, and an iPhone with a rear camera and flashlight. Development uses Xcode 26.1 or later.

```bash
git clone https://github.com/m-taleshi/ClimbPulse.git
cd ClimbPulse
open ClimbPulse.xcodeproj
```

Select the shared `ClimbPulse` scheme. A simulator can build and can run the tests. It cannot stand in for a fingertip recording. On a physical iPhone the existing automatic signing setting is unchanged.

```bash
xcodebuild \
  -project ClimbPulse.xcodeproj \
  -scheme ClimbPulse \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY= \
  test
```

Use a simulator name that exists on your machine.

## Where the code is

| Path | What it is |
| --- | --- |
| `ClimbPulse/Capture/CameraManager.swift` | Rear camera, torch, green-channel samples |
| `ClimbPulse/Capture/PPGProcessor.swift` | Filter, peak picking, BPM, quality label |
| `ClimbPulse/Storage/MeasurementStore.swift` | Local JSON in the app documents directory |
| `ClimbPulse/API/APIClient.swift` | Placeholder. It does not send data |
| `ClimbPulse/Views/` | Record, recording, results, history, profile |
| `ClimbPulseTests/` | Estimator, storage, and request tests |
| `docs/PPG_VALIDATION.md` | What the estimator does and what it does not claim |
| `docs/DEVICE_TESTING.md` | Checklist for a physical iPhone |

## Contribute

Fork the repository, make the change, and open a pull request to `main`. You do not need to ask first. A merged pull request is listed under your name in [AUTHORS.md](AUTHORS.md).

Good first targets are the estimator, the camera capture, the screens, the synthetic tests, and the docs. See [CONTRIBUTING.md](CONTRIBUTING.md). Keep participant recordings and identifiers out of the repository.

## License

MIT. See [LICENSE](LICENSE).
