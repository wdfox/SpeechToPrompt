import Foundation

protocol PromptRewriteService {
    func rewrite(
        transcript: String,
        mode: PromptMode,
        target: TargetApp?
    ) throws -> String
}

