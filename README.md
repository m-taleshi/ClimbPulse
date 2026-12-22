# <img src="logo.png" width="40" alt="" align="center"> ClimbPulse

ClimbPulse measures heart rate from a fingertip with the iPhone's rear camera and flashlight. It is an open research app: the measurement runs entirely on the phone, the method is documented step by step, and the code is small enough to read in an afternoon.

<p align="center">
  <img src="docs/media/record.png" width="200" alt="Record screen with the Start Measurement button and the last result">
  <img src="docs/media/recording.png" width="200" alt="Live measurement: camera preview ring at 57 bpm, 16 seconds remaining, and the pulse waveform">
  <img src="docs/media/result.png" width="200" alt="Result screen: 57 BPM, signal quality Good, and the recorded waveform">
  <img src="docs/media/history.png" width="200" alt="History list with two saved measurements">
</p>
<p align="center"><sub>Screenshots from an iPhone 14 Pro: real fingertip measurements of the maintainer at rest. They show the app, not a validation result.</sub></p>

[![CI](https://github.com/m-taleshi/ClimbPulse/actions/workflows/ci.yml/badge.svg)](https://github.com/m-taleshi/ClimbPulse/actions/workflows/ci.yml)
[![Security](https://github.com/m-taleshi/ClimbPulse/actions/workflows/security.yml/badge.svg)](https://github.com/m-taleshi/ClimbPulse/actions/workflows/security.yml)

## How it works

<table>
<tr>
<td width="240"><img src="docs/media/measurement.gif" width="220" alt="A measurement from start to result on an iPhone 14 Pro"></td>
<td>

Light from the flash passes through the fingertip. With each heartbeat the blood volume in the tissue changes, and so does the light that reaches the camera. This is photoplethysmography (PPG).

1. **Capture.** The rear camera records 30 frames per second with the flash on. Each 640×480 frame becomes one number, the mean of its green channel.
2. **Clean.** The series is detrended, median-filtered, and band-passed to the heart-rate range (about 0.6 to 4 Hz).
3. **Count.** The app finds the time after which the signal repeats itself, then every beat. The heart rate is 60 divided by the mean time between beats.
4. **Judge.** A signal that does not repeat like a pulse gives no heart rate. The others are labelled Good or Noisy by how regular the beats are.

The 30-second countdown starts once a pulse is found. Results stay in a JSON file on the phone; nothing is uploaded.

</td>
</tr>
</table>

Every constant and limit is in [docs/PPG_VALIDATION.md](docs/PPG_VALIDATION.md).

## Status

ClimbPulse is research software, not a medical device. It makes no claim of clinical accuracy or a validated error rate.

- Unit tests check the estimator against synthetic pulses from 42 to 190 BPM and run on every pull request that changes the app.
- A functional run on an iPhone 14 Pro is recorded in [#4](https://github.com/m-taleshi/ClimbPulse/issues/4). No comparison with a reference device exists yet.
- Open method question: which colour channel to use ([#23](https://github.com/m-taleshi/ClimbPulse/issues/23)).

## Run it

You need Xcode 26.1 or later. Real measurements need an iPhone with iOS 18.5 or later and a rear camera with a flash; the simulator can build and run the tests but has no camera.

```bash
git clone https://github.com/m-taleshi/ClimbPulse.git
cd ClimbPulse
open ClimbPulse.xcodeproj
```

Run the tests from the command line:

```bash
scripts/test.sh core   # unit tests on the Mac itself, in seconds
scripts/test.sh        # everything, with the UI tests, on an iPhone simulator
```

To run it on your own iPhone, select your team in Xcode; [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) explains signing.

## Where the code is

| Path | What it is |
| --- | --- |
| `ClimbPulse/Capture/PulseCamera.swift` | Camera, flash, and the mean color of each frame |
| `ClimbPulse/Capture/PulseRecorder.swift` | The rules of a recording: finger, pulse, 30 seconds |
| `ClimbPulse/Capture/PPGProcessor.swift` | Filtering, peak detection, BPM, quality label |
| `ClimbPulse/Storage/MeasurementStore.swift` | Measurements saved as JSON on the phone |
| `ClimbPulse/Views/` | The SwiftUI screens |
| `ClimbPulseTests/`, `ClimbPulseUITests/` | Unit tests with synthetic pulses, and UI tests |
| `scripts/test.sh` | Runs the tests on your Mac |
| `docs/` | Method, testing, device checklist, development, releases |

## Contribute

Anyone can contribute, without asking first. Fork the repository, make a change on a branch, and open a pull request to `main`. Merged work is credited in [AUTHORS.md](AUTHORS.md). [CONTRIBUTING.md](CONTRIBUTING.md) has the details, and issues labelled [good first issue](https://github.com/m-taleshi/ClimbPulse/labels/good%20first%20issue) are a place to start. Results from your own iPhone are welcome on [#4](https://github.com/m-taleshi/ClimbPulse/issues/4).

If you work with a coding tool, point it at [AGENTS.md](AGENTS.md).

## License

MIT. See [LICENSE](LICENSE).
