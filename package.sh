#!/bin/bash
# Builds the shareable release in dist/:
#   Cursor-Blip.dmg   drag-to-Applications disk image
#   Cursor-Blip.zip   the app, zipped (used by install.sh)
#
# - Universal binary (Apple Silicon + Intel) when the SDK allows it.
# - Signed with a "Developer ID Application" certificate when one is in your keychain (otherwise ad-hoc).
# - Notarized and stapled when a notarytool keychain profile exists (default name: cursorblip-notary).
#   Create it once with:
#     xcrun notarytool store-credentials "cursorblip-notary" --apple-id YOU@EXAMPLE.COM --team-id YOURTEAMID
set -euo pipefail
cd "$(dirname "$0")"

NAME="Cursor Blip"
OUT="dist"
STAGE="$OUT/stage"
PROFILE="${NOTARY_PROFILE:-cursorblip-notary}"
VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" Info.plist)

rm -rf "$OUT"
mkdir -p "$OUT"

DEVID=$(security find-identity -v -p codesigning | grep -m1 "Developer ID Application" | sed -E 's/.*"(.*)"/\1/' || true)
if [ -n "$DEVID" ]; then
  echo "Signing with: $DEVID"
  export SIGN_IDENTITY="$DEVID"
  export CODESIGN_FLAGS="--options runtime --timestamp"
else
  echo "No Developer ID certificate found: signing ad-hoc (friends will need to approve the first launch)."
  export SIGN_IDENTITY="-"
fi

export BUILD_DIR="$STAGE"
if ARCHS="arm64 x86_64" bash build.sh; then
  echo "Built universal app."
else
  echo "Universal build failed; building for this Mac only."
  bash build.sh
fi
APP="$STAGE/$NAME.app"
codesign --verify --deep --strict --verbose=2 "$APP"

NOTARIZE=0
if [ -n "$DEVID" ] && xcrun notarytool history --keychain-profile "$PROFILE" >/dev/null 2>&1; then
  NOTARIZE=1
fi

if [ "$NOTARIZE" = 1 ]; then
  echo "Notarizing the app (usually 1-5 minutes) ..."
  ditto -c -k --keepParent "$APP" "$OUT/notarize.zip"
  xcrun notarytool submit "$OUT/notarize.zip" --keychain-profile "$PROFILE" --wait
  xcrun stapler staple "$APP"
  rm -f "$OUT/notarize.zip"
else
  echo "Skipping notarization (no Developer ID certificate or no '$PROFILE' credentials)."
fi

ditto -c -k --keepParent "$APP" "$OUT/Cursor-Blip.zip"

# Disk image: the app, an Applications shortcut and a short read-me.
DMGDIR="$OUT/dmg"
mkdir -p "$DMGDIR"
ditto "$APP" "$DMGDIR/$NAME.app"
ln -s /Applications "$DMGDIR/Applications"
cp "Distribution/READ ME FIRST.txt" "$DMGDIR/READ ME FIRST.txt"
hdiutil create -volname "$NAME" -srcfolder "$DMGDIR" -ov -format UDZO "$OUT/Cursor-Blip.dmg" >/dev/null
rm -rf "$DMGDIR"

if [ -n "$DEVID" ]; then
  codesign --force --sign "$DEVID" --timestamp "$OUT/Cursor-Blip.dmg"
  if [ "$NOTARIZE" = 1 ]; then
    xcrun notarytool submit "$OUT/Cursor-Blip.dmg" --keychain-profile "$PROFILE" --wait
    xcrun stapler staple "$OUT/Cursor-Blip.dmg"
  fi
fi

rm -rf "$STAGE"
echo
echo "Version $VERSION"
echo "Signed with Developer ID: $([ -n "$DEVID" ] && echo yes || echo no)   Notarized: $([ "$NOTARIZE" = 1 ] && echo yes || echo no)"
ls -lh "$OUT"
