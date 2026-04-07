import Foundation

protocol TargetResolver {
    func resolveFrontmostTarget(appPresetMappings: [String: PromptMode]) -> TargetApp?
}

