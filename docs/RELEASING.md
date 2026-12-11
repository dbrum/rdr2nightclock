# Packaging and releases

## Chrome PWA and downloadable web package

The live app is https://dbrum.github.io/rdr2nightclock/. Pushes to `main` run web tests and deploy `web/` through GitHub Pages. PWA installation uses the browser; no native binary is needed.

For a versioned download:

```sh
npm test
bash scripts/package-web.sh
```

Publish the web ZIP and checksum from `dist/` as GitHub Release assets. Keep `package.json`, the service-worker cache version, and native `Info.plist` versions aligned for combined releases. Always bump the worker cache version when cached assets change. See [web setup](WEB.md) for hosting and installation.

## Native preview binary

Build and package a development preview:

```sh
bash scripts/build.sh
bash scripts/package.sh preview
```

The DMG in `dist/` includes the app, an Applications shortcut, installation instructions, and an explicit preview notice. It may be shared only as an explicitly labeled, unnotarized preview. The Chrome PWA is the recommended public install while native signing is pending. See [macOS installation and launch instructions](MACOS.md) for the per-app **Open Anyway** procedure. The package includes this guide as `macOS Installation.md`. Its adjacent SHA-256 file can be checked from the same directory with `shasum -a 256 -c FILE.sha256`.

## Signed native public release

Prerequisites:

- An Apple Developer Program membership.
- A **Developer ID Application** certificate and its private key installed in Keychain.
- A validated notarization credential profile stored in Keychain. Use `xcrun notarytool store-credentials RDR2-ToD` interactively; do not put passwords or API keys in this repository or chat.

After these are configured, set the non-secret certificate and Keychain profile names:

```sh
export RDR2_SIGN_IDENTITY='Developer ID Application: YOUR NAME (TEAMID)'
export RDR2_NOTARY_PROFILE='RDR2-ToD'
bash scripts/release.sh
```

The script builds both architectures, signs with hardened runtime and a secure timestamp, submits the app to Apple, staples and verifies the accepted ticket, packages the DMG, signs/notarizes/staples it, and checks Gatekeeper acceptance. Only a successful run produces the public filename `RDR2-ToD-VERSION-universal.dmg`. The script stops on failed checks. Submission results stay in `build/notarization-app.json` and `build/notarization-dmg.json`.

Publish the final DMG and its checksum together as assets on a GitHub Release after signing and notarization succeed. For future releases, increase `CFBundleShortVersionString` and `CFBundleVersion` before rebuilding.

## Release verification

- Clock math tests cover rate, rollover, day/night boundaries, calibration, parsing, and a reference timestamp.
- Verify signing and architecture with `codesign --verify --deep --strict APP` and `lipo -archs APP/Contents/MacOS/RDR2ToD`.
- Mount the DMG read-only and verify the app, Applications link, and installation text before sharing.
- Test a browser-downloaded, notarized copy on a clean Mac before public release. Intel and older macOS runtime compatibility require real-machine testing; producing both binary slices does not establish that testing.
- Launch at Login is opt-in. Test enabling, disabling, and any pending-approval state on the signed release.
- No automatic updater is included in v1. Users replace the app with the newer download after quitting it.

Apple references: [notarization workflow](https://developer.apple.com/documentation/security/customizing-the-notarization-workflow), [login items](https://developer.apple.com/documentation/servicemanagement/smappservice).
