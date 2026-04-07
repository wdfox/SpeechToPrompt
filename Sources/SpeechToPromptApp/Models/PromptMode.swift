import Foundation

enum PromptMode: String, CaseIterable, Codable, Identifiable {
    case cleanup
    case structured

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .cleanup:
            return "Cleanup"
        case .structured:
            return "Structured"
        }
    }
}

