# Status

GitHub Issues are the status list. This page does not keep a second schedule or invent dates.

Open work from the repository setup:

- [Issue 2](https://github.com/m-taleshi/ClimbPulse/issues/2): project deployment target is 26.1 while the app target is 18.5.
- [Issue 3](https://github.com/m-taleshi/ClimbPulse/issues/3): the upload client reports success without a server.
- [Issue 4](https://github.com/m-taleshi/ClimbPulse/issues/4): physical iPhone checklist.
- [Issue 5](https://github.com/m-taleshi/ClimbPulse/issues/5): TestFlight is blocked on Apple credentials and owner approval.
- [Issue 6](https://github.com/m-taleshi/ClimbPulse/issues/6): the BPM estimator ignores sample timestamps.

The GitHub Project named ClimbPulse Development could not be created with the current `gh` token. It needs the `project` scope:

```bash
gh auth refresh -s project,read:project
```

After that, create the project for this repository with statuses Backlog, Ready, In Progress, In Review, Automated Testing, Device Testing, and Done, and add the open issues. Do not copy those statuses into this file as a competing board.
