# Releases

The app version stays `1.0` and the build number stays `1` until the owner approves a release. Infrastructure work does not create a GitHub Release or a git tag.

## Tracks

| Track | What runs |
| --- | --- |
| Topic branch | Local tests and CI on the pull request |
| `dev` | CI on every push. This is the integrated development build. It is a simulator-verified build, not a TestFlight build |
| TestFlight | Not enabled |
| `main` | Stable code after an owner-approved release pull request |
| App Store | Manual only, after a separate owner decision |

## Version numbers

- `MARKETING_VERSION` is the semantic version: major for a breaking change, minor for a compatible feature, patch for a fix.
- `CURRENT_PROJECT_VERSION` is the build number. Increase it for every future App Store Connect upload. Do not reuse a build number.

## When the owner approves a release

1. Confirm the issues in that release are done, including any required device checks.
2. Confirm CI is green on `dev`.
3. Update the version, build number, and `CHANGELOG.md`.
4. Open a pull request from `dev` to `main`.
5. Wait for the owner's approval. Do not merge it as part of routine development.
6. Merge, tag `vX.Y.Z`, and create a GitHub Release from the changelog.
7. Archive or upload only if that distribution path has been authorized.

## TestFlight

Not configured. The repository has a bundle id and an Apple team id in the Xcode project. It does not contain:

- an App Store Connect API key
- a distribution certificate
- a provisioning profile
- an App Store Connect app record that this repository can verify

No workflow uploads a build. [Issue 5](https://github.com/m-taleshi/ClimbPulse/issues/5) tracks the missing setup.

When the owner later adds credentials and explicitly allows internal distribution, the workflow should be `workflow_dispatch` only. It should not submit the build for App Store review. Do not create that workflow until those credentials exist. A disabled workflow that looks like it uploads would be misleading.

Required later, and not present now:

1. An Apple Developer Program membership paid for by the owner, if they do not already have one.
2. An App Store Connect app for `jyu.ClimbPulse`.
3. An App Store Connect API key stored as GitHub Actions secrets, not in Git.
4. A manual workflow that archives the `dev` or release commit and uploads it for internal testing.
5. One owner-verified upload before the workflow is treated as working.
