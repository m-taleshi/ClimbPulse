# Collaborating

ClimbPulse is open to collaboration, and anyone interested can take part. Please write first, so that we can agree on what to do and nobody works on the same thing twice.

**Contact:** Mansour Taleshi, [mansour.taleshi@gmail.com](mailto:mansour.taleshi@gmail.com)

Say who you are, what you would like to do, and which iPhone you have if it is about measurements. Good topics are a comparison with a reference heart-rate device, tests on other iPhones, the open method questions in the [issues](https://github.com/m-taleshi/ClimbPulse/issues), and the use of ClimbPulse in a study.

For a bug or an idea you don't need to write. Open an [issue](https://github.com/m-taleshi/ClimbPulse/issues/new/choose).

## Working on the code

Once we have agreed on a change:

1. Fork the repository and create a branch for one topic, for example `fix-history-date`.
2. Make the change. Read [AGENTS.md](AGENTS.md) for the code map and the rules that protect the measurement.
3. Run `scripts/test.sh`. It runs the unit and UI tests on an iPhone simulator. `scripts/test.sh core` runs only the unit tests, in about a minute. A simulator run is not a fingertip recording. If you also tried a physical iPhone, name the model and iOS version.
4. Open a pull request. Say what changed and how you tested it.

Nobody pushes to `main` directly. The maintainer reviews every pull request and is the only one who merges. Pull requests that were not agreed on may be closed. Merged work is credited in [AUTHORS.md](AUTHORS.md).

GitHub Actions checks every pull request. The UI tests run only on your Mac. [docs/TESTING.md](docs/TESTING.md) explains what runs when.

## Changes to the measurement

Keep the synthetic tests passing, or report the new numbers and explain why they moved. Do not change `PPGProcessor` or `PulseReader` only to make a test pass. `StairTestMethod` has to keep the results of the original code, so do not change it here. Describe results as what was measured, not as clinical accuracy. [docs/PPG_VALIDATION.md](docs/PPG_VALIDATION.md) lists what to report.

## Keep out of the repository

- Recordings, measurement exports, participant data, or screenshots of profile fields
- Certificates, provisioning profiles, and keys
- A package dependency
- A network upload of measurement data

## Tools and credit

Use any editor or coding assistant you like. You are the author of what you submit and responsible for it. Do not add co-author trailers for tools or bots. `AUTHORS.md` lists people.

## Citing

If you use ClimbPulse or its code in your work, please cite it as described in the [README](README.md#cite).

## Left to the maintainer

Merging, releases and version numbers, TestFlight, the bundle id `jyu.ClimbPulse`, signing, and the iOS minimum.
