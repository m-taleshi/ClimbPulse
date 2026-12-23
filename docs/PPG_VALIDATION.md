# PPG processing and validation

This page describes the code in `PulseCamera.swift`, `PulseRecorder.swift`, `PulseReader.swift`, `PPGProcessor.swift`, `StairTestMethod.swift`, `BeatRates.swift`, and `Intensity.swift`. It is not a clinical validation report.

Software regression tests and scientific accuracy are separate. The unit tests check deterministic synthetic series. They do not measure agreement with a pulse oximeter or an ECG.

## Acquisition

- Rear wide camera, 640x480, 32-bit BGRA.
- Frame duration fixed at 1/30 second once the session runs, when the format supports 30 fps.
- Exposure and white balance adapt until a pulse is first detected, then lock for the rest of the recording when the device supports those modes.
- Torch level 0.6 during recording, or the highest level a hot phone still allows. The torch is switched on after the session starts and switched on again if the camera turns it off mid-recording. The live preview stays attached until the end, because attaching or removing it switches the torch off for a moment.
- Each frame is read with a stride of 2 across the full frame.
- A sample is the mean green and the mean red value of a frame, with its presentation time. Nothing is smoothed before the filters below.
- The red value also decides whether a finger is there: red of at least 40 out of 255, and more than twice the green. Behind a lit fingertip, an iPhone 14 Pro measured a mean red of 128 to 169 and a mean green below 1 ([issue 23](https://github.com/m-taleshi/ClimbPulse/issues/23)). A red object in front of the camera passes this check too. It still needs a pulse.

The measurement starts when a pulse is found in the samples so far. It takes 30 seconds, or 1, 2, or 3 minutes if the person chooses so. The live BPM uses the last 10 seconds, the saved BPM everything that was measured. A recording without a pulse gives no measurement.

Earlier versions smoothed the samples and limited their steps before the filters. On 384 computed pulses from NeuroKit2 (48 to 183 BPM, four noise levels), the mean absolute error of the beat count without this smoothing was 0.14, 0.22, 0.44, and 0.61 BPM, from no noise to the most, and 0.26, 0.40, 0.51, and 0.75 BPM with it. At the highest noise the beat count gave no BPM for most pulses, 66 of 96 without smoothing and 61 with it. This was before the stair-test method was added.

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
| Saved waveform | The filtered signal at about 15 points per second, in the light in which more stretches of the recording have clear beats |

Why the period comes first: at rest, a pulse often has a second, smaller wave after the main one. Counting peaks alone can take it for a beat. A second wave repeats the signal less than half as well as a full beat does, which is what the 55% is for. After two beats the signal repeats too, so the first good match is used and not the best one. Otherwise a fast, noisy pulse can be read as half its rate.

## Stair-test method

`StairTestMethod` comes from our research on stair tests with a smartphone. It reads many short windows that overlap, finds the beats in each of them, and takes the middle of their heart rates. It has two sets of settings, one for a pulse before an activity and one for the faster pulse after it. The app tries the set that fits the recording first, and then the other one.

The article about this method is not published yet. Its reference and the details will follow at [smartphone-ppg-stair-test](https://github.com/m-taleshi/smartphone-ppg-stair-test). Until then, the settings are in the code. `StairTestMethodTests` compares the results with those of the original code in Python.

On its own, the method finds a heart rate in any noise. So the app checks every result:

| Check | Why |
| --- | --- |
| The beats in the filtered signal are regular. As in a Good signal, at least 80% of the intervals are within 20% of the time between two beats at this heart rate | Noise and irregular movement also swing about as fast as a pulse, but not regularly |
| The windows repeat themselves after 0.3 to 1.5 seconds, the time between two beats at 200 to 40 BPM. Their mean similarity is at least 1.9 divided by the square root of the seconds: 0.60 for the last 10 seconds, 0.35 for a stretch of 30 seconds | In noise the similarity is low. In a short signal it can be high by chance |
| At this heart rate the brightness swings more strongly than at half of it, and more than a third as strongly as at a third of it | A slow, noisy pulse can look like two or three times as many beats. A third of a fast pulse can be breathing, so more is allowed there |

How strongly the brightness swings at a rate is a power, not an amplitude. The least-squares line is subtracted, a Hann window fades both ends, and the squared Fourier components within 8% of the rate are averaged. When none is that near, the nearest one counts. The check for every second beat uses the same measure.

The limits were chosen on computed signals and on recordings from our research that are not public.

## Longer recordings

The beat count expects one steady rate. After an activity the heart slows down, and after a minute or two its rate can be far from the one at the start. `PulseRecorder` therefore reads a recording in equal stretches of about 30 seconds. The stair-test method reads the same stretches. The saved BPM is the mean of the stretches with a pulse. At least half of them must have one, and the signal is Good when at least 80% of all stretches are. A recording of 30 seconds is one stretch.

On 240 computed pulses of 1, 2, and 3 minutes that fell like after exercise, from 130-185 to 90-120 BPM, with noise of 10% and 30%, the saved BPM was at most 1.3 BPM off. Read in one piece, it was up to 5.5 BPM too low.

A longer After has a lower mean, because it goes on while the heart slows down. Compare, the trend, and the words for how hard an activity was therefore use the first 30 seconds of a longer recording: the mean of the live BPM from second 10 to 30, each of which covers the 10 seconds before it. For a recording of 30 seconds they use the saved BPM. On the same pulses the mean of the start was at most 1.5 BPM off. The page of a test says when a number is from the first 30 seconds, and its violins still show every beat.

In a noisy recording, the start is harder to read. When fewer than half of the live values from second 10 to 30 are known, the BPM of the first stretch is used. When that has no pulse either, the comparison uses the BPM of the whole recording and says so. The words for how hard the activity was then say "at least", because the heart had time to slow down. On 720 computed pulses that fell like after exercise, with a brightness that wandered moderately to very strongly, 584 gave a result. In 477 of them the start could be read, and 5 of these were more than 10 BPM off.

## Heart rate during the recording

The app saves the live BPM once per second. Each value covers the 10 seconds before it, so the curve is smooth and shows a change some seconds late. The first values also use samples from before the countdown. A second without a pulse stays empty.

## From beat to beat

Compare shows the heart rate from each beat to the next, 60 divided by the time between them, as one dot per beat with a violin around the dots. `BeatRates` reads the beats from the saved waveform, so older measurements have the plot too. It does not change the saved BPM.

| Step | What it does |
| --- | --- |
| Signal | At least 10 points per second. Early versions saved 100 points for the whole recording, which are too few to time a beat |
| Beats | The steepest rises of the signal, at least 60% of the usual time between beats apart. The usual time comes from the heart rate at that second. A rise below 35% of the median of those around it does not count |
| Time of a beat | Half way up from its foot to its top, on a straight line between two points. Foot and top are looked for within 28% of the usual time between beats. The top of a pulse is flat, and noise moves it further |
| Unclear intervals | An interval that differs by more than 30% from the median of those around it is left out. A beat was missed there, or a movement looked like one |
| Shown or not | At least 8 intervals, and at most 10% of them unclear. Otherwise only the BPM is shown, for a longer recording that of its first 30 seconds |
| Violin | A Gaussian density of all dots. Its bandwidth follows Silverman's rule and is at least 1 BPM. The shape ends 2.2 bandwidths beyond the last dots. Each violin is equally wide at its widest place, so its area does not tell the number of beats |

"Around" means up to four on each side.

On computed pulses from 55 to 175 BPM that went through the filters above, the error of one interval had a standard deviation of 4 to 8 ms without noise, 7 to 14 ms with noise of 5%, and 12 to 21 ms with 10%. Noise of 5% means that its standard deviation in each frame is 5% of the pulse's height. For a fast heart this is a lot: at 175 BPM, 10 ms are 5 BPM. Noise therefore widens the violin, most of all when the heart is fast and steady. This table has the spread of the shown beats divided by the true one, with noise of 10%, as the median of 30 computed pulses each:

| Beats vary by (standard deviation) | 60 BPM | 100 BPM | 130 BPM | 150 BPM | 175 BPM |
| --- | --- | --- | --- | --- | --- |
| 5% | 1.0 | 1.0 | 1.3 | 1.4 | 1.3 |
| 3% | 1.1 | 1.2 | 1.8 | 1.9 | 1.7 |
| 1.5% | 1.7 | 1.8 | 2.9 | 3.4 | 3.1 |

With noise of 20%, the same values are 1.3 to 6.0. Right after exercise the heart beats fast and evenly, so the violin of the After mostly shows noise and how far the heart rate fell during the recording. The violin shows the range of the beats and is not a measure of heart-rate variability.

## How hard an activity was

For a test, Compare tells in words how hard the activity was for the heart. `Intensity` uses the share of the heart-rate reserve: how far the heart rate went on its way from the Before to the highest one expected at this age.

`share = (After - Before) / (highest - Before)`, with `highest = 208 - 0.7 * age` and at most 100%

| Share | Word |
| --- | --- |
| Under 30% | Very light |
| 30 to 39% | Light |
| 40 to 59% | Moderate |
| 60 to 89% | Vigorous |
| 90% or more | Near maximal |

The formula for the highest heart rate is from [Tanaka et al. (2001)](https://doi.org/10.1016/S0735-1097%2800%2901054-8), the limits are those of the American College of Sports Medicine ([Garber et al. 2011](https://doi.org/10.1249/MSS.0b013e318213fefb), Table 5). This is a rough estimate:

- The app shows the highest heart rate and the share rounded to 5, because more digits would look more exact than they are.
- The highest heart rate of a person can be far from the formula. The standard error of such formulas is about 11 BPM ([Nes et al. 2013](https://doi.org/10.1111/j.1600-0838.2012.01445.x), [Sarzynski et al. 2013](https://doi.org/10.1002/ajhb.22431)). The app also calculates with 10 BPM more and 10 BPM less, and shows two words when that changes the word. Beta blockers lower the highest heart rate much further.
- The Before is not always a true resting heart rate. When it is taken standing or soon after moving, it is higher, and the word can be too low.
- The heart slows down as soon as the activity ends. Even in the first 15 seconds, an ECG showed 7 to 9 BPM less than during the exercise, and a pulse counted by hand 20 to 27 BPM less ([DeVan et al. 2005](https://doi.org/10.1111/j.1600-0838.2004.409.x)). The After is a mean of 30 seconds, so it is lower still. When it began more than 30 seconds after the end, or the app does not know the end, the app shows only the lower word, with "At least" before it.
- After a very short activity the heart has not caught up yet, and the word is too low.
- The BPM right after exercise has not been compared with a reference device. A wrong BPM gives a wrong word.

There is no estimate under 18 years, without a birth month in the profile, with a Before above 100 BPM, when the heart rate did not rise, or when only "At least very light" would be left. The page then shows the change in BPM. The words describe the activity and not the person. They are calculated when the page opens and are not saved. A shared report has the words, but neither the age nor the numbers that would tell it.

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
- A rate that changes during the recording, such as in the first minute after exercise, is saved as one number: the mean of its stretches. In a stretch it is the mean when the beats are counted, or the middle of the short windows with the stair-test method. The two can differ by several BPM. The curve shows how the rate changed.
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
