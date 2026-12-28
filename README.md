# ClaudeTokenStatus

Menüleisten-App für macOS, die den Verbrauch der Claude-Abo-Limits (Pro/Max) anzeigt:
5-Stunden-Fenster und Wochenlimit, jeweils mit Reset-Countdown.

Inoffizielles Projekt, nicht von Anthropic und nicht mit Anthropic verbunden.

## Installieren

Voraussetzungen: macOS 14 oder neuer, [Claude Code](https://code.claude.com/docs) mit Claude Pro oder Max.

1. DMG vom [neusten Release](https://github.com/christianmueller1970-oss/ClaudeTokenStatus/releases/latest)
   laden, öffnen und die App in den Ordner «Programme» ziehen.
2. App starten, in der Menüleiste auf den Ring klicken und **Einstellungen …** öffnen.
3. **Claude Code → Statuszeile einrichten**: trägt die Bridge in `~/.claude/settings.json` ein.
   Vorher gibt es ein Backup daneben (`settings.json.bak-…`).
4. Auf Wunsch **Start → Bei Anmeldung starten**.

Die ersten Werte erscheinen nach der nächsten Antwort in Claude Code.

Wichtig: Claude Code kennt nur eine Statuszeile. Eine bestehende wird erst nach Rückfrage ersetzt.

## Deinstallieren

1. In den Einstellungen **Statuszeile entfernen** wählen und den Autostart ausschalten.
2. App beenden und löschen.
3. Den Ordner `~/Library/Application Support/ClaudeTokenStatus` löschen.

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

## Datenschutz

Die App baut keine Netzwerkverbindungen auf und braucht keine Zugangsdaten. Lokal
gespeichert werden die Limits sowie Modell, Kontext, Kosten und ID der letzten Session
(`status.json`), dazu die Einstellungen der App.

## Selbst bauen

Voraussetzungen: Xcode (App Store), [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`)

```sh
./install.sh                    # Tests, Build, Installation nach /Applications, Start
./install.sh --skip-tests       # ohne Tests
```

Danach die Statuszeile wie oben in der App einrichten.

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

### Einzelne Schritte

```sh
swift test                      # StatusCore-Tests
swift build -c release          # Bridge: .build/release/claude-status-bridge
xcodegen generate               # ClaudeTokenStatus.xcodeproj aus project.yml
xcodebuild -project ClaudeTokenStatus.xcodeproj -scheme ClaudeTokenStatus \
  -configuration Debug -derivedDataPath .build/xcode build
open .build/xcode/Build/Products/Debug/ClaudeTokenStatus.app
```

### Statuszeile von Hand eintragen

In `~/.claude/settings.json` (vorher Backup):

```json
"statusLine": { "type": "command", "command": "/Pfad/zu/claude-status-bridge" }
```

## Lizenz

[MIT](LICENSE)
