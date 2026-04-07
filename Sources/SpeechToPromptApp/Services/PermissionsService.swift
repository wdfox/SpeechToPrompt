import Foundation

protocol PermissionsService {
    var hasMicrophonePermission: Bool { get }
    var hasSpeechRecognitionPermission: Bool { get }
    var hasAccessibilityPermission: Bool { get }

    func requestMicrophonePermission() async -> Bool
    func requestSpeechRecognitionPermission() async -> Bool
    func requestAccessibilityPermission()
}
