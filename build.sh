#!/bin/bash
# Builds Cursor Blip.app from Sources/*.swift using the Swift tools already on this Mac.
#
# Usage: bash build.sh              build for this Mac        -> build/Cursor Blip.app
#        bash build.sh --install    also copy to ~/Applications, replacing the old copy
#
# Optional environment variables:
#   ARCHS="arm64 x86_64"   build a universal app (works on Apple Silicon and Intel Macs)
#   BUILD_DIR=dist/stage   where to put the build (default: build)
#   SIGN_IDENTITY="-"      "-" signs ad-hoc (what shared copies use); default is your Apple Development
#                          certificate when one exists, because its identity stays the same from build to
#                          build and macOS then keeps the Accessibility permission.
set -euo pipefail
cd "$(dirname "$0")"

NAME="Cursor Blip"
BUILD_DIR="${BUILD_DIR:-build}"
APP="$BUILD_DIR/$NAME.app"
rm -rf "$BUILD_DIR"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$BUILD_DIR/AppIcon.iconset"

FRAMEWORKS=(-framework Cocoa -framework ApplicationServices -framework Carbon -framework ServiceManagement -framework CoreAudio)

if [ -n "${ARCHS:-}" ]; then
  slices=()
  for arch in $ARCHS; do
    echo "Compiling $arch ..."
    swiftc -O -swift-version 5 -target "$arch-apple-macos13.0" Sources/*.swift \
      -o "$BUILD_DIR/CursorBlip-$arch" "${FRAMEWORKS[@]}"
    slices+=("$BUILD_DIR/CursorBlip-$arch")
  done
  lipo -create "${slices[@]}" -output "$APP/Contents/MacOS/CursorBlip"
  rm -f "${slices[@]}"
else
  swiftc -O -swift-version 5 Sources/*.swift -o "$APP/Contents/MacOS/CursorBlip" "${FRAMEWORKS[@]}"
fi

# App icon: render the 1024px master, then every size macOS wants.
swiftc Tools/make-icon.swift -o "$BUILD_DIR/make-icon"
"$BUILD_DIR/make-icon" "$BUILD_DIR/icon-1024.png"
for s in 16 32 128 256 512; do
  sips -z $s $s "$BUILD_DIR/icon-1024.png" --out "$BUILD_DIR/AppIcon.iconset/icon_${s}x${s}.png" >/dev/null
  sips -z $((s*2)) $((s*2)) "$BUILD_DIR/icon-1024.png" --out "$BUILD_DIR/AppIcon.iconset/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$BUILD_DIR/AppIcon.iconset" -o "$APP/Contents/Resources/AppIcon.icns"
rm -rf "$BUILD_DIR/AppIcon.iconset" "$BUILD_DIR/make-icon" "$BUILD_DIR/icon-1024.png"

cp Info.plist "$APP/Contents/Info.plist"

if [ -z "${SIGN_IDENTITY:-}" ]; then
  SIGN_IDENTITY=$(security find-identity -v -p codesigning | grep -m1 "Apple Development" | sed -E 's/.*"(.*)"/\1/' || true)
  SIGN_IDENTITY=${SIGN_IDENTITY:--}
fi
echo "Signing with: $SIGN_IDENTITY"
codesign --force ${CODESIGN_FLAGS:-} --sign "$SIGN_IDENTITY" --identifier com.isovision.cursorblip "$APP"
echo "Built: $(pwd)/$APP"
lipo -archs "$APP/Contents/MacOS/CursorBlip" | sed 's/^/Architectures: /'

if [ "${1:-}" = "--install" ]; then
  mkdir -p "$HOME/Applications"
  pkill -f "Cursor Blip.app/Contents/MacOS" 2>/dev/null || true
  sleep 1
  rm -rf "$HOME/Applications/$NAME.app"
  ditto "$APP" "$HOME/Applications/$NAME.app"
  echo "Installed: $HOME/Applications/$NAME.app"
fi
