import SwiftUI

struct MenuBarContentView: View {
    @EnvironmentObject private var appModel: AppModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Speech-to-Prompt")
                    .font(.headline)

                Text(frontmostLabel)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Text(appModel.hotkeyRegistered ? "Hotkey: Option+Space" : "Hotkey not active")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if !appModel.permissionChecklist().isEmpty {
                Divider()

                VStack(alignment: .leading, spacing: 6) {
                    Text("Setup Needed")
                        .font(.subheadline.weight(.semibold))

                    ForEach(appModel.permissionChecklist(), id: \.self) { item in
                        Text("• \(item)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Divider()

            VStack(alignment: .leading, spacing: 10) {
                Button(appModel.isRecording ? "Stop Recording" : "Start Recording") {
                    appModel.toggleRecording()
                }

                Picker("Mode", selection: $appModel.selectedMode) {
                    ForEach(PromptMode.allCases) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .disabled(appModel.isRecording || appModel.isProcessing)

                Button("Open Composer") {
                    appModel.refreshFrontmostTarget()
                    openWindow(id: AppModel.reviewWindowID)
                }

                Button("Generate Prompt From Draft") {
                    appModel.runSafeDefaultFlow()
                    openWindow(id: AppModel.reviewWindowID)
                }
                .disabled(appModel.transcriptDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || appModel.isProcessing)

                Button("Paste Latest Prompt") {
                    appModel.pastePrompt()
                }
                .disabled(appModel.generatedPrompt.isEmpty || appModel.isProcessing)

                Button("Save Current App Mapping") {
                    appModel.saveCurrentAppPresetMapping()
                }
                .disabled(appModel.frontmostTarget == nil || appModel.isRecording || appModel.isProcessing)

                Button("Refresh Frontmost App") {
                    appModel.refreshFrontmostTarget()
                }
                .disabled(appModel.isRecording || appModel.isProcessing)
            }

            Divider()

            VStack(alignment: .leading, spacing: 6) {
                Text("Status")
                    .font(.subheadline.weight(.semibold))

                Text(appModel.lastStatusMessage)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if appModel.isProcessing {
                    ProgressView()
                        .controlSize(.small)
                }

                if let lastError = appModel.lastError {
                    Text(lastError)
                        .font(.caption)
                        .foregroundStyle(.red)
                }

                if !appModel.latestReviewDecision.shouldAutoPaste && !appModel.reviewReasonMessages().isEmpty {
                    ForEach(appModel.reviewReasonMessages(), id: \.self) { message in
                        Text("• \(message)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            if !appModel.recentDiagnostics.isEmpty {
                Divider()

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Diagnostics")
                            .font(.subheadline.weight(.semibold))

                        Spacer()

                        Button("Clear") {
                            appModel.clearDiagnostics()
                        }
                        .buttonStyle(.borderless)
                        .font(.caption)
                    }

                    ForEach(appModel.recentDiagnostics, id: \.self) { line in
                        Text(line)
                            .font(.caption2.monospaced())
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                    }
                }
            }

            Divider()

            VStack(alignment: .leading, spacing: 6) {
                Text("Scaffold")
                    .font(.subheadline.weight(.semibold))

                ForEach(appModel.stubbedRoadmapStatus(), id: \.self) { item in
                    Text("• \(item)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(16)
        .frame(width: 340)
    }

    private var frontmostLabel: String {
        guard let target = appModel.frontmostTarget else {
            return "Frontmost app unavailable"
        }

        if let mode = target.resolvedMode {
            return "\(target.displayName) -> \(mode.displayName)"
        }

        return "\(target.displayName) -> review before paste"
    }
}
