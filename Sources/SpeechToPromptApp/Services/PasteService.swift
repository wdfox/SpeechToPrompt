import Foundation

protocol PasteService {
    func copyToClipboard(_ text: String) throws
    func paste(_ text: String) throws
}

