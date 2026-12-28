import Foundation

/// Beurteilt, ob sich ein Pfad ins App-Bundle dauerhaft eintragen lässt.
public enum AppLocation {
    /// Gemountetes DMG oder App Translocation: Der Pfad ist nach dem Auswerfen
    /// bzw. Beenden weg, ein Eintrag in settings.json würde ins Leere zeigen.
    public static func isTemporary(_ bundleURL: URL) -> Bool {
        let values = try? bundleURL.resourceValues(forKeys: [.volumeIsReadOnlyKey])
        return isTemporary(path: bundleURL.path, isOnReadOnlyVolume: values?.volumeIsReadOnly ?? false)
    }

    /// Das Release-DMG ist komprimiert und damit immer nur lesbar. Beschreibbare Volumes
    /// unter /Volumes (externe SSD, zweite Partition) sind dagegen gültige Installationsorte.
    static func isTemporary(path: String, isOnReadOnlyVolume: Bool) -> Bool {
        path.contains("/AppTranslocation/") || (path.hasPrefix("/Volumes/") && isOnReadOnlyVolume)
    }
}
