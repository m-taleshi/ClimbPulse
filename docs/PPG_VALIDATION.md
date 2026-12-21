# PPG processing and validation

This page describes the code in `CameraManager.swift` and `PPGProcessor.swift`. It is not a clinical validation report.

Software regression tests and scientific accuracy are separate. The unit tests check deterministic synthetic series. They do not measure agreement with a pulse oximeter or an ECG.

## Acquisition

- Rear wide camera, 640x480, 32-bit BGRA.
- Frame duration fixed at 1/30 second once the session runs, when the format supports 30 fps.
- Exposure and white balance adapt until a pulse is first detected, then lock for the rest of the recording when the device supports those modes.
- Torch level `min(0.6, maximum available)` during recording. The torch is switched on after the session starts and switched on again if the camera turns it off mid-recording.
- Each frame is read with a stride of 2 across the full frame.
- The returned sample is the mean green value. The mean red value is computed and not used.
- Values are clamped to 0...255, exponentially smoothed, and then limited to a step of 18 from the previous stored sample.
- Timestamp is the presentation time relative to the first frame.
- Sample rate passed into the processor is `count / duration` after the first interval, otherwise 30.

Recording is 30 seconds once the countdown starts. The saved measurement trims to the post-detection window when that timestamp exists, rejects a buffer of 50 samples or fewer, then runs `cleanedSignal` before the final BPM and quality calls. Live BPM during the session uses the unsaved sample buffer.

## Processor parameters

| Step | Current value |
| --- | --- |
| Configured heart-rate band | 0.67-3.33 Hz |
| BPM window | Last 10 seconds |
| Minimum samples for BPM or quality | 100 |
| Detrend | Subtract the least-squares line |
| Median filter | Window of 5 |
| Soft clip | `3.5 * std` through `tanh` |
| Normalize | Zero mean, unit variance. A standard deviation below 0.0001 becomes a zero signal |
| High-pass cutoff | `max(0.6, 0.67 * 0.9)` Hz, so 0.6 Hz |
| Low-pass cutoff | `min(4.0, 3.33 * 1.2)` Hz, so about 4.0 Hz |
| Filter | One-pole high-pass, then one-pole low-pass. Non-positive sample rates use a 1-second sample interval inside the filter |
| Extra smoothing | Moving average of `max(3, sampleRate / 12)` samples |
| Peaks | Local maximum against the two neighbors on each side, above `mean + 0.3 * std`, at least 6 samples after the previous peak |
| Intervals kept | 0.3-1.5 seconds |
| BPM | `Int(60 / median interval)`, then discarded outside 40-200 |
| Quality | Noisy when the peak count is outside `0.5-3.5` peaks per second of the buffer duration, when fewer than 3 intervals exist, or when the interval coefficient of variation is 0.25 or greater |
| Downsample | 100 evenly strided values when the buffer is longer |
| Display filter | Same preprocess and band-pass on the last 6 seconds |

## Regression baseline

Clean sines at the rates and sample rates listed in [TESTING.md](TESTING.md) stayed within one sample of peak spacing on the current algorithm:

```text
allowed absolute error = bpm^2 / (60 * sampleRate) + 0.5 BPM
```

That bound is the quantization of this estimator. It is not a permitted error for a human measurement.

The same one-sample bound also passed for amplitude changes, a slow linear drift, small seeded noise, clipping, and occasional spikes on the fixtures in `ClimbPulseTests`.

## Known processor limits

- Timestamps are not used. Zero timestamps still produce a BPM. Dropped samples change the estimate because the array gets shorter. [Issue 6](https://github.com/m-taleshi/ClimbPulse/issues/6).
- A non-positive sample rate produces no BPM because the interval check fails. The filter still substitutes 1 Hz internally and does not throw.
- There is no reference-device comparison in this repository.

## How to evaluate a future algorithm change

Keep the synthetic regression suite. Add or replace cases instead of widening the one-sample tolerance to hide a regression.

When a change can affect real recordings, also report:

- Physical iPhone measurements from [DEVICE_TESTING.md](DEVICE_TESTING.md).
- A reference heart-rate device when one is available.
- Mean absolute BPM error, bias, and how often no BPM is returned.
- Quality labels on the same recordings.
- The heart-rate range and the motion or poor-signal cases that were tried.

Do not publish private recordings in this repository. Do not describe the result as clinically accurate or certified unless a separate document contains the evidence.
