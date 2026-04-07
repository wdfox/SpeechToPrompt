import Foundation

enum StubServiceError: LocalizedError {
    case notImplemented(String)

    var errorDescription: String? {
        switch self {
        case .notImplemented(let service):
            return "\(service) is scaffolded but not implemented yet."
        }
    }
}

