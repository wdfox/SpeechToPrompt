import SwiftUI

@main
struct SpeechToPromptApp: App {
    @StateObject private var appModel = AppModel.live()

    var body: some Scene {
        MenuBarExtra("SpeechToPrompt", systemImage: "waveform.badge.mic") {
            MenuBarContentView()
                .environmentObject(appModel)
                .task {
                    appModel.startServicesIfNeeded()
                }
        }

        Window("Composer", id: AppModel.reviewWindowID) {
            ReviewWindowView()
                .environmentObject(appModel)
                .frame(minWidth: 720, minHeight: 560)
                .task {
                    appModel.startServicesIfNeeded()
                }
        }
        .defaultPosition(.center)

        Settings {
            SettingsView()
                .environmentObject(appModel)
                .frame(width: 520, height: 420)
                .task {
                    appModel.startServicesIfNeeded()
                }
        }
    }
}
