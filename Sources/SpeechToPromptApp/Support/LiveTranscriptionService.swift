import Foundation
import Speech

struct LiveTranscriptionService: TranscriptionService {
    private let locale: Locale

    init(locale: Locale = .autoupdatingCurrent) {
        self.locale = locale
    }

    func transcribe(audioFileURL: URL) async throws -> String {
        guard let recognizer = SFSpeechRecognizer(locale: locale) else {
            throw TranscriptionError.recognizerUnavailable
        }

        if recognizer.supportsOnDeviceRecognition {
            do {
                return try await recognize(
                    with: recognizer,
                    audioFileURL: audioFileURL,
                    requiresOnDeviceRecognition: true
                )
            } catch {
                if shouldFallbackToServerRecognition(for: error) {
                    return try await recognize(
                        with: recognizer,
                        audioFileURL: audioFileURL,
                        requiresOnDeviceRecognition: false
                    )
                }

                throw error
            }
        }

        return try await recognize(
            with: recognizer,
            audioFileURL: audioFileURL,
            requiresOnDeviceRecognition: false
        )
    }

    private func recognize(
        with recognizer: SFSpeechRecognizer,
        audioFileURL: URL,
        requiresOnDeviceRecognition: Bool
    ) async throws -> String {
        let request = SFSpeechURLRecognitionRequest(url: audioFileURL)
        request.requiresOnDeviceRecognition = requiresOnDeviceRecognition
        request.shouldReportPartialResults = false

        return try await withCheckedThrowingContinuation { continuation in
            let state = ContinuationState()

            var task: SFSpeechRecognitionTask?
            task = recognizer.recognitionTask(with: request) { result, error in
                if let error {
                    if state.tryFinish() {
                        continuation.resume(throwing: error)
                    }
                    task?.cancel()
                    return
                }

                guard let result, result.isFinal else {
                    return
                }

                let text = result.bestTranscription.formattedString.trimmingCharacters(in: .whitespacesAndNewlines)

                if state.tryFinish() {
                    if text.isEmpty {
                        continuation.resume(throwing: TranscriptionError.emptyResult)
                    } else {
                        continuation.resume(returning: text)
                    }
                }

                task?.cancel()
            }
        }
    }

    private func shouldFallbackToServerRecognition(for error: Error) -> Bool {
        let description = error.localizedDescription.lowercased()

        return description.contains("asset")
            || description.contains("on-device")
            || description.contains("offline")
            || description.contains("local speech recognition")
    }
}

private final class ContinuationState: @unchecked Sendable {
    private let lock = NSLock()
    private var finished = false

    func tryFinish() -> Bool {
        lock.lock()
        defer { lock.unlock() }

        guard !finished else { return false }
        finished = true
        return true
    }
}

enum TranscriptionError: LocalizedError {
    case recognizerUnavailable
    case emptyResult

    var errorDescription: String? {
        switch self {
        case .recognizerUnavailable:
            return "The system speech recognizer is unavailable for the selected locale."
        case .emptyResult:
            return "Speech recognition completed but did not produce any text."
        }
    }
}
