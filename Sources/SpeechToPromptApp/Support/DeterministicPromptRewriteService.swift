import Foundation

struct DeterministicPromptRewriteService: PromptRewriteService {
    func rewrite(
        transcript: String,
        mode: PromptMode,
        target: TargetApp?
    ) throws -> String {
        let cleaned = normalizeTranscript(transcript)

        guard !cleaned.isEmpty else {
            throw RewriteError.emptyTranscript
        }

        switch mode {
        case .cleanup:
            return cleaned
        case .structured:
            return structuredPrompt(for: cleaned, target: target)
        }
    }

    private func normalizeTranscript(_ text: String) -> String {
        let fillerPhrases = [
            "like",
            "you know",
            "kind of",
            "sort of",
            "basically",
            "actually",
            "literally",
            "i mean",
        ]

        var normalized = text.trimmingCharacters(in: .whitespacesAndNewlines)
        normalized = normalized.replacingOccurrences(of: "\r\n", with: "\n")
        normalized = normalized.replacingOccurrences(of: "\r", with: "\n")

        for filler in fillerPhrases {
            normalized = normalized.replacingOccurrences(
                of: "\\b\(NSRegularExpression.escapedPattern(for: filler))\\b",
                with: "",
                options: .regularExpression
            )
        }

        normalized = normalized.replacingOccurrences(of: "[ \t]+", with: " ", options: .regularExpression)
        normalized = normalized.replacingOccurrences(of: " *\n+ *", with: "\n", options: .regularExpression)
        normalized = normalized.replacingOccurrences(of: "\\s+([,.!?])", with: "$1", options: .regularExpression)
        normalized = normalized.replacingOccurrences(of: "([,.!?])([A-Za-z])", with: "$1 $2", options: .regularExpression)
        normalized = normalized.trimmingCharacters(in: .whitespacesAndNewlines)

        if let first = normalized.first {
            normalized.replaceSubrange(normalized.startIndex...normalized.startIndex, with: String(first).uppercased())
        }

        if let last = normalized.last, ![".", "!", "?"].contains(last) {
            normalized.append(".")
        }

        return normalized
    }

    private func structuredPrompt(for transcript: String, target: TargetApp?) -> String {
        var lines: [String] = []

        if let target {
            lines.append("Target: \(target.displayName)")
            lines.append("")
        }

        lines.append("Task")
        lines.append(transcript)
        lines.append("")
        lines.append("Context")
        lines.append("Infer the minimal necessary context from the task above. Preserve ambiguity instead of inventing details.")
        lines.append("")
        lines.append("Constraints")
        lines.append("- Stay faithful to the user's stated intent.")
        lines.append("- Ask clarifying questions only when necessary.")
        lines.append("- Prefer practical, concise output.")
        lines.append("")
        lines.append("Desired Output")
        lines.append("Provide the most useful response or next action for the task above.")

        return lines.joined(separator: "\n")
    }
}

enum RewriteError: LocalizedError {
    case emptyTranscript

    var errorDescription: String? {
        switch self {
        case .emptyTranscript:
            return "Add transcript text before generating a prompt."
        }
    }
}
