import Foundation

protocol AudioCaptureService {
    func startCapture() async throws
    func stopCapture() async throws -> URL
}

