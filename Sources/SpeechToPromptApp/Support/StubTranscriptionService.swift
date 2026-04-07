import Foundation

struct StubTranscriptionService: TranscriptionService {
    func transcribe(audioFileURL: URL) async throws -> String {
        throw StubServiceError.notImplemented("Speech transcription")
    }
}

