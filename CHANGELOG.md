# Changelog

ClimbPulse uses semantic versions. The app remains 1.0 (build 1) until the owner approves a release.

## [Unreleased]

### Added

- Shared Xcode scheme, unit tests, and simulator UI tests.
- GitHub Actions build and secret scan.
- Issue forms, pull request template, and development docs.

### Fixed

- `MeasurementStore`, `CameraManager`, `RecordingState`, `APIClient`, and `PreviewView` use a nonisolated deinit. An isolated deinit aborted in `swift_task_deinitOnExecutor` on the iOS 26.1 simulator, and `MeasurementStore` did the same on the iOS 26.2 simulator in CI. `PPGProcessor` is unchanged. [Issue 16](https://github.com/m-taleshi/ClimbPulse/issues/16).
- The torch stays on for the whole recording. Attaching the live preview to the running session switched it off within half a second, so recordings ran without illumination. The preview now attaches once, and the torch is switched back on if the camera turns it off.
- Recordings run at 30 fps. The frame-rate setting was applied before the camera input was added to the session, which resets it, so an iPhone 14 Pro recorded at 24 fps. Exposure and white balance now lock when the pulse is found, instead of at the camera's default before the session started.
- Save Result saves the measurement and closes the screen in one tap. It stays visible while the page scrolls. The Done button is gone, and leaving without saving is a Discard that asks first. [Issue 31](https://github.com/m-taleshi/ClimbPulse/issues/31).
- Saved measurements are protected. One damaged entry no longer hides the others, an unreadable file is copied before the next save instead of overwritten, a failed save says so and keeps the result on screen, and Clear All asks first. [Issue 32](https://github.com/m-taleshi/ClimbPulse/issues/32).
- Cancelling a recording discards it. The cancel button used the normal stop path, which still built a measurement and opened the results screen.

### Changed

- Contributions go through short-lived branches and pull requests to `main`. The `dev` branch and the Cursor-specific rule are retired; `AGENTS.md` applies to every tool. Issue forms are reduced to a bug report and an improvement form.
- The license file is plain MIT text, so GitHub recognises it.
- Test storage and UI-test launches can use a temporary directory. Normal launches still use the app documents directory.
- The placeholder API request is built by `makeUploadRequest`. The upload path still does not contact a server.
- UI-test fixtures and the isolated-storage launch path are compiled only into Debug builds.
- The record screen requests camera permission during hosted unit tests.
- On GitHub, a pull request that changes the app builds it and runs the core unit tests, without a simulator. Other pull requests finish on Linux. The full suite, with the UI tests, runs on a Mac with `scripts/test.sh`. [Issue 30](https://github.com/m-taleshi/ClimbPulse/issues/30).
- Dependabot only raises security alerts and opens no pull requests. The GitHub Actions used by the workflows stay pinned to commit SHAs and are updated by hand.

## [1.0] - unreleased

The current marketing version in the Xcode project. No GitHub Release has been published.
