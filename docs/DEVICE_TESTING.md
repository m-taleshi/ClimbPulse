# Physical iPhone testing

Simulator tests do not replace this checklist. Leave [issue 4](https://github.com/m-taleshi/ClimbPulse/issues/4) open until a person with an iPhone has completed it.

Do not commit the recording, a screen capture that shows personal profile data, or the raw PPG file. Keep those locally and write a short summary on the issue.

## Placing the finger

<<<<<<< HEAD
Rest the pad of the index finger lightly on the main (wide) rear camera and the flash. On iPhones with several rear lenses, the live preview inside the heart turns evenly red when the right lens is covered. Pressing hard squeezes blood out of the fingertip and flattens the signal. The 30-second countdown starts only after a pulse is found, which takes at least 4 seconds. It starts over when the finger is lifted.
=======
Rest the pad of the index finger lightly on the main (wide) rear camera and the flash. On iPhones with several rear lenses, the live preview inside the ring turns evenly red when the right lens is covered. Pressing hard squeezes blood out of the fingertip and flattens the signal. The 30-second countdown starts only after a pulse is found, which takes at least 4 seconds. It starts over when the finger is lifted.
>>>>>>> origin/main

To install a build on a connected iPhone from the command line:

```bash
xcodebuild -project ClimbPulse.xcodeproj -scheme ClimbPulse -configuration Release \
  -destination 'platform=iOS,name=<your iPhone>' -allowProvisioningUpdates build
xcrun devicectl device install app --device '<your iPhone>' \
  ~/Library/Developer/Xcode/DerivedData/ClimbPulse-*/Build/Products/Release-iphoneos/ClimbPulse.app
```

After a fresh install, iOS may ask you to trust the developer certificate in Settings, General, VPN & Device Management.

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
<<<<<<< HEAD
| Camera permission denied: Measure Once explains it and opens Settings | | |
=======
| Camera permission denied: Start Measurement explains it and opens Settings | | |
>>>>>>> origin/main
| Camera session starts | | |
| An interruption ends the recording with a message, and Try Again works | | |
| No finger for 45 seconds ends with a message, and the flashlight turns off | | |
| Lifting the finger during the countdown starts over | | |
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
| Before & After: the whole test, on stairs | | |
| Motion access is asked for before the activity, and the test works without it | | |
| The meters climbed are close to the real height of the stairs | | |
| The clock is right after the phone was locked during the activity | | |
| The clock is still running after the app was closed during the activity | | |
| The After finds a pulse with a fast heart and heavy breathing | | |
| Compare shows the test | | |
| Backgrounding and foregrounding during a measurement | | |
| Repeated measurements do not show an obvious thermal problem | | |
| Another supported iPhone model, if one is available | | |
| Another supported iOS version, if one is available | | |

## Known limits

- One partial run, on an iPhone 14 Pro with iOS 27.2.1, is summarised on [issue 4](https://github.com/m-taleshi/ClimbPulse/issues/4). Pressure, motion, lighting, interruptions, and other devices are still open.
- Automated tests use synthetic series and interface labels only.
- The app has not been compared with a reference heart-rate device in this repository.
