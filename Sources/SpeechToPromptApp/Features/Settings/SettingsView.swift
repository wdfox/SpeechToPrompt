import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var appModel: AppModel
    @State private var correctionDictionaryText = ""

    var body: some View {
        Form {
            Section("Defaults") {
                Picker("Default Mode", selection: Binding(
                    get: { appModel.preferences.defaultPreset },
                    set: { appModel.updateDefaultPreset($0) }
                )) {
                    ForEach(PromptMode.allCases) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }

                Text("Known apps auto-paste. Unknown apps open the review flow.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Text(appModel.hotkeyRegistered ? "Current shortcut: Option+Space" : "Global hotkey is not active.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section("Permissions") {
                permissionRow(
                    title: "Microphone",
                    isGranted: appModel.microphonePermissionGranted,
                    actionTitle: "Request",
                    action: appModel.requestMicrophonePermission
                )

                permissionRow(
                    title: "Speech Recognition",
                    isGranted: appModel.speechRecognitionPermissionGranted,
                    actionTitle: "Request",
                    action: appModel.requestSpeechRecognitionPermission
                )

                permissionRow(
                    title: "Accessibility",
                    isGranted: appModel.accessibilityPermissionGranted,
                    actionTitle: "Request",
                    action: appModel.requestAccessibilityPermission
                )
            }

            Section("Correction Dictionary") {
                Text("One mapping per line in the form `wrong phrase=correct phrase`.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                TextEditor(text: $correctionDictionaryText)
                    .font(.body.monospaced())
                    .frame(minHeight: 180)

                Button("Save Dictionary") {
                    appModel.updateCorrectionDictionary(from: correctionDictionaryText)
                }
            }

            if !appModel.recentDiagnostics.isEmpty {
                Section("Diagnostics") {
                    Button("Clear Diagnostics") {
                        appModel.clearDiagnostics()
                    }

                    ForEach(appModel.recentDiagnostics, id: \.self) { line in
                        Text(line)
                            .font(.caption.monospaced())
                            .textSelection(.enabled)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .padding(20)
        .onAppear {
            correctionDictionaryText = appModel.correctionDictionaryText()
        }
    }

    private func permissionRow(
        title: String,
        isGranted: Bool,
        actionTitle: String,
        action: @escaping () -> Void
    ) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(isGranted ? "Granted" : "Not granted")
                .foregroundStyle(isGranted ? .green : .secondary)
            Button(actionTitle, action: action)
                .disabled(isGranted)
        }
    }
}
