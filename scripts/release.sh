#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
: "${RDR2_SIGN_IDENTITY:?Set RDR2_SIGN_IDENTITY to your Developer ID Application certificate name}"
: "${RDR2_NOTARY_PROFILE:?Set RDR2_NOTARY_PROFILE to a notarytool Keychain profile name}"
[[ "$RDR2_SIGN_IDENTITY" == 'Developer ID Application:'* ]] || { echo 'Use a Developer ID Application certificate.' >&2; exit 1; }
export RDR2_SIGN_IDENTITY
bash scripts/test.sh
bash scripts/build.sh
APP="$PWD/build/RDR2 ToD.app"
VERSION=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Contents/Info.plist")
ZIP="$PWD/build/RDR2-ToD-notarization.zip"
ditto -c -k --keepParent "$APP" "$ZIP"
xcrun notarytool submit "$ZIP" --keychain-profile "$RDR2_NOTARY_PROFILE" --wait --output-format json > build/notarization-app.json
python3 -c 'import json; r=json.load(open("build/notarization-app.json")); print("App notarization:",r.get("status")); assert r.get("status")=="Accepted", "App notarization failed; inspect the submission log"'
xcrun stapler staple "$APP"
xcrun stapler validate "$APP"
spctl --assess --type execute --verbose "$APP"
bash scripts/package.sh candidate
DMG="$PWD/dist/RDR2-ToD-$VERSION-universal-candidate.dmg"
codesign --force --timestamp --sign "$RDR2_SIGN_IDENTITY" "$DMG"
xcrun notarytool submit "$DMG" --keychain-profile "$RDR2_NOTARY_PROFILE" --wait --output-format json > build/notarization-dmg.json
python3 -c 'import json; r=json.load(open("build/notarization-dmg.json")); print("DMG notarization:",r.get("status")); assert r.get("status")=="Accepted", "DMG notarization failed; inspect the submission log"'
xcrun stapler staple "$DMG"
xcrun stapler validate "$DMG"
spctl --assess --type open --context context:primary-signature --verbose "$DMG"
FINAL="$PWD/dist/RDR2-ToD-$VERSION-universal.dmg"
mv "$DMG" "$FINAL"
rm -f "$DMG.sha256"
(cd dist && shasum -a 256 "$(basename "$FINAL")" > "$(basename "$FINAL").sha256")
echo "Ready to distribute: $FINAL"
