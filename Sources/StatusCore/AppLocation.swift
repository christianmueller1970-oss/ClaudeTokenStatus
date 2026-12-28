/// Beurteilt, ob sich ein Pfad ins App-Bundle dauerhaft eintragen lässt.
public enum AppLocation {
    /// Gemountetes DMG oder App Translocation: Der Pfad ist nach dem Auswerfen
    /// bzw. Beenden weg, ein Eintrag in settings.json würde ins Leere zeigen.
    public static func isTemporary(_ bundlePath: String) -> Bool {
        bundlePath.hasPrefix("/Volumes/") || bundlePath.contains("/AppTranslocation/")
    }
}
