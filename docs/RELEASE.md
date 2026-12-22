# Releases

The app version stays `1.0` and the build number stays `1` until the owner approves a release. Routine pull requests do not create a GitHub Release or a git tag.

## Version numbers

- `MARKETING_VERSION` is the semantic version: major for a breaking change, minor for a compatible feature, patch for a fix.
- `CURRENT_PROJECT_VERSION` is the build number. Increase it for every App Store Connect upload. Do not reuse a build number.

## When the owner approves a release

Releases are cut from `main`.

1. Confirm the issues planned for the release are closed, including any physical-device checks.
2. Run `scripts/test.sh` on `main`, and start the CI workflow on `main` by hand (Actions, CI, Run workflow). Both must pass.
3. In a pull request, update the version, the build number, and `CHANGELOG.md`.
4. After that pull request is merged, tag the merge commit `vX.Y.Z` and create a GitHub Release from the changelog.
5. Archive or upload a build only if that distribution path has been authorized.

## TestFlight

Not configured. The repository has a bundle id and an Apple team id in the Xcode project. It does not contain:

- an App Store Connect API key
- a distribution certificate
- a provisioning profile
- an App Store Connect app record that this repository can verify

No workflow uploads a build. [Issue 5](https://github.com/m-taleshi/ClimbPulse/issues/5) is closed until internal distribution is planned.

If the owner later adds credentials and allows internal distribution, the workflow should be `workflow_dispatch` only and should not submit the build for App Store review. Do not create it before the credentials exist: a disabled workflow that looks like it uploads would be misleading.

Needed then, and not present now:

1. An Apple Developer Program membership.
2. An App Store Connect app for `jyu.ClimbPulse`.
3. An App Store Connect API key stored as GitHub Actions secrets, not in Git.
4. A manual workflow that archives a tagged release commit and uploads it for internal testing.
5. One upload verified by the owner before the workflow is treated as working.
