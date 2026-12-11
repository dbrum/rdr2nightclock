#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
STAGING=$(mktemp -d "$PWD/build/staging.XXXXXX")
trap 'rm -rf "$STAGING"' EXIT
APP="$STAGING/RDR2 ToD.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
for ARCH in arm64 x86_64; do
  xcrun swiftc -swift-version 5 -O -target "$ARCH-apple-macosx14.0" \
    Sources/GameClock.swift Sources/ClockView.swift Sources/App.swift \
    -o "$STAGING/RDR2ToD-$ARCH" -framework AppKit -framework SwiftUI -framework ServiceManagement
done
xcrun lipo -create "$STAGING/RDR2ToD-arm64" "$STAGING/RDR2ToD-x86_64" -output "$APP/Contents/MacOS/RDR2ToD"
xcrun swift scripts/make-icon.swift "$STAGING/AppIcon.iconset"
iconutil -c icns "$STAGING/AppIcon.iconset" -o "$APP/Contents/Resources/AppIcon.icns"
cp "$STAGING/AppIcon.iconset/icon_512x512@2x.png" build/app-icon.png
cp Info.plist "$APP/Contents/Info.plist"
if [[ -n "${RDR2_SIGN_IDENTITY:-}" ]]; then
  codesign --force --options runtime --timestamp --sign "$RDR2_SIGN_IDENTITY" "$APP"
else
  codesign --force --options runtime --sign - "$APP"
fi
codesign --verify --deep --strict "$APP"
# Replace only this script's generated bundle; avoid stale sealed resources.
if [[ -d "build/RDR2 ToD.app" ]]; then rm -rf "build/RDR2 ToD.app"; fi
mv "$APP" build/
echo "$PWD/build/RDR2 ToD.app"
