import Foundation

struct DefaultReviewDecisionService: ReviewDecisionService {
    func evaluate(
        transcript: String,
        generatedPrompt: String,
        target: TargetApp?,
        accessibilityPermissionGranted: Bool
    ) -> ReviewDecision {
        var reasons: [ReviewReason] = []
        var confidence = 1.0

        let trimmedTranscript = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPrompt = generatedPrompt.trimmingCharacters(in: .whitespacesAndNewlines)
        let wordCount = trimmedTranscript.split(whereSeparator: \.isWhitespace).count
        let lowercasedTranscript = trimmedTranscript.lowercased()
        let uncertaintyMarkers = ["maybe", "not sure", "i guess", "something like", "or whatever"]

        if target?.resolvedMode == nil {
            reasons.append(.unknownTarget)
            confidence -= 0.45
        }

        if !accessibilityPermissionGranted {
            reasons.append(.accessibilityPermissionMissing)
            confidence -= 0.4
        }

        if wordCount < 4 {
            reasons.append(.transcriptTooShort)
            confidence -= 0.3
        }

        if trimmedPrompt.count < 16 {
            reasons.append(.generatedPromptTooShort)
            confidence -= 0.2
        }

        if uncertaintyMarkers.contains(where: { lowercasedTranscript.contains($0) }) {
            reasons.append(.transcriptLooksUncertain)
            confidence -= 0.2
        }

        let finalConfidence = max(0, min(1, confidence))

        return ReviewDecision(
            shouldAutoPaste: reasons.isEmpty,
            confidence: finalConfidence,
            reasons: reasons
        )
    }
}

