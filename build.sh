#!/bin/bash
# Builds a universal DockPlus.app and packs it into dist/DockPlus_<version>_universal.dmg.
#
# SIGN_IDENTITY  Code signing identity. Defaults to "-" (ad-hoc), for which macOS forgets the
#                Accessibility permission with every build. With a "Developer ID Application: ..."
#                identity the app is ready for notarization.
set -euo pipefail

cd "$(dirname "$0")"
SIGN_IDENTITY="${SIGN_IDENTITY:--}"
BUILD_DIR="$PWD/build"
DIST_DIR="$PWD/dist"
APP="$BUILD_DIR/Build/Products/Release/DockPlus.app"

rm -rf "$DIST_DIR" "$APP"
mkdir -p "$DIST_DIR"

echo "==> Building DockPlus (Release)"
xcodebuild build -quiet \
    -project DockPlus.xcodeproj \
    -scheme DockPlus \
    -configuration Release \
    -destination 'generic/platform=macOS' \
    -derivedDataPath "$BUILD_DIR" \
    CODE_SIGN_STYLE=Manual \
    CODE_SIGN_IDENTITY=- \
    CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO

options=(--timestamp=none)
case "$SIGN_IDENTITY" in
# Notarization needs the hardened runtime, which other identities cannot use: without a team ID
# it stops the app from loading Sparkle.
"Developer ID Application: "*) options=(--timestamp --options runtime) ;;
esac

if [ "$SIGN_IDENTITY" != "-" ]; then
    echo "==> Signing with $SIGN_IDENTITY"
    # Xcode does not re-sign the helpers inside Sparkle.framework, and notarization
    # requires every one of them to carry our identity. Sign from the inside out.
    sparkle="$APP/Contents/Frameworks/Sparkle.framework"
    sign() { codesign --force "${options[@]}" --sign "$SIGN_IDENTITY" "$@"; }
    sign "$sparkle/Versions/B/XPCServices/Installer.xpc"
    sign --preserve-metadata=entitlements "$sparkle/Versions/B/XPCServices/Downloader.xpc"
    sign "$sparkle/Versions/B/Autoupdate"
    sign "$sparkle/Versions/B/Updater.app"
    sign "$sparkle"
    sign "$APP"
fi

codesign --verify --deep --strict "$APP"
# One architecture per call: Xcode 27's lipo does not accept a list here.
for arch in arm64 x86_64; do
    lipo "$APP/Contents/MacOS/DockPlus" -verify_arch "$arch"
done

version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Contents/Info.plist")
dmg="$DIST_DIR/DockPlus_${version}_universal.dmg"

echo "==> Creating $dmg"
staging=$(mktemp -d)
trap 'rm -rf "$staging"' EXIT
ditto "$APP" "$staging/DockPlus.app"
ln -s /Applications "$staging/Applications"
hdiutil create -quiet -volname DockPlus -srcfolder "$staging" -ov -format UDZO "$dmg"
if [ "$SIGN_IDENTITY" != "-" ]; then
    codesign "${options[@]}" --sign "$SIGN_IDENTITY" "$dmg"
fi

echo "Done: $dmg ($(du -h "$dmg" | cut -f1))"
