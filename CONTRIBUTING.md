# Contributing

ClimbPulse is a public research app. Fork it, change it, and open a pull request. Your merged work is credited in [AUTHORS.md](AUTHORS.md). You do not need to ask first, and you do not need an issue.

## Make a change

```bash
git clone https://github.com/m-taleshi/ClimbPulse.git
cd ClimbPulse
git checkout -b your-handle/short-description
```

Open the pull request against `main`. In the description, say what you changed and how you would like to be named. Add a row to `AUTHORS.md` in the same pull request.

Useful places to start:

- `ClimbPulse/Capture/PPGProcessor.swift` — the heart-rate estimator
- `ClimbPulse/Capture/CameraManager.swift` — camera, torch, and the green-channel signal
- `ClimbPulse/Views/` — the SwiftUI screens
- `ClimbPulseTests/` — synthetic pulse tests
- `docs/` — how the method is described

Open work is listed in [GitHub Issues](https://github.com/m-taleshi/ClimbPulse/issues). Pick one or bring your own.

## Show that it works

Paste the result of the tests in the pull request:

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

Use a simulator name that exists on your machine. A simulator run is not a fingertip recording. If you tried a physical iPhone, name the model and the iOS version. Do not attach a recording or a participant identifier.

GitHub Actions runs the same tests on the pull request. A failing check needs a fix.

## A change that touches the estimator

Keep the existing synthetic tests passing, or show the new numbers and say why they moved. Do not change `PPGProcessor` only to make a test pass. Do not write that the app is clinically accurate.

## What not to add

- Recordings, participant data, certificates, or provisioning profiles
- A package dependency
- A change to the bundle id `jyu.ClimbPulse`, signing, or the iOS minimum
- A network upload of measurement JSON

Releases and TestFlight stay with the maintainer.
