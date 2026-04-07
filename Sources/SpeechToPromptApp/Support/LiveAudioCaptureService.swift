import AVFoundation
import Foundation

final class LiveAudioCaptureService: NSObject, AudioCaptureService {
    private var recorder: AVAudioRecorder?
    private var recordingURL: URL?

    func startCapture() async throws {
        guard recorder == nil else {
            throw AudioCaptureError.alreadyRecording
        }

        let recordingURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("speech-to-prompt-\(UUID().uuidString)")
            .appendingPathExtension("m4a")

        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: 44_100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue,
        ]

        let recorder = try AVAudioRecorder(url: recordingURL, settings: settings)
        recorder.prepareToRecord()

        guard recorder.record() else {
            throw AudioCaptureError.failedToStart
        }

        self.recorder = recorder
        self.recordingURL = recordingURL
    }

    func stopCapture() async throws -> URL {
        guard let recorder, let recordingURL else {
            throw AudioCaptureError.notRecording
        }

        recorder.stop()
        self.recorder = nil
        self.recordingURL = nil
        return recordingURL
    }
}

enum AudioCaptureError: LocalizedError {
    case alreadyRecording
    case failedToStart
    case notRecording

    var errorDescription: String? {
        switch self {
        case .alreadyRecording:
            return "Recording is already in progress."
        case .failedToStart:
            return "Audio recording could not start."
        case .notRecording:
            return "There is no active recording to stop."
        }
    }
}

