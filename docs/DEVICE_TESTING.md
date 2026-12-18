# Physical iPhone testing

Simulator tests do not replace this checklist. Leave [issue 4](https://github.com/m-taleshi/ClimbPulse/issues/4) open until a person with an iPhone has completed it.

Do not commit the recording, a screen capture that shows personal profile data, or the raw PPG file. Keep those locally and write a short summary on the issue.

## Record

| Field | Value |
| --- | --- |
| Device model | |
| iOS version | |
| App version | |
| Build number | |
| Git commit | |
| Date | |
| Tester | |

## Checklist

Mark each row Pass, Fail, or Not run. Add a note for a failure and open a bug.

| Check | Result | Note |
| --- | --- | --- |
| Camera permission granted | | |
| Camera permission denied, then the in-app alert | | |
| Camera session starts | | |
| Camera interruption and recovery | | |
| Flashlight turns on for the measurement | | |
| Flashlight turns off when the measurement ends or is cancelled | | |
| Fingertip covers the rear camera and flash | | |
| Light finger pressure | | |
| Firm finger pressure | | |
| Motion while recording | | |
| Dim ambient light | | |
| Bright ambient light | | |
| Signal remains stable while the finger stays still | | |
| Measurement can be cancelled | | |
| A full measurement completes | | |
| A BPM is shown | | |
| A signal-quality label is shown | | |
| The waveform is visible during and after the measurement | | |
| The measurement appears in History after it is saved | | |
| The result can be shared as text | | |
| Backgrounding and foregrounding during a measurement | | |
| Repeated measurements do not show an obvious thermal problem | | |
| Another supported iPhone model, if one is available | | |
| Another supported iOS version, if one is available | | |

## Known limits before this checklist is run

- No physical result is recorded in this repository yet.
- Automated tests use synthetic series and interface labels only.
- The app has not been compared with a reference heart-rate device in this repository.
