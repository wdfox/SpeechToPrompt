import SwiftUI

struct ReviewWindowView: View {
    @EnvironmentObject private var appModel: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            header

            HStack(alignment: .top, spacing: 16) {
                editorCard(
                    title: "Transcript Draft",
                    text: $appModel.transcriptDraft,
                    prompt: "Paste or dictate transcript text here while audio capture is still being wired in."
                )

                editorCard(
                    title: "Generated Prompt",
                    text: $appModel.generatedPrompt,
                    prompt: "Generate a cleaned or structured prompt."
                )
            }

            controls

            if !appModel.latestReviewDecision.shouldAutoPaste && !appModel.reviewReasonMessages().isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Review Reasons")
                        .font(.headline)

                    ForEach(appModel.reviewReasonMessages(), id: \.self) { message in
                        Text("• \(message)")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            if let lastError = appModel.lastError {
                Text(lastError)
                    .font(.callout)
                    .foregroundStyle(.red)
            }

            if !appModel.recentDiagnostics.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Diagnostics")
                            .font(.headline)

                        Spacer()

                        Button("Clear") {
                            appModel.clearDiagnostics()
                        }
                    }

                    ScrollView {
                        VStack(alignment: .leading, spacing: 4) {
                            ForEach(appModel.recentDiagnostics, id: \.self) { line in
                                Text(line)
                                    .font(.caption.monospaced())
                                    .foregroundStyle(.secondary)
                                    .textSelection(.enabled)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    }
                    .frame(maxHeight: 140)
                }
            }
        }
        .padding(20)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Composer")
                .font(.title2.weight(.semibold))

            Text(headerCopy)
                .font(.callout)
                .foregroundStyle(.secondary)
        }
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Picker("Mode", selection: $appModel.selectedMode) {
                    ForEach(PromptMode.allCases) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }
                .frame(maxWidth: 240)

                Button("Refresh Target") {
                    appModel.refreshFrontmostTarget()
                }

                Spacer()
            }

            HStack(spacing: 12) {
                Button(appModel.isRecording ? "Stop Recording" : "Start Recording") {
                    appModel.toggleRecording()
                }

                Button("Generate") {
                    appModel.generatePrompt()
                }
                .keyboardShortcut(.return, modifiers: [.command])
                .disabled(appModel.transcriptDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || appModel.isProcessing)

                Button("Copy") {
                    appModel.copyPrompt()
                }
                .disabled(appModel.generatedPrompt.isEmpty || appModel.isProcessing)

                Button("Paste") {
                    appModel.pastePrompt()
                }
                .disabled(appModel.generatedPrompt.isEmpty || appModel.isProcessing)

                Spacer()

                Text(appModel.lastStatusMessage)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            if appModel.isProcessing {
                ProgressView("Processing audio...")
                    .controlSize(.small)
            }
        }
    }

    private func editorCard(title: String, text: Binding<String>, prompt: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)

            TextEditor(text: text)
                .font(.body.monospaced())
                .padding(10)
                .background(.quaternary.opacity(0.35))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            if text.wrappedValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(prompt)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 360, alignment: .topLeading)
    }

    private var headerCopy: String {
        guard let target = appModel.frontmostTarget else {
            return "No frontmost app detected. Use a default mode and review before paste."
        }

        if let mode = target.resolvedMode, appModel.latestReviewDecision.shouldAutoPaste {
            return "Detected \(target.displayName). Current default action uses \(mode.displayName) mode."
        }

        if let mode = target.resolvedMode {
            return "Detected \(target.displayName) using \(mode.displayName), but the current output is gated for review."
        }

        return "Detected \(target.displayName), but it is not mapped yet. Review before paste."
    }
}
