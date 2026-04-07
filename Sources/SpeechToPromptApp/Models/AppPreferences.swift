import Foundation

struct AppPreferences: Codable {
    var defaultPreset: PromptMode = .cleanup
    var appPresetMappings: [String: PromptMode] = [:]
    var correctionDictionary: [String: String] = [:]
}

