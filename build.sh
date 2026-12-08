#!/bin/zsh
# Builds Retab.app next to this script. Needs only the Xcode Command Line Tools (clang).
set -euo pipefail
cd "$(dirname "$0")"
APP="${RETAB_APP:-Retab.app}"   # tools/make_dmg.sh builds its copy elsewhere, away from the one in use
VERSION="$(cat VERSION)"   # the one place the version lives
# A build made here for trying things out is another app to macOS than the one people download. With
# one identifier for both, the Accessibility permission given to this build stands in the way of the
# downloaded one on the same Mac: it shows as switched on in System Settings and does not count.
BUNDLE_ID="app.retab.mac"
[[ -z "${RETAB_SIGN_IDENTITY:-}" ]] && BUNDLE_ID="app.retab.mac.dev"
rm -rf "$APP"   # start clean, so nothing from an older build rides along
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
clang -fobjc-arc -O2 -Wall -mmacosx-version-min=14.0 \
  -F/System/Library/PrivateFrameworks \
  -framework Cocoa -framework Carbon -framework ApplicationServices -framework ServiceManagement -framework QuartzCore -framework SkyLight \
  Sources/main.m -o "$APP/Contents/MacOS/Retab"
if [[ -f Resources/AppIcon.icns ]]; then cp Resources/AppIcon.icns "$APP/Contents/Resources/"; fi
cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Retab</string>
  <key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
  <key>CFBundleExecutable</key><string>Retab</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
</dict>
</plist>
EOF
# Signed with the local "Retab Dev" certificate when this Mac has one (tools/make_cert.sh makes it):
# macOS then sees every rebuild as the same app, and its permissions stay. Without the certificate
# the signature is ad-hoc — enough to run, but permissions have to be granted again after each build.
#
# RETAB_SIGN_IDENTITY names another certificate; tools/make_dmg.sh passes an Apple "Developer ID
# Application" one, and the app is then signed for distribution: hardened runtime and a secure timestamp.
KEYCHAIN="$HOME/Library/Keychains/retab-dev.keychain-db"
if [[ -n "${RETAB_SIGN_IDENTITY:-}" ]]; then
  STAMP=(--timestamp)
  [[ "$RETAB_SIGN_IDENTITY" == "-" ]] && STAMP=()   # "-" rehearses the hardened build without a certificate
  codesign --force --sign "$RETAB_SIGN_IDENTITY" --options runtime "${STAMP[@]}" --identifier "$BUNDLE_ID" "$APP"
  codesign --verify --deep --strict "$APP"
elif [[ -f "$KEYCHAIN" ]]; then
  security unlock-keychain -p retab-dev "$KEYCHAIN"   # it is locked again after a restart
  codesign --force --sign "Retab Dev" --keychain "$KEYCHAIN" --identifier "$BUNDLE_ID" "$APP"
  codesign --verify "$APP"
else
  codesign --force --sign - --identifier "$BUNDLE_ID" "$APP"
fi
echo "Built $APP"
