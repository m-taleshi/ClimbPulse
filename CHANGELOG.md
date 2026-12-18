# Changelog

ClimbPulse uses semantic versions. The app remains 1.0 (build 1) until the owner approves a release.

## [Unreleased]

### Added

- Shared Xcode scheme, unit tests, and simulator UI tests.
- GitHub Actions build and secret scan.
- Issue forms, pull request template, and development docs.
- Issue-driven branch workflow on `dev`.

### Changed

- Test storage and UI-test launches can use a temporary directory. Normal launches still use the app documents directory.
- The placeholder API request is built by `makeUploadRequest`. The upload path still does not contact a server.

## [1.0] - unreleased

The current marketing version in the Xcode project. No GitHub Release has been published.
