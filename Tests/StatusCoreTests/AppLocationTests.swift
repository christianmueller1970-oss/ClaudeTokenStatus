import Testing
@testable import StatusCore

@Suite("Ort der App")
struct AppLocationTests {
    @Test("DMG und App Translocation gelten als vorübergehend", arguments: [
        ("/Volumes/ClaudeTokenStatus 0.2.0/ClaudeTokenStatus.app", true),
        ("/private/var/folders/ab/xyz/T/AppTranslocation/1234-5678/d/ClaudeTokenStatus.app", true),
        ("/private/var/folders/ab/xyz/T/AppTranslocation/1234-5678/d/ClaudeTokenStatus.app", false),
    ])
    func temporary(path: String, readOnly: Bool) {
        #expect(AppLocation.isTemporary(path: path, isOnReadOnlyVolume: readOnly))
    }

    @Test("Installierte Apps sind dauerhaft, auch auf einer externen SSD", arguments: [
        "/Applications/ClaudeTokenStatus.app",
        "/Users/test/Applications/ClaudeTokenStatus.app",
        "/Volumes/SSD/Programme/ClaudeTokenStatus.app",
    ])
    func permanent(path: String) {
        #expect(!AppLocation.isTemporary(path: path, isOnReadOnlyVolume: false))
    }
}
