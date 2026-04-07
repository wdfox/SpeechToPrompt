import Foundation

struct TargetApp: Equatable {
    let bundleIdentifier: String
    let displayName: String
    let resolvedMode: PromptMode?
}

