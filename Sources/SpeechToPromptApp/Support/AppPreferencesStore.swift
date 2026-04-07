import Foundation

final class AppPreferencesStore {
    private enum Constants {
        static let defaultsKey = "speech_to_prompt_preferences"
    }

    private let defaults: UserDefaults
    private let decoder = JSONDecoder()
    private let encoder = JSONEncoder()

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> AppPreferences {
        guard
            let data = defaults.data(forKey: Constants.defaultsKey),
            let decoded = try? decoder.decode(AppPreferences.self, from: data)
        else {
            return AppPreferences()
        }

        return decoded
    }

    func save(_ preferences: AppPreferences) {
        guard let data = try? encoder.encode(preferences) else { return }
        defaults.set(data, forKey: Constants.defaultsKey)
    }
}

