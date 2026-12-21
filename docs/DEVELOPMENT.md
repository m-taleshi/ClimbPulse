# Development

## Branches

`main` is the only long-lived branch and the GitHub default. Each change gets its own short-lived branch and reaches `main` through a pull request. Pull requests are squash-merged and their branches deleted, so `main` has one commit per change.

## Local setup

1. Install Xcode 26.1 or later.
2. Clone `https://github.com/m-taleshi/ClimbPulse.git`.
3. Create a branch for your change.
4. Open `ClimbPulse.xcodeproj`.
5. To run on your own iPhone, select your own team under Signing & Capabilities. If Xcode reports that the bundle id is taken, use a local one such as `jyu.ClimbPulse.yourname`. Keep both changes out of your pull request.

The app target's deployment target is iOS 18.5. The project-level setting is iOS 26.1. The app target wins, so the effective minimum is 18.5. Aligning the project setting is [issue 2](https://github.com/m-taleshi/ClimbPulse/issues/2). Do not raise the app minimum without approval.

Marketing version is `1.0`. Build number is `1`.

## Simulator command

```bash
xcodebuild \
  -project ClimbPulse.xcodeproj \
  -scheme ClimbPulse \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY= \
  test
```

What CI runs for each kind of change is in [TESTING.md](TESTING.md#continuous-integration).

## Updating GitHub Actions

The workflows pin every action to a commit SHA, with the version in a comment. Nothing updates them automatically. Dependabot alerts flag an action with a known vulnerability.

To update an action, find the commit of the release tag, then replace the SHA and the version comment in a pull request:

```bash
gh api repos/actions/checkout/git/ref/tags/v7.0.1 --jq .object.sha
```

A change to `ci.yml` runs the full iOS job on the pull request.

## Signing

The project uses automatic signing and a development team id. CI turns signing off for the simulator. Do not commit certificates or profiles. TestFlight is not configured. See [RELEASE.md](RELEASE.md).

## Personal Xcode files

`xcuserdata/` is gitignored. If a personal scheme file was committed earlier, remove it from the index only:

```bash
git rm -r --cached ClimbPulse.xcodeproj/xcuserdata
```

That leaves the files on disk.
