import Foundation

protocol ReviewDecisionService {
    func evaluate(
        transcript: String,
        generatedPrompt: String,
        target: TargetApp?,
        accessibilityPermissionGranted: Bool
    ) -> ReviewDecision
}

