import Foundation

struct ReviewDecision: Equatable {
    let shouldAutoPaste: Bool
    let confidence: Double
    let reasons: [ReviewReason]

    static let autoPaste = ReviewDecision(
        shouldAutoPaste: true,
        confidence: 1.0,
        reasons: []
    )
}

enum ReviewReason: String, Equatable, CaseIterable {
    case unknownTarget
    case accessibilityPermissionMissing
    case transcriptTooShort
    case generatedPromptTooShort
    case transcriptLooksUncertain

    var message: String {
        switch self {
        case .unknownTarget:
            return "The frontmost app is not mapped yet."
        case .accessibilityPermissionMissing:
            return "Accessibility permission is still required for safe paste."
        case .transcriptTooShort:
            return "The transcript is very short, so intent may be incomplete."
        case .generatedPromptTooShort:
            return "The generated prompt is too short to trust for auto-paste."
        case .transcriptLooksUncertain:
            return "The transcript includes uncertainty markers that are safer to review."
        }
    }
}

