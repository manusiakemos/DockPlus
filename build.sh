#!/bin/bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT="$PROJECT_DIR/DockPlus.xcodeproj"
SCHEME="DockPlus"
BUILD_DIR="$PROJECT_DIR/build"
APP_NAME="DockPlus"
DMG_NAME="$APP_NAME.dmg"
DMG_PATH="$PROJECT_DIR/$DMG_NAME"

echo "==> Cleaning previous build..."
rm -rf "$BUILD_DIR"
rm -f "$DMG_PATH"

echo "==> Building $APP_NAME (Release)..."
xcodebuild \
    -project "$PROJECT" \
    -scheme "$SCHEME" \
    -configuration Release \
    -destination 'platform=macOS' \
    -derivedDataPath "$BUILD_DIR" \
    build 2>&1 | tail -5

APP_PATH="$BUILD_DIR/Build/Products/Release/$APP_NAME.app"

if [ ! -d "$APP_PATH" ]; then
    echo "ERROR: Build failed - $APP_NAME.app not found"
    exit 1
fi

echo "==> Creating DMG..."
STAGING=$(mktemp -d)
cp -R "$APP_PATH" "$STAGING/"
ln -s /Applications "$STAGING/Applications"

hdiutil create \
    -volname "$APP_NAME" \
    -srcfolder "$STAGING" \
    -ov \
    -format UDZO \
    "$DMG_PATH" 2>&1 | tail -1

rm -rf "$STAGING"

echo "==> Cleaning build artifacts..."
rm -rf "$BUILD_DIR"

echo ""
echo "Done! DMG created at: $DMG_PATH"
echo "Size: $(du -h "$DMG_PATH" | cut -f1)"
