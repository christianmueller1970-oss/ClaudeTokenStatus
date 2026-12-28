#!/bin/zsh
# Baut, signiert und notarisiert ClaudeTokenStatus und packt ein DMG nach build/.
# Veröffentlicht nichts, das macht erst scripts/publish-release.sh.
#
# Aufruf:
#   ./scripts/release.sh              signiert mit Developer ID, notarisiert
#   ./scripts/release.sh --unsigned   Probelauf: weder Developer ID noch Apple
#
# Notarisierung braucht ein notarytool-Profil im Schlüsselbund (einmalig, interaktiv):
#   xcrun notarytool store-credentials <profil> --apple-id <apple-id> --team-id MS6HQ7BNA9
# Standardprofil ist skywave-notary, ein anderes per NOTARY_PROFILE=<profil>.
set -euo pipefail

ROOT="${0:A:h:h}"
BUILD="$ROOT/build"
APP_NAME="ClaudeTokenStatus"
TEAM_ID="MS6HQ7BNA9"
IDENTITY="Developer ID Application"
PROFILE="${NOTARY_PROFILE:-skywave-notary}"
SIGNED=true

for arg in "$@"; do
  case "$arg" in
    --unsigned) SIGNED=false ;;
    *) echo "Unbekannte Option: $arg" >&2; exit 1 ;;
  esac
done

fail() { echo "STOPP: $1" >&2; exit 1 }

cd "$ROOT"
VERSION=$(awk '/MARKETING_VERSION:/{print $2; exit}' project.yml)
ARCHIVE="$BUILD/$APP_NAME.xcarchive"
STAGE="$BUILD/dmg-stage"

if $SIGNED; then
  # Vorher prüfen, damit ein Fehler nicht erst nach dem Build auffällt
  [[ -z "$(git status --porcelain)" ]] || fail "Arbeitsverzeichnis nicht sauber."
  xcrun notarytool history --keychain-profile "$PROFILE" >/dev/null 2>&1 \
    || fail "notarytool-Profil '$PROFILE' fehlt oder ist ungültig."
  DMG="$BUILD/$APP_NAME-$VERSION.dmg"
  SIGNING=(CODE_SIGN_IDENTITY="$IDENTITY" DEVELOPMENT_TEAM="$TEAM_ID"
           ENABLE_HARDENED_RUNTIME=YES OTHER_CODE_SIGN_FLAGS=--timestamp)
else
  DMG="$BUILD/$APP_NAME-$VERSION-unsigniert.dmg"
  SIGNING=()
fi

rm -rf "$BUILD"
mkdir -p "$BUILD"

echo "==> Archiviere $APP_NAME $VERSION"
xcodegen generate --quiet
xcodebuild -project "$APP_NAME.xcodeproj" -scheme "$APP_NAME" -configuration Release \
  -destination "generic/platform=macOS" -archivePath "$ARCHIVE" -quiet "${SIGNING[@]}" archive

if $SIGNED; then
  echo "==> Exportiere mit Developer ID"
  xcodebuild -exportArchive -archivePath "$ARCHIVE" \
    -exportOptionsPlist scripts/exportOptions.plist -exportPath "$BUILD/export" -quiet
  APP="$BUILD/export/$APP_NAME.app"
else
  APP="$ARCHIVE/Products/Applications/$APP_NAME.app"
fi

echo "==> Prüfe App und eingebettete Bridge"
for name in "$APP_NAME" claude-status-bridge; do
  binary="$APP/Contents/MacOS/$name"
  [[ -x "$binary" ]] || fail "$name fehlt im Bundle."
  archs=$(lipo -archs "$binary")
  [[ "$archs" == *x86_64* && "$archs" == *arm64* ]] || fail "$name ist nicht universal ($archs)."
  if $SIGNED; then
    # Ausgabe zuerst sammeln: `grep -q` in einer Pipe löst mit pipefail SIGPIPE aus
    signature=$(codesign -dvv "$binary" 2>&1)
    [[ "$signature" == *"(runtime)"* ]] || fail "$name ohne Hardened Runtime."
    [[ "$signature" == *"Authority=$IDENTITY"* ]] || fail "$name nicht mit Developer ID signiert."
    entitlements=$(codesign -d --entitlements - "$binary" 2>/dev/null)
    [[ "$entitlements" != *get-task-allow* ]] || fail "$name enthält get-task-allow."
  fi
done
[[ -f "$APP/Contents/Resources/AppIcon.icns" ]] || fail "App-Icon fehlt."

if $SIGNED; then
  codesign --verify --strict --deep "$APP"
  echo "==> Notarisiere App"
  ditto -c -k --keepParent "$APP" "$BUILD/$APP_NAME.zip"
  xcrun notarytool submit "$BUILD/$APP_NAME.zip" --keychain-profile "$PROFILE" --wait
  xcrun stapler staple "$APP"
fi

echo "==> Baue DMG"
mkdir -p "$STAGE"
ditto "$APP" "$STAGE/$APP_NAME.app"
cp LICENSE "$STAGE/LICENSE.txt"
ln -s /Applications "$STAGE/Applications"
hdiutil create -quiet -volname "$APP_NAME $VERSION" -srcfolder "$STAGE" -ov -format UDZO "$DMG"
rm -rf "$STAGE"

if $SIGNED; then
  codesign --sign "$IDENTITY" --timestamp "$DMG"
  echo "==> Notarisiere DMG"
  xcrun notarytool submit "$DMG" --keychain-profile "$PROFILE" --wait
  xcrun stapler staple "$DMG"
  echo "==> Gatekeeper-Prüfung"
  spctl --assess --type open --context context:primary-signature -v "$DMG"
  spctl --assess --type exec -v "$APP"
  # publish-release.sh taggt genau diesen Stand
  git rev-parse HEAD > "$BUILD/release-commit"
fi

echo "Fertig: $DMG"
shasum -a 256 "$DMG"
