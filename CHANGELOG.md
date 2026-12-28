# Changelog

Alle nennenswerten Änderungen an ClaudeTokenStatus. Format nach
[Keep a Changelog](https://keepachangelog.com/de/1.1.0/),
Versionierung nach [SemVer](https://semver.org/lang/de/).

## [0.2.0] – unveröffentlicht

Erste Version zum Herunterladen, signiert und von Apple notarisiert.

### Neu
- «Statuszeile entfernen» in den Einstellungen, für eine saubere Deinstallation.
- App-Icon.
- `install.sh` für alle, die selbst bauen.
- MIT-Lizenz.

### Behoben
- Ist `~/.claude/settings.json` ein Symlink (z. B. aus einem Dotfiles-Ordner), bleibt er beim
  Einrichten bestehen, und das Backup ist eine echte Kopie statt nur ein weiterer Link.
- Direkt aus dem DMG gestartet lässt sich die Statuszeile nicht mehr einrichten. Der Pfad wäre
  nach dem Auswerfen ungültig.

## [0.1.0] – 2026-10-22

Erste Version, nur als Quellcode.

- Menüleisten-App mit 5-Stunden- und Wochenlimit, Ampel-Ring und Reset-Countdown.
- `claude-status-bridge` als Statuszeile für Claude Code, im App-Bundle eingebettet.
- Mitteilungen bei Schwellen, Login-Start, Einrichten der Statuszeile mit Backup.
