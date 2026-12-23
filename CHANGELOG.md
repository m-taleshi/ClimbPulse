# Changelog

ClimbPulse uses semantic versions. The app remains 1.0 (build 1) until the owner approves a release.

## [Unreleased]

### Added

- Before & After: a guided test for any activity. It measures, keeps the time of the activity, measures again, and shows both heart rates side by side. The barometer adds the height of a climb. Effort and a note are optional. [Issue 42](https://github.com/m-taleshi/ClimbPulse/issues/42).
- Every measurement can have a label and a note, and any two can be compared. [Issue 22](https://github.com/m-taleshi/ClimbPulse/issues/22).
- A Compare tab with all tests over time, filters in History, and a CSV export that only you start.
- A recording that is too noisy to count the beats is read with the method of our stair-test research. The result is shown only when the signal repeats like a pulse, with the label Noisy. The app also reads the red light now, not only the green, and no longer shows half the heart rate when it can count only every second beat. Apart from that, a recording of 30 seconds that is labelled Good keeps its heart rate. In a longer one, a single noisy stretch can be read this way and the label can still be Good. [Issue 53](https://github.com/m-taleshi/ClimbPulse/issues/53).
- The page of a measurement shows the whole recording: the heart rate with five to eight time marks, and the pulse in rows of ten seconds. Share Report makes a PDF of it, or of a test, on one page. [Issue 58](https://github.com/m-taleshi/ClimbPulse/issues/58).
- Compare shows the heart rate from beat to beat before and after, as two violin plots, and, with a birth month in the profile, tells in words how hard the activity was for the heart. The words are a rough estimate from the heart rates and the age. [Issue 58](https://github.com/m-taleshi/ClimbPulse/issues/58).
- A recording takes 30 seconds, or 1, 2, or 3 minutes. The timer on the Measure tab changes it. Longer recordings are read in stretches of about 30 seconds, because the heart slows down after an activity, and Compare uses their first 30 seconds. It says so when these could not be read. [Issue 59](https://github.com/m-taleshi/ClimbPulse/issues/59).
- How It Works explains the method, its limits, and where the data stays.
- The README, the website, and How It Works name the original app, Porrastesti of the University of Jyväskylä, and say that ClimbPulse is a separate version. [Issue 60](https://github.com/m-taleshi/ClimbPulse/issues/60).
- Shared Xcode scheme, unit tests, and simulator UI tests.
- GitHub Actions build and secret scan.
- Issue forms, pull request template, and development docs.

### Fixed

- `MeasurementStore`, `APIClient`, `PreviewView`, and the recording classes use a nonisolated deinit. An isolated deinit aborted in `swift_task_deinitOnExecutor` on the iOS 26.1 simulator, and `MeasurementStore` did the same on the iOS 26.2 simulator in CI. `PPGProcessor` is now a struct, which has no deinit. [Issue 16](https://github.com/m-taleshi/ClimbPulse/issues/16).
- The torch stays on for the whole recording. Attaching the live preview to the running session switched it off within half a second, so recordings ran without illumination. The preview now attaches once, and the torch is switched back on if the camera turns it off.
- The flash no longer goes off for about a second when the measurement starts. The live preview stays attached and is only covered. [Issue 54](https://github.com/m-taleshi/ClimbPulse/issues/54).
- Titles, buttons, and the tab bar follow when the phone switches between light and dark while the app is open. On iOS 26 they kept the colors from before the switch, so Before & After could not be read. This also works with Reduce Transparency, and a title stays readable when something dark scrolls behind it. [Issue 64](https://github.com/m-taleshi/ClimbPulse/issues/64), [issue 66](https://github.com/m-taleshi/ClimbPulse/issues/66).
- Recordings run at 30 fps. The frame-rate setting was applied before the camera input was added to the session, which resets it, so an iPhone 14 Pro recorded at 24 fps. Exposure and white balance now lock when the pulse is found, instead of at the camera's default before the session started.
- Save Result saves the measurement and closes the screen in one tap. It stays visible while the page scrolls. The Done button is gone, and leaving without saving is a Discard that asks first. [Issue 31](https://github.com/m-taleshi/ClimbPulse/issues/31).
- Saved measurements are protected. One damaged entry no longer hides the others, an unreadable file is copied before the next save instead of overwritten, a failed save says so and keeps the result on screen, and Clear All asks first. [Issue 32](https://github.com/m-taleshi/ClimbPulse/issues/32).
- The heart rate is right for synthetic pulses at every rate from 45 to 190 BPM. It was up to 10 BPM off, because beats were counted in whole frames, decimals were cut off, timestamps were ignored, and the broad side of the pulse was used instead of the beat. The saved value is the mean over the whole recording, not the last 10 seconds. [Issue 33](https://github.com/m-taleshi/ClimbPulse/issues/33), [issue 6](https://github.com/m-taleshi/ClimbPulse/issues/6).
- No finger, no heart rate. The app checks that a fingertip covers the camera, and the signal has to repeat like a pulse. Without one, the recording ends after 45 seconds with an explanation. It used to end with a heart rate from noise. [Issue 34](https://github.com/m-taleshi/ClimbPulse/issues/34).
- Every recording ends in a result, a message that says what to do, or a cancel, and the flash is off afterwards. A phone without camera access, an interruption, or a camera error used to close the screen without a word or leave it waiting. [Issue 36](https://github.com/m-taleshi/ClimbPulse/issues/36).
- The countdown measures exactly the chosen time and starts over when the finger is lifted.
- The saved waveform keeps every beat up to 200 BPM, beats point up, and its time axis shows the real length of the recording. [Issue 35](https://github.com/m-taleshi/ClimbPulse/issues/35).
- Cancelling a recording discards it. The cancel button used the normal stop path, which still built a measurement and opened the results screen.

### Changed

- A new design around the staircase of the app icon, in light and dark, with Liquid Glass on iOS 26. Text follows the text size setting, and the start button can be reached on every screen size. [Issue 37](https://github.com/m-taleshi/ClimbPulse/issues/37).
- The profile shows a birth month only after one was entered. [Issue 38](https://github.com/m-taleshi/ClimbPulse/issues/38).
- The project-level deployment target is iOS 18.5, like the app. [Issue 2](https://github.com/m-taleshi/ClimbPulse/issues/2).
- Contributions go through short-lived branches and pull requests to `main`. The `dev` branch and the Cursor-specific rule are retired; `AGENTS.md` applies to every tool. Issue forms are reduced to a bug report and an improvement form.
- The license file is plain MIT text, so GitHub recognises it.
- Test storage and UI-test launches can use a temporary directory. Normal launches still use the app documents directory.
- The placeholder API request is built by `makeUploadRequest`. The upload path still does not contact a server.
- UI-test fixtures and the isolated-storage launch path are compiled only into Debug builds.
- The app asks for the camera when the first recording starts, not at launch.
- `CameraManager` is split into `PulseCamera` (hardware), `PulseRecorder` (rules, tested without a camera), and `RecordingSession`.
- On GitHub, a pull request that changes the app builds it and runs the core unit tests, without a simulator. Other pull requests finish on Linux. The full suite, with the UI tests, runs on a Mac with `scripts/test.sh`. [Issue 30](https://github.com/m-taleshi/ClimbPulse/issues/30).
- Dependabot only raises security alerts and opens no pull requests. The GitHub Actions used by the workflows stay pinned to commit SHAs and are updated by hand.

## [1.0] - unreleased

The current marketing version in the Xcode project. No GitHub Release has been published.
