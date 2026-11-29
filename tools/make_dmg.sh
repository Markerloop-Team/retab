#!/bin/zsh
# Builds dist/Retab-<version>.dmg: the app, ready to drag into Applications, signed with an Apple
# "Developer ID Application" certificate, checked by Apple's notary service and with the ticket stapled,
# so that it opens on any Mac without a warning.
#
#   tools/make_dmg.sh
#
# Needs the certificate in the keychain (another one: RETAB_SIGN_IDENTITY) and the notary credentials
# saved once (another profile name: RETAB_NOTARY_PROFILE):
#
#   xcrun notarytool store-credentials markerloop-notary --apple-id <Apple ID> --team-id <Team ID>
#
# (it asks for an app-specific password from account.apple.com). The Retab.app next to build.sh, the one
# in use on this Mac, is left alone: the copy for the image is built in a temporary folder.
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="$(cat VERSION)"
OUT="dist/Retab-$VERSION.dmg"
PROFILE="${RETAB_NOTARY_PROFILE:-markerloop-notary}"
SIGN_ID="${RETAB_SIGN_IDENTITY-$(security find-identity -v -p codesigning 2>/dev/null | sed -n 's/.*"\(Developer ID Application: [^"]*\)".*/\1/p' | head -1)}"
say_step() { print -P "%B==> $1%b"; }
[[ -n "$SIGN_ID" ]] || { echo "No \"Developer ID Application\" certificate in the keychain." >&2; exit 1; }

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p dist "$WORK/Retab"

say_step "Building the app, signed as $SIGN_ID"
RETAB_APP="$WORK/Retab/Retab.app" RETAB_SIGN_IDENTITY="$SIGN_ID" ./build.sh

say_step "Packing $OUT"
ln -s /Applications "$WORK/Retab/Applications"
rm -f "$OUT"
hdiutil create -quiet -volname "Retab" -srcfolder "$WORK/Retab" -fs HFS+ -format UDZO "$OUT"

if [[ "$SIGN_ID" == "-" ]]; then
  echo "A rehearsal: $OUT is not signed by Apple's rules and not notarized."; exit 0
fi
codesign --force --sign "$SIGN_ID" --timestamp "$OUT"

say_step "Apple's notary service (a few minutes)"
LOG="$WORK/notary.json"
xcrun notarytool submit "$OUT" --keychain-profile "$PROFILE" --wait --output-format json > "$LOG" || true
if ! grep -q '"status":"Accepted"' "$LOG"; then
  cat "$LOG"; echo
  ID="$(sed -n 's/.*"id":"\([^"]*\)".*/\1/p' "$LOG")"
  [[ -n "$ID" ]] && xcrun notarytool log "$ID" --keychain-profile "$PROFILE" || true
  echo "The notary service did not accept $OUT." >&2; exit 1
fi
xcrun stapler staple "$OUT"

say_step "Checking what a downloaded copy will meet"
xcrun stapler validate "$OUT"
spctl -a -vv -t open --context context:primary-signature "$OUT"
MNT="$WORK/mnt"; mkdir "$MNT"
hdiutil attach "$OUT" -nobrowse -readonly -mountpoint "$MNT" >/dev/null
codesign --verify --deep --strict --verbose=2 "$MNT/Retab.app"
spctl -a -vv "$MNT/Retab.app"
hdiutil detach "$MNT" >/dev/null

echo
echo "Built $PWD/$OUT ($(du -h "$OUT" | cut -f1 | tr -d ' '))"
shasum -a 256 "$OUT"
