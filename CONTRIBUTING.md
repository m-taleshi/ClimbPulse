# Contributing

Anyone can contribute. You don't need to ask first or open an issue. Fork the repository, make the change on a branch, and open a pull request to `main`. Merged work is credited in [AUTHORS.md](AUTHORS.md).

## Steps

1. Fork the repository and create a branch for one topic, for example `fix-history-date`.
2. Make the change. Read [AGENTS.md](AGENTS.md) for the code map and the rules that protect the measurement.
3. Run the tests:

   ```bash
   xcodebuild -project ClimbPulse.xcodeproj -scheme ClimbPulse \
     -destination 'platform=iOS Simulator,name=iPhone 17' \
     CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY= test
   ```

   Use a simulator that exists on your Mac. A simulator run is not a fingertip recording. If you also tried a physical iPhone, name the model and iOS version.
4. Add your row to `AUTHORS.md`.
5. Open the pull request. Say what changed and how you tested it.

GitHub Actions checks every pull request. Documentation-only changes finish in under a minute. Changes to the app build and test on an iOS Simulator, which takes several minutes. For a first-time contributor, a maintainer approves the first workflow run. [docs/TESTING.md](docs/TESTING.md) explains what runs when.

## Where to start

- Issues labelled [good first issue](https://github.com/m-taleshi/ClimbPulse/labels/good%20first%20issue) or [help wanted](https://github.com/m-taleshi/ClimbPulse/labels/help%20wanted).
- The estimator in `ClimbPulse/Capture/PPGProcessor.swift`, camera capture in `CameraManager.swift`, the screens in `ClimbPulse/Views/`, the synthetic tests, and the docs.

## Changes to the measurement

Keep the synthetic tests passing, or report the new numbers and explain why they moved. Do not change `PPGProcessor` only to make a test pass. Describe results as what was measured, not as clinical accuracy. [docs/PPG_VALIDATION.md](docs/PPG_VALIDATION.md) lists what to report.

## Keep out of the repository

- Recordings, measurement exports, participant data, or screenshots of profile fields
- Certificates, provisioning profiles, and keys
- A package dependency
- A network upload of measurement data

## Tools and credit

Use any editor or coding assistant you like. You are the author of what you submit and responsible for it. Do not add co-author trailers for tools or bots. `AUTHORS.md` lists people.

## Left to the maintainer

Releases and version numbers, TestFlight, the bundle id `jyu.ClimbPulse`, signing, and the iOS minimum.
