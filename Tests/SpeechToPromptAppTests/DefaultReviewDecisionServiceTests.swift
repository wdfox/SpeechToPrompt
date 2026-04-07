import Testing
@testable import SpeechToPromptApp

struct DefaultReviewDecisionServiceTests {
    private let service = DefaultReviewDecisionService()

    @Test
    func knownTargetWithPermissionsCanAutoPaste() {
        let decision = service.evaluate(
            transcript: "Please explain this code change and summarize the risks.",
            generatedPrompt: "Explain this code change and summarize the risks.",
            target: TargetApp(bundleIdentifier: "com.apple.Terminal", displayName: "Terminal", resolvedMode: .cleanup),
            accessibilityPermissionGranted: true
        )

        #expect(decision.shouldAutoPaste)
        #expect(decision.reasons.isEmpty)
    }

    @Test
    func unknownTargetRequiresReview() {
        let decision = service.evaluate(
            transcript: "Help me debug this issue.",
            generatedPrompt: "Help me debug this issue.",
            target: TargetApp(bundleIdentifier: "com.example.Unknown", displayName: "Unknown", resolvedMode: nil),
            accessibilityPermissionGranted: true
        )

        #expect(!decision.shouldAutoPaste)
        #expect(decision.reasons.contains(.unknownTarget))
    }

    @Test
    func uncertaintyAndShortTranscriptRequireReview() {
        let decision = service.evaluate(
            transcript: "maybe this",
            generatedPrompt: "Maybe this.",
            target: TargetApp(bundleIdentifier: "com.apple.Terminal", displayName: "Terminal", resolvedMode: .cleanup),
            accessibilityPermissionGranted: true
        )

        #expect(!decision.shouldAutoPaste)
        #expect(decision.reasons.contains(.transcriptTooShort))
        #expect(decision.reasons.contains(.transcriptLooksUncertain))
    }
}
