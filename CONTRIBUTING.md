# Contributing

For bugs, include your browser/OS version, whether you used the PWA or native app, expected behavior, and steps to reproduce. Native reports should also include Mac architecture. For clock discrepancies, mention free roam versus a mission and whether session matching was active. Avoid posting credentials or personal account details.

For web changes, run `npm test` with Node.js 20+ and serve the app with `npm run serve`. For native changes, run `bash scripts/test.sh` and `bash scripts/build.sh` on a Mac with Xcode or command line tools.

Keep time calculations in `web/clock.js` and `Sources/GameClock.swift` independent of the UI and consistent across versions. Add regression coverage for formula, rollover, calibration, or boundary changes. For layout changes, check compact and expanded views, both time formats, matched-session status, and narrow browser windows.

The clock must continue to work offline. Check service-worker updates and bump its cache version whenever cached web assets change. Avoid adding analytics or collecting data without a clear product requirement.

Do not commit generated builds, archives, credentials, certificates, private keys, or notarization logs. Signing configuration stays in local Keychain and environment variables. See [web setup](docs/WEB.md) and [the release guide](docs/RELEASING.md).

A build does not establish runtime compatibility on every device. Note the browser, architecture, and OS version you actually tested.
