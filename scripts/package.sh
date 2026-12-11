#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
MODE="${1:-preview}"
if [[ "$MODE" != preview && "$MODE" != candidate ]]; then
  echo 'Usage: bash scripts/package.sh [preview|candidate]' >&2; exit 2
fi
APP="$PWD/build/RDR2 ToD.app"
[[ -d "$APP" ]] || { echo 'Build the app first.' >&2; exit 1; }
codesign --verify --deep --strict "$APP"
VERSION=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Contents/Info.plist")
if [[ "$MODE" == candidate ]]; then
  SIGNATURE=$(codesign -dv --verbose=2 "$APP" 2>&1)
  [[ "$SIGNATURE" == *'Authority=Developer ID Application:'* ]] || { echo 'A release candidate needs Developer ID signing.' >&2; exit 1; }
  xcrun stapler validate "$APP"
fi
mkdir -p dist build
STAGING=$(mktemp -d "$PWD/build/dmg.XXXXXX")
trap 'rm -rf "$STAGING"' EXIT
ditto "$APP" "$STAGING/RDR2 ToD.app"
ln -s /Applications "$STAGING/Applications"
cp docs/MACOS.md "$STAGING/macOS Installation.md"
cat > "$STAGING/Install.txt" <<'INSTALL'
RDR2 ToD — Time of Day

Requires macOS 14 or later. Universal app for Apple Silicon and Intel.

1. Drag RDR2 ToD.app to Applications. If replacing an older version, quit it first.
2. Eject this disk image.
3. Open RDR2 ToD from Applications.

If macOS blocks this preview, see macOS Installation.md on this disk for the
per-app Open Anyway steps and links to Apple's official guidance.

The clock appears on the desktop and in the menu bar as “ToD”.
Click the time to expand or collapse. Drag Current In Game Time to move it.
The expanded view offers Keep on Top, settings, and Match my game.
Launch at Login is optional and can be enabled from the settings menu.
Use the ToD menu to quit or restore a hidden clock.

This is a live desktop companion app, not an entry in the macOS widget gallery.
It estimates Red Dead Online free-roam time. It does not read the game or
connect to Rockstar. Missions or desynchronized sessions may differ.

All settings stay on your Mac. No account, telemetry, or network access is
used for clock operation. Opening Community Map in About opens a website.

To uninstall: turn off Launch at Login, quit the app, then move it to Trash.
Preferences remain so reinstalling can restore your settings.

Independent companion app; not affiliated with Rockstar Games.
INSTALL
if [[ "$MODE" == preview ]]; then
  cat > "$STAGING/PREVIEW — NOT NOTARIZED.txt" <<'NOTICE'
This is a development preview, locally signed without an Apple Developer ID.
It is not a finished public release and has not been notarized by Apple.
Downloaded copies may be blocked by Gatekeeper. If you trust the download
and choose to run it, see macOS Installation.md for the per-app Open Anyway
procedure. Apple's official guidance: https://support.apple.com/en-us/102445
The Chrome app is also available:
https://dbrum.github.io/rdr2nightclock/
Or build the native app locally for development.
NOTICE
fi
DMG="$PWD/dist/RDR2-ToD-$VERSION-universal-$MODE.dmg"
hdiutil create -volname 'RDR2 ToD' -srcfolder "$STAGING" -ov -format UDZO "$DMG"
hdiutil verify "$DMG"
(cd dist && shasum -a 256 "$(basename "$DMG")" > "$(basename "$DMG").sha256")
echo "$DMG"
