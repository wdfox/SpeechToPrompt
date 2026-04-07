import Foundation

struct AppDependencies {
    let audioCaptureService: AudioCaptureService
    let transcriptionService: TranscriptionService
    let promptRewriteService: PromptRewriteService
    let targetResolver: TargetResolver
    let pasteService: PasteService
    let permissionsService: PermissionsService
    let hotkeyService: GlobalHotkeyService
    let reviewDecisionService: ReviewDecisionService
    let preferencesStore: AppPreferencesStore

    static func live() -> AppDependencies {
        let preferencesStore = AppPreferencesStore()

        return AppDependencies(
            audioCaptureService: LiveAudioCaptureService(),
            transcriptionService: LiveTranscriptionService(),
            promptRewriteService: DeterministicPromptRewriteService(),
            targetResolver: LiveTargetResolver(),
            pasteService: LivePasteService(),
            permissionsService: LivePermissionsService(),
            hotkeyService: LiveGlobalHotkeyService(),
            reviewDecisionService: DefaultReviewDecisionService(),
            preferencesStore: preferencesStore
        )
    }
}
