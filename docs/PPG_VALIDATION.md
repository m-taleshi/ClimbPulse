# PPG processing and validation

This page describes the code in `PulseCamera.swift`, `PulseRecorder.swift`, and `PPGProcessor.swift`. It is not a clinical validation report.

Software regression tests and scientific accuracy are separate. The unit tests check deterministic synthetic series. They do not measure agreement with a pulse oximeter or an ECG.

## Acquisition

- Rear wide camera, 640x480, 32-bit BGRA.
- Frame duration fixed at 1/30 second once the session runs, when the format supports 30 fps.
- Exposure and white balance adapt until a pulse is first detected, then lock for the rest of the recording when the device supports those modes.
- Torch level 0.6 during recording, or the highest level a hot phone still allows. The torch is switched on after the session starts and switched on again if the camera turns it off mid-recording.
- Each frame is read with a stride of 2 across the full frame.
- A sample is the mean green value with its presentation time. Nothing is smoothed before the filters below.
- The mean red value only decides whether a finger is there: red of at least 40 out of 255, and more than twice the green. Behind a lit fingertip, an iPhone 14 Pro measured a mean red of 128 to 169 and a mean green below 1 ([issue 23](https://github.com/m-taleshi/ClimbPulse/issues/23)). A red object in front of the camera passes this check too. It still needs a pulse.

The 30 seconds start when a pulse is found in the samples so far. The live BPM uses the last 10 seconds, the saved BPM the 30 seconds that were measured. A recording without a pulse gives no measurement.

Earlier versions smoothed the samples and limited their steps before the filters. On 384 computed pulses from NeuroKit2 (48 to 183 BPM, four noise levels), the mean absolute error of the saved BPM without this smoothing was 0.14, 0.22, 0.44, and 0.61 BPM, from no noise to the most, and 0.26, 0.40, 0.51, and 0.75 BPM with it. At the highest noise most pulses gave no BPM at all, 66 of 96 without smoothing and 61 with it.

## From brightness to heart rate

More blood in the fingertip lets less light through, so a heartbeat is a dip in brightness. `PPGProcessor` turns the signal over first. After that a beat points up, also in the waveforms the app shows.

| Step | What it does |
| --- | --- |
| Time base | Uses the timestamps. Late or dropped frames are filled in by linear interpolation on an even time grid. After a gap of more than 0.5 seconds, or a timestamp that does not advance, only the samples after it count. At least 100 samples |
| Detrend | Subtracts the least-squares line |
| Median filter | Window of 5 |
| Soft clip | `3.5 * std` through `tanh` |
| Normalize | Zero mean, unit variance. A standard deviation below 0.0001 becomes a zero signal |
| Band-pass | One-pole high-pass at 0.6 Hz, then one-pole low-pass at 4.0 Hz |
| Smoothing | Moving average of `max(3, sampleRate / 12)` samples |
| Period | Correlates the signal with itself, shifted by 0.2 to 1.5 seconds. The period is the first shift with a local maximum of at least 55% of the best one. If the correlation there is below 0.5, there is no pulse and no BPM |
| Beats | Peaks above `mean + 0.3 * std`. Of peaks closer than 60% of the period, only the highest counts. A parabola through the peak and its neighbours places the beat between two frames |
| BPM | 60 divided by the mean of the intervals within 20% of the period, at least 3 of them. No BPM outside 40-200 |
| Quality | Good when at least 80% of the intervals are within 20% of the period, otherwise Noisy |
| Saved waveform | The filtered signal at about 15 points per second |

Why the period comes first: at rest, a pulse often has a second, smaller wave after the main one. Counting peaks alone can take it for a beat. A second wave repeats the signal less than half as well as a full beat does, which is what the 55% is for. After two beats the signal repeats too, so the first good match is used and not the best one. Otherwise a fast, noisy pulse can be read as half its rate.
<<<<<<< HEAD

## Heart rate during the recording

The app saves the live BPM once per second. Each value covers the 10 seconds before it, so the curve is smooth and shows a change some seconds late. The first values also use samples from before the countdown. A second without a pulse stays empty.

## Height and climbing power

In a Before & After test, `ClimbMeter` reads the relative altitude of the phone's barometer. The height is the difference between Start and the end of the After recording, because the barometer lags a few seconds behind. It is kept only when it is at least 2 meters up and the activity took at most 10 minutes: air pressure also changes with the weather. It is the height from start to end, not the sum of all climbs, and it has not been compared with a measured staircase.

Climbing power is body weight × 9.807 × height ÷ time, in watts. It needs the weight from the profile and a climb of at least 0.1 meters per second. It is the mean power that lifts the body, without the work of walking, so it is not the power of the muscles. A [stair ascent study](https://doi.org/10.1111/cpf.70073) used the same formula. The app derives no fitness score or VO2max from it.
=======
>>>>>>> origin/main

## Regression baseline

The synthetic signals listed in [TESTING.md](TESTING.md) stay within 1 BPM of their true rate: every whole rate from 45 to 190 BPM, other frame rates, dropped frames, drift, light noise, clipping, spikes, and lifelike pulses with a second wave and uneven beats. Signals without a pulse give no BPM, apart from at most 2 of 200 random ones.

These are computed signals. The bound is not a permitted error for a human measurement.

The first version of the estimator counted peaks on whole frames, cut off the decimals, looked at the broad side of the pulse between two beats, and ignored the timestamps. It was up to 10 BPM off on a perfect sine and gave a BPM for random noise ([issue 33](https://github.com/m-taleshi/ClimbPulse/issues/33), [issue 34](https://github.com/m-taleshi/ClimbPulse/issues/34)). Measurements saved with it keep their value.

## Known limits

- There is no reference-device comparison in this repository.
<<<<<<< HEAD
- A rate that changes during the recording, such as in the first minute after exercise, is saved as its mean over the 30 seconds. The curve shows how it changed.
=======
- A rate that changes during the recording, such as in the first minute after exercise, is saved as its mean over the 30 seconds.
>>>>>>> origin/main
- The estimator looks for a regular rhythm. An irregular heartbeat can give no BPM or a Noisy one.
- The signal is the green channel, which is very dark behind a lit fingertip. [Issue 23](https://github.com/m-taleshi/ClimbPulse/issues/23).

## How to evaluate a future algorithm change

Keep the synthetic regression suite. Add or replace cases instead of widening the 1 BPM tolerance to hide a regression.

When a change can affect real recordings, also report:

- Physical iPhone measurements from [DEVICE_TESTING.md](DEVICE_TESTING.md).
- A reference heart-rate device when one is available.
- Mean absolute BPM error, bias, and how often no BPM is returned.
- Quality labels on the same recordings.
- The heart-rate range and the motion or poor-signal cases that were tried.

Do not publish private recordings in this repository. Do not describe the result as clinically accurate or certified unless a separate document contains the evidence.
