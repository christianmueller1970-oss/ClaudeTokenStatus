# ClaudeTokenStatus

Menüleisten-App für macOS, die den Verbrauch der Claude-Abo-Limits (Pro/Max) anzeigt:
5-Stunden-Fenster und Wochenlimit, jeweils mit Reset-Countdown.

## Funktionsweise

```
Claude Code ──stdin JSON──▶ claude-status-bridge ──atomar──▶ status.json ──▶ Menüleisten-App
```

- Claude Code übergibt bei jeder Aktualisierung der Statuszeile ein JSON mit `rate_limits`
  ([Doku](https://code.claude.com/docs/en/statusline)).
- `claude-status-bridge` schreibt daraus `~/Library/Application Support/ClaudeTokenStatus/status.json`
  und gibt `5h 42% · 7d 18% · ctx 31%` als Statuszeile aus.
- Die App beobachtet die Datei per Kernel-Event, ohne Polling und ohne Netzwerkzugriff.

Werte kommen nur, solange eine Claude-Code-Session läuft. Nutzung über claude.ai fliesst ins
Limit ein, erscheint aber erst mit der nächsten Antwort in Claude Code.

## Installieren

Voraussetzungen: Xcode (App Store), [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`)

```sh
./install.sh                    # Tests, Build, Installation nach /Applications, Start
./install.sh --skip-tests       # ohne Tests
```

Danach in der App unter **Einstellungen …**:

- **Claude Code → Statuszeile einrichten**: trägt die Bridge in `~/.claude/settings.json` ein (mit Backup)
- **Start → Bei Anmeldung starten**: Autostart per Anmeldeobjekt

`install.sh` fasst `settings.json` nicht an. Für ein Update einfach erneut ausführen; die
laufende App wird beendet und ersetzt, der Bridge-Pfad bleibt gleich.

### Ohne Xcode als aktives Entwicklerverzeichnis

Mit den reinen Command Line Tools scheitert der Build: `xcodebuild` braucht Xcode, und
SwiftPM ab Swift 6.4 bricht mit `Unknown error parsing property list` ab. Statt
`sudo xcode-select -s …` reicht pro Aufruf:

```sh
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
```

`install.sh` setzt das automatisch, wenn `xcode-select` noch auf die Command Line Tools zeigt.

## Bauen (manuell)

```sh
swift test                      # StatusCore-Tests
swift build -c release          # Bridge: .build/release/claude-status-bridge
xcodegen generate               # ClaudeTokenStatus.xcodeproj aus project.yml
xcodebuild -project ClaudeTokenStatus.xcodeproj -scheme ClaudeTokenStatus \
  -configuration Debug -derivedDataPath .build/xcode build
open .build/xcode/Build/Products/Debug/ClaudeTokenStatus.app
```

## Statuszeile einrichten

In `~/.claude/settings.json` (vorher Backup):

```json
"statusLine": { "type": "command", "command": "/Pfad/zu/claude-status-bridge" }
```
