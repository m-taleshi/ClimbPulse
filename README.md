# <img src="logo.png" width="40" alt="" align="center"> ClimbPulse

Take your pulse, take the stairs, take it again. ClimbPulse measures heart rate from a fingertip with the iPhone's rear camera and flashlight, before and after any activity, and shows both side by side. It is an open research app: the measurement runs entirely on the phone, the method is documented step by step, and the code is small enough to read in an afternoon.

**[Try it in your browser](https://m-taleshi.github.io/ClimbPulse/)**: take the test with a computed pulse, then disturb the signal and see what the method of the app still finds.

<p align="center">
  <img src="docs/media/app-start.png" width="200" alt="Start screen: the last test as a staircase from 61 up to 128 beats per minute, with the buttons Before &amp; After and Measure Once">
  <img src="docs/media/app-recording.png" width="200" alt="Recording: 62 BPM, the pulse line, 11 seconds left, and a heart that climbs one stair after the other">
  <img src="docs/media/app-comparison.png" width="200" alt="A test: a staircase from 61 up to 128 beats per minute with a pale step at 180, the highest expected, and the words Moderate to vigorous">
  <img src="docs/media/app-trend.png" width="200" alt="Compare tab: six tests over five weeks, each a line from Before up to After">
</p>
<p align="center"><sub>Screenshots from the iPhone simulator with computed example data. They show the app, not a measurement of a person.</sub></p>

[![CI](https://github.com/m-taleshi/ClimbPulse/actions/workflows/ci.yml/badge.svg)](https://github.com/m-taleshi/ClimbPulse/actions/workflows/ci.yml)
[![Security](https://github.com/m-taleshi/ClimbPulse/actions/workflows/security.yml/badge.svg)](https://github.com/m-taleshi/ClimbPulse/actions/workflows/security.yml)

## How it works

<table>
<tr>
<td width="240"><img src="docs/media/app-test.gif" width="220" alt="A whole test in the simulator: Before, the clock during the activity, After, and the result"></td>
<td>

Light from the flash passes through the fingertip. With each heartbeat the blood volume in the tissue changes, and so does the light that reaches the camera. This is photoplethysmography (PPG).

1. **Capture.** The rear camera records 30 frames per second with the flash on. Each 640×480 frame becomes two numbers, the mean of its green and of its red channel.
2. **Clean.** The series is detrended, median-filtered, and band-passed to the heart-rate range (about 0.6 to 4 Hz).
3. **Count.** The app finds the time after which the signal repeats itself, then every beat. The heart rate is 60 divided by the mean time between beats.
4. **Judge.** Regular beats are labelled Good. When a signal is too noisy to count them, the app uses the method of our stair-test research and labels the result Noisy. Here too the signal has to repeat like a pulse. Without a pulse there is no heart rate.

In a **Before & After** test, the app also keeps the time of the activity, and the barometer measures the height when you climb. Nothing has to be typed in. How hard it felt and a note are optional. The result shows the heart rate from beat to beat, before and after. With your birth month, it also tells how hard the activity was for your heart, as a rough estimate. A test fits on one page, which you can share as a PDF.

The countdown starts once a pulse is found. It takes 30 seconds, or up to 3 minutes if you choose so. Results stay in a JSON file on the phone; nothing is uploaded.

</td>
</tr>
</table>

[docs/PPG_VALIDATION.md](docs/PPG_VALIDATION.md) describes every step and its limits. The article about the stair-test method is not published yet, so its settings are only in the code. The details will follow at [smartphone-ppg-stair-test](https://github.com/m-taleshi/smartphone-ppg-stair-test).

## The original app

The idea of the stair test comes from [Porrastesti](https://www.jyu.fi/fi/hankkeet/porrastesti), an app and research project of the University of Jyväskylä (JYU) in Finland. The original app is free for [iPhone](https://apps.apple.com/fi/app/porrastesti-rfjm/id6746146061) and [Android](https://play.google.com/store/apps/details?id=fi.jyu.app.porrastesti&hl=fi), and estimates your endurance fitness.

ClimbPulse is a separate, open-source version by Mansour Taleshi. It is not the version developed by JYU, and it may differ from it.

## Status

ClimbPulse is research software, not a medical device. It makes no claim of clinical accuracy or a validated error rate.

- Unit tests check the estimator against synthetic pulses from 42 to 190 BPM and run on every pull request that changes the app.
- A functional run on an iPhone 14 Pro is recorded in [#4](https://github.com/m-taleshi/ClimbPulse/issues/4). The app has not been validated against a reference device.
- You can compare ClimbPulse with your own Garmin or Polar watch, see [climbpulse-watch](https://github.com/m-taleshi/climbpulse-watch) and [its website](https://m-taleshi.github.io/climbpulse-watch/).
- There is no fitness score. The app describes how hard an activity was and does not grade the person.
- Open method question: which colour channel to read first ([#23](https://github.com/m-taleshi/ClimbPulse/issues/23)). Movement of the finger can be taken for a pulse, see [the known limits](docs/PPG_VALIDATION.md#known-limits).

## Run it

You need Xcode 26.1 or later. Real measurements need an iPhone with iOS 18.5 or later and a rear camera with a flash; the simulator can build and run the tests but has no camera.

```bash
git clone https://github.com/m-taleshi/ClimbPulse.git
cd ClimbPulse
open ClimbPulse.xcodeproj
```

Run the tests from the command line:

```bash
scripts/test.sh core   # unit tests on the Mac itself, in about a minute
scripts/test.sh        # everything, with the UI tests, on an iPhone simulator
```

To run it on your own iPhone, select your team in Xcode; [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) explains signing.

## Where the code is

| Path | What it is |
| --- | --- |
| `ClimbPulse/Capture/PulseCamera.swift` | Camera, flash, and the mean color of each frame |
| `ClimbPulse/Capture/PulseRecorder.swift` | The rules of a recording: finger, pulse, countdown |
| `ClimbPulse/Capture/PulseReader.swift` | Chooses the heart rate, and checks a noisy one |
| `ClimbPulse/Capture/PPGProcessor.swift` | Clear signals: filtering, peak detection, BPM, quality label |
| `ClimbPulse/Capture/StairTestMethod.swift` | Noisy signals: the method of our stair-test research |
| `ClimbPulse/Models/ActivityTest.swift` | The order of a test: Before, activity, After |
| `ClimbPulse/Models/BeatRates.swift`, `Intensity.swift` | The heart rate from beat to beat, and how hard an activity was |
| `ClimbPulse/Storage/MeasurementStore.swift` | Measurements saved as JSON on the phone |
| `ClimbPulse/Views/` | The SwiftUI screens |
| `ClimbPulseTests/`, `ClimbPulseUITests/` | Unit tests with synthetic pulses, and UI tests |
| `scripts/test.sh` | Runs the tests on your Mac |
| `docs/` | Method, testing, device checklist, development, releases, and the website |

## Collaborate

ClimbPulse is open to collaboration: research with the app, a comparison with a reference device, a test on another iPhone, or work on the code. Write to Mansour Taleshi at [mansour.taleshi@gmail.com](mailto:mansour.taleshi@gmail.com) and say what you have in mind. [CONTRIBUTING.md](CONTRIBUTING.md) explains how it goes on from there.

Bug reports and ideas are welcome as [issues](https://github.com/m-taleshi/ClimbPulse/issues).

## Cite

The article on our heart-rate method is not published yet. Its reference will be added here when it is, and the details at [smartphone-ppg-stair-test](https://github.com/m-taleshi/smartphone-ppg-stair-test).

Until then, if you use ClimbPulse or its code in your work, please cite the app. GitHub shows the reference under "Cite this repository", from [CITATION.cff](CITATION.cff).

## License

MIT. See [LICENSE](LICENSE).
