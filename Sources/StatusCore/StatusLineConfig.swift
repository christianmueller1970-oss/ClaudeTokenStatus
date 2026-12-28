import Foundation

/// Prüft und setzt den `statusLine`-Eintrag in `~/.claude/settings.json`.
/// Alle übrigen Einstellungen bleiben erhalten; vor jedem Schreiben gibt es ein Backup.
public enum StatusLineConfig {
    public enum State: Equatable, Sendable {
        case notConfigured
        case configured
        /// Eine andere Statuszeile ist eingetragen (Befehl)
        case otherCommand(String)
    }

    public enum ConfigError: Error, LocalizedError, Equatable {
        case notAnObject

        public var errorDescription: String? {
            switch self {
            case .notAnObject: "settings.json enthält kein JSON-Objekt und wird nicht angefasst."
            }
        }
    }

    public static var defaultSettingsURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".claude", isDirectory: true)
            .appendingPathComponent("settings.json")
    }

    /// Der Befehl, wie er in `statusLine.command` stehen soll (für die Shell maskiert).
    public static func command(forBridgeAt path: String) -> String {
        shellQuoted(path)
    }

    /// Zustand anhand des Dateiinhalts; `nil` heisst, die Datei existiert nicht.
    public static func state(ofSettings data: Data?, bridgePath: String) throws -> State {
        guard let data else { return .notConfigured }
        let settings = try object(from: data)
        guard let statusLine = settings["statusLine"] as? [String: Any],
              let existing = statusLine["command"] as? String else {
            return .notConfigured
        }
        return existing == command(forBridgeAt: bridgePath) ? .configured : .otherCommand(existing)
    }

    /// Neuer Dateiinhalt mit gesetztem `statusLine`, alle anderen Schlüssel unverändert.
    public static func installing(bridgePath: String, intoSettings data: Data?) throws -> Data {
        var settings = try data.map(object(from:)) ?? [:]
        settings["statusLine"] = ["type": "command", "command": command(forBridgeAt: bridgePath)]
        return try serialized(settings)
    }

    /// Neuer Dateiinhalt ohne `statusLine`, alle anderen Schlüssel unverändert.
    /// - Returns: `nil`, wenn nicht unsere Bridge eingetragen ist; eine fremde Statuszeile bleibt stehen
    public static func removing(bridgePath: String, fromSettings data: Data?) throws -> Data? {
        guard let data, try state(ofSettings: data, bridgePath: bridgePath) == .configured else { return nil }
        var settings = try object(from: data)
        settings["statusLine"] = nil
        return try serialized(settings)
    }

    /// Schreibt die Statuszeile in die Datei und legt vorher ein Backup daneben.
    /// - Returns: Pfad des Backups, `nil` wenn es noch keine Datei gab
    @discardableResult
    public static func install(
        bridgePath: String,
        settingsURL: URL = defaultSettingsURL,
        now: Date = Date()
    ) throws -> URL? {
        let existing = try contents(of: settingsURL)
        // Erst den neuen Inhalt bauen: bei kaputtem JSON wird nichts angefasst
        let updated = try installing(bridgePath: bridgePath, intoSettings: existing)
        return try replace(settingsURL, hasContents: existing != nil, with: updated, now: now)
    }

    /// Entfernt unsere Statuszeile wieder und legt vorher ein Backup daneben.
    /// - Returns: Pfad des Backups, `nil` wenn es nichts zu entfernen gab
    @discardableResult
    public static func uninstall(
        bridgePath: String,
        settingsURL: URL = defaultSettingsURL,
        now: Date = Date()
    ) throws -> URL? {
        guard let updated = try removing(bridgePath: bridgePath, fromSettings: contents(of: settingsURL)) else { return nil }
        return try replace(settingsURL, hasContents: true, with: updated, now: now)
    }

    private static func contents(of url: URL) throws -> Data? {
        FileManager.default.fileExists(atPath: url.path) ? try Data(contentsOf: url) : nil
    }

    /// Sichert die Datei und ersetzt ihren Inhalt atomar. Ist sie ein Symlink (z. B. aus einem
    /// Dotfiles-Ordner), wird das Ziel beschrieben und gesichert, der Link selbst bleibt bestehen.
    private static func replace(_ settingsURL: URL, hasContents: Bool, with data: Data, now: Date) throws -> URL? {
        let fileManager = FileManager.default
        let target = linkTarget(of: settingsURL)
        var backupURL: URL?
        if hasContents {
            let url = freeBackupURL(for: settingsURL, now: now)
            try fileManager.copyItem(at: target, to: url)
            backupURL = url
        } else {
            try fileManager.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
        }
        try data.write(to: target, options: .atomic)
        return backupURL
    }

    /// Folgt Symlinks von Hand: `resolvingSymlinksInPath()` lässt Links auf noch fehlende Dateien stehen.
    private static func linkTarget(of url: URL) -> URL {
        var current = url
        // Obergrenze gegen im Kreis zeigende Links
        for _ in 0..<32 {
            guard let destination = try? FileManager.default.destinationOfSymbolicLink(atPath: current.path) else { break }
            current = URL(fileURLWithPath: destination, relativeTo: current.deletingLastPathComponent()).standardizedFileURL
        }
        return current
    }

    /// Zählt hoch, falls in derselben Sekunde schon ein Backup entstanden ist.
    private static func freeBackupURL(for settingsURL: URL, now: Date) -> URL {
        let base = settingsURL.appendingPathExtension("bak-\(backupStamp(now))")
        var url = base
        var number = 2
        while FileManager.default.fileExists(atPath: url.path) {
            url = URL(fileURLWithPath: "\(base.path)-\(number)")
            number += 1
        }
        return url
    }

    /// Pfad unverändert, wenn er nur unkritische Zeichen enthält, sonst in einfachen Anführungszeichen.
    static func shellQuoted(_ path: String) -> String {
        let safe = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789/._-+")
        if !path.isEmpty, path.unicodeScalars.allSatisfy(safe.contains) {
            return path
        }
        return "'" + path.replacingOccurrences(of: "'", with: #"'\''"#) + "'"
    }

    private static func object(from data: Data) throws -> [String: Any] {
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw ConfigError.notAnObject
        }
        return object
    }

    private static func serialized(_ settings: [String: Any]) throws -> Data {
        try JSONSerialization.data(
            withJSONObject: settings,
            options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        )
    }

    private static func backupStamp(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        return formatter.string(from: date)
    }
}
