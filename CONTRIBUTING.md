# Contributing

For bugs, include your macOS version, Mac architecture, the expected behavior, and steps to reproduce. For clock discrepancies, mention whether you were in free roam or a mission and whether session matching was active. Avoid posting credentials or personal account details.

Before changing code, run:

```sh
bash scripts/test.sh
bash scripts/build.sh
```

Keep time calculations in `Sources/GameClock.swift` independent of the UI. Add regression coverage when changing the clock formula, rollover behavior, calibration, or day/night boundaries. For layout changes, check both compact and expanded views, both time formats, and matched-session status.

The app must continue to work offline. Avoid adding network access or collecting data without a clear product requirement.

Do not commit generated builds, DMGs, credentials, certificates, private keys, or notarization logs. Signing configuration stays in local Keychain and environment variables; see [the release guide](docs/RELEASING.md).

A successful build does not establish runtime compatibility on every Mac. Note which architecture and macOS version you actually tested when submitting a change.
