import Testing
@testable import StatusCore

@Suite("Ort der App")
struct AppLocationTests {
    @Test("DMG und App Translocation gelten als vorübergehend", arguments: [
        "/Volumes/ClaudeTokenStatus 0.2.0/ClaudeTokenStatus.app",
        "/private/var/folders/ab/xyz/T/AppTranslocation/1234-5678/d/ClaudeTokenStatus.app",
    ])
    func temporary(path: String) {
        #expect(AppLocation.isTemporary(path))
    }

    @Test("Installierte und selbst gebaute Apps sind dauerhaft", arguments: [
        "/Applications/ClaudeTokenStatus.app",
        "/Users/test/Applications/ClaudeTokenStatus.app",
        "/Users/test/Projekt/.build/xcode/Build/Products/Debug/ClaudeTokenStatus.app",
    ])
    func permanent(path: String) {
        #expect(!AppLocation.isTemporary(path))
    }
}
