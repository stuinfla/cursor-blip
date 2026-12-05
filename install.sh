#!/bin/bash
# Cursor Blip one-line installer:
#   curl -fsSL https://raw.githubusercontent.com/stuinfla/cursor-blip/main/install.sh | bash
# Downloads the latest release, puts it in ~/Applications and opens it. No admin password needed.
set -euo pipefail

URL="https://github.com/stuinfla/cursor-blip/releases/latest/download/Cursor-Blip.zip"
DEST="$HOME/Applications"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

if [ "$(uname)" != "Darwin" ]; then echo "Cursor Blip is for macOS."; exit 1; fi

echo "Downloading Cursor Blip ..."
curl -fsSL "$URL" -o "$TMP/Cursor-Blip.zip"

mkdir -p "$DEST"
pkill -f "Cursor Blip.app/Contents/MacOS" 2>/dev/null || true
sleep 1
rm -rf "$DEST/Cursor Blip.app"
ditto -x -k "$TMP/Cursor-Blip.zip" "$DEST"
xattr -dr com.apple.quarantine "$DEST/Cursor Blip.app" 2>/dev/null || true

echo "Installed to $DEST/Cursor Blip.app"
open "$DEST/Cursor Blip.app"
echo "Cursor Blip is starting. A short welcome window will walk you through the one permission it needs."
