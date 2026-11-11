#!/bin/zsh
# Baut ClaudeTokenStatus und installiert die App nach /Applications.
# ~/.claude/settings.json wird nicht angefasst – die Statuszeile richtet die App
# selbst ein (Einstellungen → Claude Code), inklusive Backup.
#
# Aufruf: ./install.sh [--skip-tests]
set -euo pipefail

APP_NAME="ClaudeTokenStatus"
TARGET="/Applications/${APP_NAME}.app"
ROOT="${0:A:h}"
DERIVED="${ROOT}/.build/xcode"
SKIP_TESTS=false

for arg in "$@"; do
  case "$arg" in
    --skip-tests) SKIP_TESTS=true ;;
    *) echo "Unbekannte Option: $arg" >&2; exit 1 ;;
  esac
done

step() { print -P "%B==> $1%b" }
fail() { print -P "%F{red}Fehler:%f $1" >&2; exit 1 }

# Xcode: xcodebuild und Swift 6.4 funktionieren mit den reinen Command Line Tools nicht.
# Zeigt xcode-select noch auf die CLT, reicht DEVELOPER_DIR – kein sudo nötig.
if [[ -z "${DEVELOPER_DIR:-}" && "$(xcode-select -p 2>/dev/null)" == *CommandLineTools* ]]; then
  [[ -d /Applications/Xcode.app ]] || fail "Xcode fehlt. Bitte aus dem App Store installieren."
  export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
  echo "Nutze Xcode via DEVELOPER_DIR=${DEVELOPER_DIR}"
fi

command -v xcodegen >/dev/null || fail "XcodeGen fehlt: brew install xcodegen"

cd "$ROOT"

if ! $SKIP_TESTS; then
  step "Tests"
  swift test
fi

step "Xcode-Projekt erzeugen"
xcodegen generate --quiet

step "App bauen (Release)"
xcodebuild -project "${APP_NAME}.xcodeproj" -scheme "$APP_NAME" \
  -configuration Release -destination "generic/platform=macOS" \
  -derivedDataPath "$DERIVED" -quiet build

BUILT="${DERIVED}/Build/Products/Release/${APP_NAME}.app"
[[ -x "${BUILT}/Contents/MacOS/claude-status-bridge" ]] || fail "Bridge fehlt im gebauten Bundle."

# Laufende Instanz beenden, sonst wird das Bundle unter der App ausgetauscht
if pgrep -x "$APP_NAME" >/dev/null; then
  step "Laufende App beenden"
  osascript -e "quit app \"${APP_NAME}\"" || true
  for _ in {1..20}; do pgrep -x "$APP_NAME" >/dev/null || break; sleep 0.25; done
fi

step "Installieren nach ${TARGET}"
# Erst neben das Ziel kopieren, dann austauschen – bricht das Kopieren ab, bleibt die alte App intakt
STAGING="${TARGET}.new"
rm -rf "$STAGING"
ditto "$BUILT" "$STAGING"
rm -rf "$TARGET"
mv "$STAGING" "$TARGET"

step "App starten"
open "$TARGET"

cat <<EOF

Fertig. Statuszeile und Autostart richtest Du in der App ein:
Menüleiste → ${APP_NAME} → Einstellungen …
Bridge-Pfad: ${TARGET}/Contents/MacOS/claude-status-bridge
EOF
