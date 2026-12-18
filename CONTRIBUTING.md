# Contributing to ClimbPulse

Work is issue-driven. `main` is the stable branch. `dev` is the integration branch.

## Start from an issue

1. Search open issues.
2. Use an existing issue or open one with the repository form.
3. Add labels and a milestone when they apply.
4. Branch from the latest `dev`:

```bash
git checkout dev
git pull
git checkout -b feature/12-short-description
```

Branch prefixes:

| Prefix | Use |
| --- | --- |
| `feature/` | New behavior |
| `fix/` | A defect |
| `refactor/` | Internal change with the same behavior |
| `docs/` | Documentation |
| `test/` | Tests only |
| `chore/` | Tooling and maintenance |
| `hotfix/` | Urgent fix for a release |

## Implementation

- Follow the layout in `docs/ARCHITECTURE.md`.
- Do not add a dependency unless the issue says so.
- Do not change the bundle id or signing without approval.
- PPG changes need synthetic regression results and, when they can affect a real recording, a physical-device note.
- Storage tests must use a temporary directory.

## Checks

Run the tests that cover the change before opening the pull request. Simulator success is not a physical iPhone result.

The pull request targets `dev`. GitHub Actions runs `build-and-test` and the security scan. Do not ignore a failure.

Prefer squash merge. Delete the topic branch after it merges.

## Closing the issue

Merging into `dev` does not close the issue, because `main` is the default branch. After the acceptance criteria are met, comment on the issue and close it. Leave device-validation issues open until a person has run them on an iPhone.

A pull request into `main` is a release. It needs the repository owner's explicit approval.

## Reports

Use the bug form. Include the iPhone model, iOS version, and app version. Do not attach raw PPG recordings or personal measurements.
