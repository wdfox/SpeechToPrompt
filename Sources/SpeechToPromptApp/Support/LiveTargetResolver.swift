import AppKit
import Foundation

struct LiveTargetResolver: TargetResolver {
    private let defaultModesByBundleID: [String: PromptMode] = [
        "com.openai.codex": .structured,
        "com.googlecode.iterm2": .structured,
        "com.apple.Terminal": .structured,
    ]

    func resolveFrontmostTarget(appPresetMappings: [String: PromptMode]) -> TargetApp? {
        guard let app = NSWorkspace.shared.frontmostApplication else {
            return nil
        }

        let bundleIdentifier = app.bundleIdentifier ?? "unknown.bundle"
        let displayName = app.localizedName ?? bundleIdentifier
        let resolvedMode = appPresetMappings[bundleIdentifier] ?? defaultModesByBundleID[bundleIdentifier]

        return TargetApp(
            bundleIdentifier: bundleIdentifier,
            displayName: displayName,
            resolvedMode: resolvedMode
        )
    }
}

