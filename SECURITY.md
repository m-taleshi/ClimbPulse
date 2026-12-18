# Security

ClimbPulse stores measurements on the device. The public repository must not contain credentials, provisioning profiles, private recordings, or participant data.

## Report a vulnerability

Open a private GitHub security advisory if you have access. Otherwise contact the repository owner directly. Do not file a public issue that includes a secret, a recording, or steps that expose someone else's data.

## What not to send

- Apple distribution certificates, private keys, or provisioning profiles.
- API tokens.
- Measurement exports that can identify a person.
- Screenshots that show personal profile fields you do not want public.

## Repository checks

The security workflow rejects tracked `xcuserdata`, `.env`, certificate, and recording paths, and it reports filenames that contain a private-key header. It does not print the matching line.

The placeholder API host is `api.climbpulse.example.com`. The network call is not enabled.
