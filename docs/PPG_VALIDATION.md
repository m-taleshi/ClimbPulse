# PPG processing and validation

This page describes the code in `PulseCamera.swift`, `PulseRecorder.swift`, `PulseReader.swift`, `PPGProcessor.swift`, and `StairTestMethod.swift`. It is not a clinical validation report.

Software regression tests and scientific accuracy are separate. The unit tests check deterministic synthetic series. They do not measure agreement with a pulse oximeter or an ECG.

## Acquisition

- Rear wide camera, 640x480, 32-bit BGRA.
- Frame duration fixed at 1/30 second once the session runs, when the format supports 30 fps.
- Exposure and white balance adapt until a pulse is first detected, then lock for the rest of the recording when the device supports those modes.
- Torch level 0.6 during recording, or the highest level a hot phone still allows. The torch is switched on after the session starts and switched on again if the camera turns it off mid-recording. The live preview stays attached until the end, because attaching or removing it switches the torch off for a moment.
- Each frame is read with a stride of 2 across the full frame.
- A sample is the mean green and the mean red value of a frame, with its presentation time. Nothing is smoothed before the filters below.
- The red value also decides whether a finger is there: red of at least 40 out of 255, and more than twice the green. Behind a lit fingertip, an iPhone 14 Pro measured a mean red of 128 to 169 and a mean green below 1 ([issue 23](https://github.com/m-taleshi/ClimbPulse/issues/23)). A red object in front of the camera passes this check too. It still needs a pulse.

The 30 seconds start when a pulse is found in the samples so far. The live BPM uses the last 10 seconds, the saved BPM the 30 seconds that were measured. A recording without a pulse gives no measurement.

Earlier versions smoothed the samples and limited their steps before the filters. On 384 computed pulses from NeuroKit2 (48 to 183 BPM, four noise levels), the mean absolute error of the saved BPM without this smoothing was 0.14, 0.22, 0.44, and 0.61 BPM, from no noise to the most, and 0.26, 0.40, 0.51, and 0.75 BPM with it. At the highest noise most pulses gave no BPM at all, 66 of 96 without smoothing and 61 with it.

## Clear and noisy signals

`PulseReader` chooses the heart rate, in this order:

1. The beat count, when it labels the signal Good. It reads the green light first, then the red.
2. The stair-test method on the red light, when its result passes the check. The label is Noisy.
3. A beat count that is labelled Noisy.

Otherwise there is no pulse and no BPM.

The beat count can take only every second beat, mostly in the live BPM of 10 seconds. The brightness then swings at least twice as strongly at double the counted rate, and the count is not used. Apart from that, a clear signal gives the same heart rate as before the stair-test method was added.

## Beat count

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

## Stair-test method

`StairTestMethod` comes from our research on stair tests with a smartphone. It reads many short windows that overlap, finds the beats in each of them, and takes the middle of their heart rates. It has two sets of settings, one for a pulse before an activity and one for the faster pulse after it. The app tries the set that fits the recording first, and then the other one.

The article about this method is not published yet. Its reference and the details will follow at [smartphone-ppg-stair-test](https://github.com/m-taleshi/smartphone-ppg-stair-test). Until then, the settings are in the code. `StairTestMethodTests` compares the results with those of the original code in Python.

On its own, the method finds a heart rate in any noise. So the app checks every result:

| Check | Why |
| --- | --- |
| The beats in the filtered signal are regular. As in a Good signal, at least 80% of the intervals are within 20% of the time between two beats at this heart rate | Noise and irregular movement also swing about as fast as a pulse, but not regularly |
| The windows repeat themselves after 0.3 to 1.5 seconds, the time between two beats at 200 to 40 BPM. Their mean similarity is at least 1.9 divided by the square root of the seconds: 0.60 for the last 10 seconds, 0.35 for a full recording | In noise the similarity is low. In a short signal it can be high by chance |
| At this heart rate the brightness swings more strongly than at half of it, and more than a third as strongly as at a third of it | A slow, noisy pulse can look like two or three times as many beats. A third of a fast pulse can be breathing, so more is allowed there |

How strongly the brightness swings at a rate is a power, not an amplitude. The least-squares line is subtracted, a Hann window fades both ends, and the squared Fourier components within 8% of the rate are averaged. When none is that near, the nearest one counts. The check for every second beat uses the same measure.

The limits were chosen on computed signals and on recordings from our research that are not public.

## Heart rate during the recording

The app saves the live BPM once per second. Each value covers the 10 seconds before it, so the curve is smooth and shows a change some seconds late. The first values also use samples from before the countdown. A second without a pulse stays empty.

## Height and climbing power

In a Before & After test, `ClimbMeter` reads the relative altitude of the phone's barometer. The height is the difference between Start and the end of the After recording, because the barometer lags a few seconds behind. It is kept only when it is at least 2 meters up and the activity took at most 10 minutes: air pressure also changes with the weather. It is the height from start to end, not the sum of all climbs, and it has not been compared with a measured staircase.

Climbing power is body weight × 9.807 × height ÷ time, in watts. It needs the weight from the profile and a climb of at least 0.1 meters per second. It is the mean power that lifts the body, without the work of walking, so it is not the power of the muscles. A [stair ascent study](https://doi.org/10.1111/cpf.70073) used the same formula. The app derives no fitness score or VO2max from it.

## Regression baseline

The synthetic signals listed in [TESTING.md](TESTING.md) stay within 1 BPM of their true rate: every whole rate from 45 to 190 BPM, other frame rates, dropped frames, drift, light noise, clipping, spikes, and lifelike pulses with a second wave and uneven beats. Random scenes without a finger give no BPM, apart from at most 2 of 200.

A second set has more noise than the beat count can usually handle. `scripts/test.sh noise` computes it again, from `SyntheticPPG.noisyPulse` with four levels of noise, `SyntheticPPG.scene`, and `SyntheticPPG.movement`:

| Computed signals | Method | BPM shown | Mean absolute error | More than 10 BPM off |
| --- | --- | --- | --- | --- |
| 1120 pulses of 60 to 125 BPM | Beat count only | 273 | 0.46 BPM | 1 |
| 1120 pulses of 60 to 125 BPM | With the stair-test method | 917 | 1.17 BPM | 0 |
| 1120 pulses of 130 to 195 BPM | Beat count only | 126 | 5.22 BPM | 25 |
| 1120 pulses of 130 to 195 BPM | With the stair-test method | 833 | 2.56 BPM | 9 |
| 600 signals of noise | Beat count only | 0 | | |
| 600 signals of noise | With the stair-test method | 0 | | |
| 250 irregular movements, 60 to 100 swings a minute | Beat count only | 1 | | |
| 250 irregular movements, 60 to 100 swings a minute | With the stair-test method | 5 | | |
| 400 irregular movements, 110 to 180 swings a minute | Beat count only | 19 | | |
| 400 irregular movements, 110 to 180 swings a minute | With the stair-test method | 115 | | |

The slower pulses and movements were read as in a Before recording, the others as in an After recording. Only the pulses have a true heart rate. For noise and movement, every BPM is wrong. Neither the 1 BPM nor the errors in the table are permitted errors for a measurement on a person.

The first version of the estimator counted peaks on whole frames, cut off the decimals, looked at the broad side of the pulse between two beats, and ignored the timestamps. It was up to 10 BPM off on a perfect sine and gave a BPM for random noise ([issue 33](https://github.com/m-taleshi/ClimbPulse/issues/33), [issue 34](https://github.com/m-taleshi/ClimbPulse/issues/34)). Measurements saved with it keep their value.

## Known limits

- There is no comparison with a reference device in this repository, neither at rest nor after exercise.
- A rate that changes during the recording, such as in the first minute after exercise, is saved as one number: the mean over the 30 seconds when the beats are counted, or the middle of the short windows with the stair-test method. The two can differ by several BPM. The curve shows how the rate changed.
- The estimator looks for a regular rhythm. An irregular heartbeat can give no BPM or a Noisy one.
- A Noisy result is less exact than a Good one. A noisy pulse below about 60 BPM often gives no BPM, and one that is shown can be some beats too high. One above about 180 BPM is read some beats too low.
- Movement can be taken for a pulse, so the finger has to be still. Slow irregular movement is nearly always recognized, but fast movement, above about 110 swings a minute, less often. A finger that taps or shakes regularly, one to three times a second, is not recognized, and neither is panting.
- Behind a lit fingertip the green light is very dark and the red one bright. The app reads green first and red only without a clear pulse in green. Which order is better is an open question ([issue 23](https://github.com/m-taleshi/ClimbPulse/issues/23)).

## How to evaluate a future algorithm change

Keep the synthetic regression suite. Add or replace cases instead of widening the 1 BPM tolerance to hide a regression.

When a change can affect real recordings, also report:

- Physical iPhone measurements from [DEVICE_TESTING.md](DEVICE_TESTING.md).
- A reference heart-rate device when one is available.
- Mean absolute BPM error, bias, and how often no BPM is returned.
- The table of noisy signals from `scripts/test.sh noise`.
- Quality labels on the same recordings.
- The heart-rate range and the motion or poor-signal cases that were tried.

Do not publish private recordings in this repository. Do not describe the result as clinically accurate or certified unless a separate document contains the evidence.
