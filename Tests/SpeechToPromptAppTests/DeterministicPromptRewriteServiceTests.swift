import Testing
@testable import SpeechToPromptApp

struct DeterministicPromptRewriteServiceTests {
    private let service = DeterministicPromptRewriteService()

    @Test
    func cleanupNormalizesTranscript() throws {
        let result = try service.rewrite(
            transcript: "i mean basically write a codex prompt about fixing the bug",
            mode: .cleanup,
            target: nil
        )

        #expect(result.contains("Write a codex prompt about fixing the bug."))
        #expect(!result.contains("basically"))
    }

    @Test
    func structuredIncludesSections() throws {
        let result = try service.rewrite(
            transcript: "debug the failing build and explain the root cause",
            mode: .structured,
            target: TargetApp(bundleIdentifier: "com.apple.Terminal", displayName: "Terminal", resolvedMode: .structured)
        )

        #expect(result.contains("Task"))
        #expect(result.contains("Context"))
        #expect(result.contains("Constraints"))
        #expect(result.contains("Desired Output"))
        #expect(result.contains("Target: Terminal"))
    }
}

