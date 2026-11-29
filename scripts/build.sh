#!/bin/bash
# Builds a universal KeyboardHop.app and a .dmg into ./dist
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" Resources/Info.plist)
APP="dist/KeyboardHop.app"
rm -rf dist && mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

# Keep build files out of the project: compiling inside synced folders (e.g. Google Drive) can stall.
BUILD="${KEYBOARDHOP_BUILD_DIR:-$HOME/Library/Caches/KeyboardHop-build}"

# Per-arch builds + lipo (works with Command Line Tools only, no full Xcode needed)
swift build -c release --scratch-path "$BUILD" --triple arm64-apple-macosx13.0
swift build -c release --scratch-path "$BUILD" --triple x86_64-apple-macosx13.0
lipo -create \
  "$BUILD/arm64-apple-macosx/release/KeyboardHop" \
  "$BUILD/x86_64-apple-macosx/release/KeyboardHop" \
  -output "$APP/Contents/MacOS/KeyboardHop"
cp Resources/Info.plist "$APP/Contents/Info.plist"
[ -f Resources/AppIcon.icns ] && cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns" || true

codesign --force --sign - "$APP"        # ad-hoc signature (not notarized)

STAGE=$(mktemp -d)
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "KeyboardHop" -srcfolder "$STAGE" -ov -format UDZO "dist/KeyboardHop-$VERSION.dmg" >/dev/null
rm -rf "$STAGE"
echo "Built dist/KeyboardHop.app and dist/KeyboardHop-$VERSION.dmg"
