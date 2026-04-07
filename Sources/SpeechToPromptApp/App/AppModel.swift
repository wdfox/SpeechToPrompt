import SwiftUI

@MainActor
final class AppModel: ObservableObject {
    static let reviewWindowID = "review-window"

    @Published var preferences: AppPreferences
    @Published var frontmostTarget: TargetApp?
    @Published var selectedMode: PromptMode
    @Published var transcriptDraft = ""
    @Published var generatedPrompt = ""
    @Published var isKnownTarget = false
    @Published var lastError: String?
    @Published var lastStatusMessage = "Ready"
    @Published var microphonePermissionGranted = false
    @Published var speechRecognitionPermissionGranted = false
    @Published var accessibilityPermissionGranted = false
    @Published var isRecording = false
    @Published var isProcessing = false
    @Published var hotkeyRegistered = false
    @Published var latestReviewDecision: ReviewDecision = .autoPaste
    @Published var recentDiagnostics: [String] = []

    private let dependencies: AppDependencies
    private var servicesStarted = false

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
        self.preferences = dependencies.preferencesStore.load()
        self.selectedMode = dependencies.preferencesStore.load().defaultPreset
        refreshPermissions()
        refreshFrontmostTarget()
    }

    static func live() -> AppModel {
        AppModel(dependencies: .live())
    }

    func startServicesIfNeeded() {
        guard !servicesStarted else { return }
        servicesStarted = true

        do {
            try dependencies.hotkeyService.start { [weak self] in
                Task { @MainActor in
                    self?.toggleRecording()
                }
            }
            hotkeyRegistered = true
            lastStatusMessage = "Ready. Press Option+Space to record."
            addDiagnostic("Services started. Hotkey registered: Option+Space.")
        } catch {
            hotkeyRegistered = false
            lastError = error.localizedDescription
            lastStatusMessage = "Hotkey unavailable. Menu controls still work."
            addDiagnostic("Hotkey registration failed: \(error.localizedDescription)")
        }
    }

    func refreshPermissions() {
        microphonePermissionGranted = dependencies.permissionsService.hasMicrophonePermission
        speechRecognitionPermissionGranted = dependencies.permissionsService.hasSpeechRecognitionPermission
        accessibilityPermissionGranted = dependencies.permissionsService.hasAccessibilityPermission
    }

    func requestAccessibilityPermission() {
        dependencies.permissionsService.requestAccessibilityPermission()
        refreshPermissions()
        addDiagnostic("Requested accessibility permission.")
    }

    func requestMicrophonePermission() {
        Task {
            _ = await dependencies.permissionsService.requestMicrophonePermission()
            refreshPermissions()
            addDiagnostic("Requested microphone permission. Granted: \(microphonePermissionGranted).")
        }
    }

    func requestSpeechRecognitionPermission() {
        Task {
            _ = await dependencies.permissionsService.requestSpeechRecognitionPermission()
            refreshPermissions()
            addDiagnostic("Requested speech recognition permission. Granted: \(speechRecognitionPermissionGranted).")
        }
    }

    func refreshFrontmostTarget() {
        let resolvedTarget = dependencies.targetResolver.resolveFrontmostTarget(
            appPresetMappings: preferences.appPresetMappings
        )

        frontmostTarget = resolvedTarget
        isKnownTarget = resolvedTarget?.resolvedMode != nil

        if let resolvedMode = resolvedTarget?.resolvedMode {
            selectedMode = resolvedMode
        } else {
            selectedMode = preferences.defaultPreset
        }
    }

    func updateDefaultPreset(_ mode: PromptMode) {
        preferences.defaultPreset = mode
        selectedMode = mode
        persistPreferences()
    }

    func saveCurrentAppPresetMapping() {
        guard let target = frontmostTarget else { return }
        preferences.appPresetMappings[target.bundleIdentifier] = selectedMode
        persistPreferences()
        refreshFrontmostTarget()
        lastStatusMessage = "Saved preset for \(target.displayName)."
    }

    func updateCorrectionDictionary(from rawText: String) {
        let lines = rawText
            .split(separator: "\n")
            .map { String($0) }
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        var dictionary: [String: String] = [:]

        for line in lines {
            let parts = line.split(separator: "=", maxSplits: 1).map { String($0) }
            guard parts.count == 2 else { continue }

            let source = parts[0].trimmingCharacters(in: .whitespacesAndNewlines)
            let replacement = parts[1].trimmingCharacters(in: .whitespacesAndNewlines)

            if !source.isEmpty && !replacement.isEmpty {
                dictionary[source] = replacement
            }
        }

        preferences.correctionDictionary = dictionary
        persistPreferences()
        lastStatusMessage = "Updated correction dictionary."
    }

    func correctionDictionaryText() -> String {
        preferences.correctionDictionary
            .sorted { $0.key.localizedCaseInsensitiveCompare($1.key) == .orderedAscending }
            .map { "\($0.key)=\($0.value)" }
            .joined(separator: "\n")
    }

    func toggleRecording() {
        Task {
            if isRecording {
                await stopRecordingAndProcess()
            } else {
                await startRecording()
            }
        }
    }

    func startRecording() async {
        guard !isRecording else { return }

        do {
            try await ensureCapturePermissions()
            refreshFrontmostTarget()
            addDiagnostic("Starting recording. Target: \(frontmostTarget?.displayName ?? "Unknown").")
            try await dependencies.audioCaptureService.startCapture()
            isRecording = true
            lastStatusMessage = "Recording... Press the hotkey again or use Stop Recording."
            lastError = nil
            addDiagnostic("Recording started.")
        } catch {
            isRecording = false
            lastError = error.localizedDescription
            lastStatusMessage = "Could not start recording: \(error.localizedDescription)"
            addDiagnostic("Start recording failed: \(error.localizedDescription)")
        }
    }

    func stopRecordingAndProcess() async {
        guard isRecording else { return }

        isRecording = false
        isProcessing = true
        lastStatusMessage = "Transcribing..."
        addDiagnostic("Stopping recording and starting processing.")

        do {
            let audioFileURL = try await dependencies.audioCaptureService.stopCapture()
            addDiagnostic("Audio capture saved to \(audioFileURL.lastPathComponent).")
            let transcript = try await dependencies.transcriptionService.transcribe(audioFileURL: audioFileURL)
            transcriptDraft = transcript
            addDiagnostic("Transcription succeeded with \(transcript.count) characters.")
            refreshFrontmostTarget()
            generatePrompt()

            latestReviewDecision = dependencies.reviewDecisionService.evaluate(
                transcript: transcriptDraft,
                generatedPrompt: generatedPrompt,
                target: frontmostTarget,
                accessibilityPermissionGranted: accessibilityPermissionGranted
            )

            if latestReviewDecision.shouldAutoPaste {
                addDiagnostic("Auto-paste approved.")
                pastePrompt()
            } else {
                lastStatusMessage = reviewReadyMessage()
                addDiagnostic("Review required: \(reviewReasonMessages().joined(separator: " | "))")
            }
        } catch {
            lastError = error.localizedDescription
            lastStatusMessage = "Processing failed: \(error.localizedDescription)"
            addDiagnostic("Processing failed: \(error.localizedDescription)")
        }

        isProcessing = false
    }

    func generatePrompt() {
        do {
            let correctedTranscript = applyCorrections(to: transcriptDraft)
            let mode = resolvedMode()

            generatedPrompt = try dependencies.promptRewriteService.rewrite(
                transcript: correctedTranscript,
                mode: mode,
                target: frontmostTarget
            )

            latestReviewDecision = dependencies.reviewDecisionService.evaluate(
                transcript: transcriptDraft,
                generatedPrompt: generatedPrompt,
                target: frontmostTarget,
                accessibilityPermissionGranted: accessibilityPermissionGranted
            )

            if let target = frontmostTarget?.displayName {
                lastStatusMessage = "Prepared \(mode.displayName) prompt for \(target)."
            } else {
                lastStatusMessage = "Prepared \(mode.displayName) prompt."
            }

            lastError = nil
            addDiagnostic("Prompt generated in \(mode.displayName) mode.")
        } catch {
            generatedPrompt = ""
            lastError = error.localizedDescription
            lastStatusMessage = "Prompt generation failed: \(error.localizedDescription)"
            addDiagnostic("Prompt generation failed: \(error.localizedDescription)")
        }
    }

    func copyPrompt() {
        guard !generatedPrompt.isEmpty else { return }

        do {
            try dependencies.pasteService.copyToClipboard(generatedPrompt)
            lastStatusMessage = "Copied prompt to clipboard."
            lastError = nil
            addDiagnostic("Copied generated prompt to clipboard.")
        } catch {
            lastError = error.localizedDescription
            lastStatusMessage = "Copy failed: \(error.localizedDescription)"
            addDiagnostic("Copy failed: \(error.localizedDescription)")
        }
    }

    func pastePrompt() {
        guard !generatedPrompt.isEmpty else { return }

        do {
            try dependencies.pasteService.paste(generatedPrompt)
            lastStatusMessage = "Pasted prompt into the active app."
            lastError = nil
            addDiagnostic("Paste succeeded.")
        } catch {
            lastError = error.localizedDescription
            lastStatusMessage = "Paste failed: \(error.localizedDescription)"
            addDiagnostic("Paste failed: \(error.localizedDescription)")
        }
    }

    func runSafeDefaultFlow() {
        refreshPermissions()
        refreshFrontmostTarget()
        generatePrompt()

        latestReviewDecision = dependencies.reviewDecisionService.evaluate(
            transcript: transcriptDraft,
            generatedPrompt: generatedPrompt,
            target: frontmostTarget,
            accessibilityPermissionGranted: accessibilityPermissionGranted
        )

        guard latestReviewDecision.shouldAutoPaste else {
            lastStatusMessage = reviewReadyMessage()
            return
        }

        pastePrompt()
    }

    func stubbedRoadmapStatus() -> [String] {
        var items = [
            "App shell scaffolded",
            "Deterministic rewrite modes scaffolded",
            "Frontmost app detection scaffolded",
            "Accessibility-based paste service scaffolded",
        ]

        if hotkeyRegistered {
            items.append("Global hotkey wired")
        } else {
            items.append("Global hotkey unavailable")
        }

        if isRecording {
            items.append("Recording live audio now")
        } else {
            items.append("Local audio capture wired")
        }

        if speechRecognitionPermissionGranted {
            items.append("On-device transcription wired")
        } else {
            items.append("Speech permission still needed for transcription")
        }

        if latestReviewDecision.shouldAutoPaste {
            items.append("Current output eligible for auto-paste")
        } else if !latestReviewDecision.reasons.isEmpty {
            items.append("Current output gated for review")
        }

        return items
    }

    func reviewReasonMessages() -> [String] {
        latestReviewDecision.reasons.map(\.message)
    }

    func permissionChecklist() -> [String] {
        var items: [String] = []

        if !microphonePermissionGranted {
            items.append("Grant microphone access.")
        }

        if !speechRecognitionPermissionGranted {
            items.append("Grant speech recognition access.")
        }

        if !accessibilityPermissionGranted {
            items.append("Grant accessibility access for auto-paste.")
        }

        return items
    }

    func clearDiagnostics() {
        recentDiagnostics = []
        addDiagnostic("Diagnostics cleared.")
    }

    private func applyCorrections(to transcript: String) -> String {
        var corrected = transcript

        for (source, replacement) in preferences.correctionDictionary {
            corrected = corrected.replacingOccurrences(
                of: source,
                with: replacement,
                options: [.caseInsensitive, .diacriticInsensitive]
            )
        }

        return corrected
    }

    private func resolvedMode() -> PromptMode {
        if let resolved = frontmostTarget?.resolvedMode {
            return resolved
        }

        return selectedMode
    }

    private func ensureCapturePermissions() async throws {
        let microphoneGranted: Bool

        if microphonePermissionGranted {
            microphoneGranted = true
        } else {
            microphoneGranted = await dependencies.permissionsService.requestMicrophonePermission()
        }

        let speechGranted: Bool

        if speechRecognitionPermissionGranted {
            speechGranted = true
        } else {
            speechGranted = await dependencies.permissionsService.requestSpeechRecognitionPermission()
        }

        refreshPermissions()

        guard microphoneGranted else {
            throw CaptureFlowError.microphonePermissionDenied
        }

        guard speechGranted else {
            throw CaptureFlowError.speechRecognitionPermissionDenied
        }
    }

    private func persistPreferences() {
        dependencies.preferencesStore.save(preferences)
    }

    private func reviewReadyMessage() -> String {
        if latestReviewDecision.reasons.isEmpty {
            return "Prompt ready for review before paste."
        }

        let firstReason = latestReviewDecision.reasons[0].message
        return "Review before paste: \(firstReason)"
    }

    private func addDiagnostic(_ message: String) {
        let timestamp = Date.now.formatted(date: .omitted, time: .standard)
        recentDiagnostics.insert("[\(timestamp)] \(message)", at: 0)
        recentDiagnostics = Array(recentDiagnostics.prefix(12))
        print("SpeechToPrompt:", message)
    }
}

enum CaptureFlowError: LocalizedError {
    case microphonePermissionDenied
    case speechRecognitionPermissionDenied

    var errorDescription: String? {
        switch self {
        case .microphonePermissionDenied:
            return "Microphone permission is required before recording can start."
        case .speechRecognitionPermissionDenied:
            return "Speech recognition permission is required before transcription can run."
        }
    }
}
