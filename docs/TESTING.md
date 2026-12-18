# Testing

Automated tests run on the iOS Simulator. They do not show that a fingertip recording works.

## Unit tests

`ClimbPulseTests` covers:

- Clean synthetic sines at 45, 60, 75, 90, 120, 150, and 180 BPM, 30 Hz, 20 seconds.
- 75 BPM at 20 Hz and 60 Hz.
- Amplitude, slow drift, small noise, clipping, and occasional spikes.
- Empty, flat, short, and out-of-range inputs.
- Signal-quality labels for a clean sine, a flat line, and noise without a pulse.
- Downsampling and filtered display length.
- Measurement JSON, store save/load/delete, and a corrupt file.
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

Unit tests run inside the app process. The record screen does not request camera permission in that process, so a fresh simulator does not sit on the system permission dialog. UI tests still request it.

API tests call `makeUploadRequest` only. They do not call `uploadMeasurement`, which sleeps and returns `true` without a network call.

## UI tests

`ClimbPulseUITests` checks:

- Record screen labels after launch.
- History empty state and the Profile form.
- The same record screen with the dark-appearance launch argument.
- The in-app camera alert on the launch after the system permission is denied.
- A results screen opened with `-ClimbPulseShowFixtureResults` and a synthetic 72 BPM value.

UI tests pass `-ClimbPulseUITestIsolatedStorage`, so they do not read or write an existing measurement file.

The dark-appearance test checks that the record screen is still there. It does not sample pixel colors.

## Commands

```bash
xcodebuild -project ClimbPulse.xcodeproj -scheme ClimbPulse \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -only-testing:ClimbPulseTests \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY= \
  test
```

Replace the destination with a simulator that exists locally. GitHub Actions runs both test targets and uploads the `.xcresult`.

Physical checks are a separate checklist in [DEVICE_TESTING.md](DEVICE_TESTING.md).
