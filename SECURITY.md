# Security

ClimbPulse stores measurements on the device. The public repository must not contain credentials, provisioning profiles, private recordings, or participant data.

## Report a vulnerability

Use [Report a vulnerability](https://github.com/m-taleshi/ClimbPulse/security/advisories/new) on the Security tab. The report stays private between you and the maintainer until it is resolved. Do not file a public issue that includes a secret, a recording, or steps that expose someone else's data.

## What not to send

- Apple distribution certificates, private keys, or provisioning profiles.
- API tokens.
- Measurement exports that can identify a person.
- Screenshots that show personal profile fields you do not want public.

## Repository checks

The security workflow rejects tracked `xcuserdata`, `.env`, certificate, App Store Connect key, recording, and `measurements.json` paths, and it reports filenames that contain a private-key header. It does not print the matching line.

GitHub secret scanning with push protection and Dependabot alerts are enabled for the repository. Dependabot opens no pull requests; a flagged action is updated by hand.

The placeholder API host is `api.climbpulse.example.com`. The network call is not enabled.
