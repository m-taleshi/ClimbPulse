# ClimbPulse agent instructions

ClimbPulse is a native iOS camera PPG app. These instructions apply to Cursor, Claude Code, and any other coding agent working in this repository.

## Before changing code

1. Run `git status` and inspect the current branch.
2. Read `README.md`, `CONTRIBUTING.md`, and the relevant file under `docs/`.
3. Search open GitHub issues with `gh issue list`.
4. Reuse an issue or create one with acceptance criteria, labels, and a milestone when one applies.
5. Create a branch from `dev`:
   - `feature/<issue>-<description>`
   - `fix/<issue>-<description>`
   - `refactor/<issue>-<description>`
   - `docs/<issue>-<description>`
   - `test/<issue>-<description>`
   - `chore/<issue>-<description>`
   - `hotfix/<issue>-<description>`

Do not start substantial work on `main` or `dev`. Do not commit unrelated local changes.

## While changing code

- Keep the existing SwiftUI structure under `ClimbPulse/`.
- Do not add a package dependency unless the issue requires it.
- Do not change `jyu.ClimbPulse`, the Apple team setting, or signing style without owner approval.
- Do not change the PPG algorithm to make a test pass. Record the failure and open or update an issue.
- Tests that touch storage must use a temporary directory.
- Do not send measurement JSON to a network service.
- Do not commit recordings, participant data, certificates, or provisioning profiles.

## Verification

- Run the unit tests that cover the change.
- Run UI tests when the change affects navigation or visible copy.
- Say which commands passed and which were not run.
- Simulator results are not physical-device results.
- A synthetic BPM test is not clinical validation.

## Pull request

- Open the pull request against `dev`.
- Use the repository template and link the issue.
- Wait for the `build-and-test` and security checks.
- Do not bypass a failed check.
- After a merge into `dev`, update the issue. Close it only when its acceptance criteria are met. A merge into `dev` does not close GitHub issues automatically.

## Owner approval

Stop and ask the owner before:

- merging into `main`
- tagging a release or changing `MARKETING_VERSION`
- uploading to TestFlight or App Store Connect
- force-pushing or rewriting shared history
- changing the bundle identifier, deployment minimum, or repository visibility

Routine implementation on an issue branch can continue without asking again.
