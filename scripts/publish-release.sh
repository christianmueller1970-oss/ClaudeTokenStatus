#!/bin/zsh
# Veröffentlicht das mit scripts/release.sh gebaute DMG: Tag setzen, pushen, GitHub-Release anlegen.
# Aufruf auf main:
#   ./scripts/publish-release.sh --check   nur prüfen, nichts veröffentlichen
#   ./scripts/publish-release.sh
set -euo pipefail

ROOT="${0:A:h:h}"
BUILD="$ROOT/build"
APP_NAME="ClaudeTokenStatus"
REPO="christianmueller1970-oss/ClaudeTokenStatus"
CHECK_ONLY=false

for arg in "$@"; do
  case "$arg" in
    --check) CHECK_ONLY=true ;;
    *) echo "Unbekannte Option: $arg" >&2; exit 1 ;;
  esac
done

fail() { echo "STOPP: $1" >&2; exit 1 }

cd "$ROOT"
VERSION=$(awk '/MARKETING_VERSION:/{print $2; exit}' project.yml)
TAG="v$VERSION"
DMG="$BUILD/$APP_NAME-$VERSION.dmg"
NOTES="$BUILD/release-notes.md"

echo "==> Prüfe $TAG"
[[ "$(git branch --show-current)" == main ]] || fail "Bitte auf main veröffentlichen."
[[ -z "$(git status --porcelain)" ]] || fail "Arbeitsverzeichnis nicht sauber."
git fetch -q origin main
[[ "$(git rev-parse HEAD)" == "$(git rev-parse origin/main)" ]] || fail "main ist nicht synchron mit origin/main."
[[ -f "$DMG" && -f "$BUILD/release-commit" ]] || fail "DMG fehlt, zuerst scripts/release.sh."
[[ "$(<"$BUILD/release-commit")" == "$(git rev-parse HEAD)" ]] || fail "DMG stammt nicht vom aktuellen Commit."
xcrun stapler validate -q "$DMG" || fail "DMG ist nicht notarisiert."
[[ -z "$(git ls-remote --tags origin "refs/tags/$TAG")" ]] || fail "Tag $TAG existiert schon auf GitHub."

awk -v head="## [$VERSION]" 'index($0, head) == 1 {found=1; next} found && /^## \[/ {exit} found' \
  CHANGELOG.md > "$NOTES"
[[ -n "$(tr -d '[:space:]' < "$NOTES")" ]] || fail "CHANGELOG hat keinen Abschnitt [$VERSION]."

if $CHECK_ONLY; then echo "Alles bereit für $TAG."; exit 0; fi

echo "==> Tag $TAG setzen und pushen"
git tag -a "$TAG" -m "$APP_NAME $VERSION"
git push -q origin "$TAG"

echo "==> GitHub-Release anlegen"
gh release create "$TAG" "$DMG" --repo "$REPO" --title "$APP_NAME $VERSION" --notes-file "$NOTES" --verify-tag

echo "==> Download prüfen"
curl -fsSL -o "$BUILD/download.dmg" "https://github.com/$REPO/releases/download/$TAG/${DMG:t}"
cmp "$DMG" "$BUILD/download.dmg" && echo "Fertig: Download ist identisch mit dem gebauten DMG."
