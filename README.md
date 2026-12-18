# ClimbPulse

<p align="center">
  <img src="logo.png" width="120" alt="ClimbPulse logo"/>
</p>

Camera PPG heart-rate app for iPhone. The rear camera and flashlight record a fingertip signal on device. The app estimates BPM, shows a waveform, and stores the measurement locally.

[![CI](https://github.com/m-taleshi/ClimbPulse/actions/workflows/ci.yml/badge.svg)](https://github.com/m-taleshi/ClimbPulse/actions/workflows/ci.yml)
[![Security scan](https://github.com/m-taleshi/ClimbPulse/actions/workflows/security.yml/badge.svg)](https://github.com/m-taleshi/ClimbPulse/actions/workflows/security.yml)

## What it does

- Captures frames from the rear camera at a requested 30 fps with the torch on.
- Averages the green channel and estimates BPM from the resulting series.
- Classifies the signal as Good or Noisy.
- Shows the waveform while recording.
- Saves measurements in the app's documents directory.
- Shares a text summary from the results screen.

The API client is a placeholder. It builds a JSON request for `https://api.climbpulse.example.com` and returns success without sending it. There is no operational backend.

This repository does not claim clinical accuracy, medical-device certification, or a validated error rate on people.

## Requirements

- iOS 18.5 or later. The app target sets this. The Xcode project setting is still 26.1 and is tracked in [issue 2](https://github.com/m-taleshi/ClimbPulse/issues/2).
- iPhone with a rear camera and flashlight.
- Xcode 26.1 or later for development.

## Develop

```bash
git clone https://github.com/m-taleshi/ClimbPulse.git
cd ClimbPulse
git checkout dev
open ClimbPulse.xcodeproj
```

Select the shared `ClimbPulse` scheme and an iPhone simulator or a device. Simulator builds used by CI disable signing. A physical device still uses the existing automatic signing setting.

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

Use a simulator name that exists on your machine. CI picks the first available iPhone.

## Workflow

Stable code stays on `main`. Integration happens on `dev`. Each change starts from a GitHub issue and a branch such as `feature/12-short-name`, then returns to `dev` through a pull request. Merging into `main` needs the repository owner's approval.

Details are in [CONTRIBUTING.md](CONTRIBUTING.md) and [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md). Current work is tracked with GitHub Issues, not a second roadmap.

## Documentation

- [Architecture](docs/ARCHITECTURE.md)
- [Development](docs/DEVELOPMENT.md)
- [Testing](docs/TESTING.md)
- [Physical iPhone testing](docs/DEVICE_TESTING.md)
- [PPG processing](docs/PPG_VALIDATION.md)
- [Releases](docs/RELEASE.md)
- [Where status lives](docs/ROADMAP.md)

## Privacy

Camera frames are used to compute the PPG series. Processing and storage stay on the phone. The placeholder API does not transmit a measurement. Do not commit recordings or participant data.

## License

MIT. See [LICENSE](LICENSE).
