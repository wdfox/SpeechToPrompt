import Foundation

struct StubAudioCaptureService: AudioCaptureService {
    func startCapture() async throws {
        throw StubServiceError.notImplemented("Audio capture")
    }

    func stopCapture() async throws -> URL {
        throw StubServiceError.notImplemented("Audio capture")
    }
}

