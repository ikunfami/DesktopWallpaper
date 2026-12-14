#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

swift build -c release
BIN_PATH="$(swift build -c release --show-bin-path)"
APP="$ROOT/DesktopWallpaper.app"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_PATH/DesktopWallpaper" "$APP/Contents/MacOS/DesktopWallpaper"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
cp "$ROOT/Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
chmod +x "$APP/Contents/MacOS/DesktopWallpaper"
codesign --force --sign - "$APP"

printf '%s\n' "$APP"
