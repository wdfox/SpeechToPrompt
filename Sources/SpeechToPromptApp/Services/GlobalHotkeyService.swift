import Foundation

protocol GlobalHotkeyService {
    func start(handler: @escaping @Sendable () -> Void) throws
    func stop()
}
