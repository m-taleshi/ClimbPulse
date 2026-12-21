# Changelog

ClimbPulse uses semantic versions. The app remains 1.0 (build 1) until the owner approves a release.

## [Unreleased]

### Added

- Shared Xcode scheme, unit tests, and simulator UI tests.
- GitHub Actions build and secret scan.
- Issue forms, pull request template, and development docs.

### Fixed

- `MeasurementStore`, `CameraManager`, `RecordingState`, `APIClient`, and `PreviewView` use a nonisolated deinit. An isolated deinit aborted in `swift_task_deinitOnExecutor` on the iOS 26.1 simulator, and `MeasurementStore` did the same on the iOS 26.2 simulator in CI. `PPGProcessor` is unchanged. [Issue 16](https://github.com/m-taleshi/ClimbPulse/issues/16).

### Changed

- Contributions go through short-lived branches and pull requests to `main`. The `dev` branch and the Cursor-specific rule are retired; `AGENTS.md` applies to every tool. Issue forms are reduced to a bug report and an improvement form.
- The license file is plain MIT text, so GitHub recognises it.
- Test storage and UI-test launches can use a temporary directory. Normal launches still use the app documents directory.
- The placeholder API request is built by `makeUploadRequest`. The upload path still does not contact a server.
- UI-test fixtures and the isolated-storage launch path are compiled only into Debug builds.
- The record screen requests camera permission during hosted unit tests.
- CI builds for testing, then tests the newest matching iPhone simulator without waiting for boot before the compile. Actions are pinned to commit SHAs.

## [1.0] - unreleased

The current marketing version in the Xcode project. No GitHub Release has been published.
