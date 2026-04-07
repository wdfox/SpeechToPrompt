import Carbon
import Foundation

private enum HotkeyConstants {
    static let hotkeyID: UInt32 = 1
    static let keyCode: UInt32 = UInt32(kVK_Space)
    static let modifiers: UInt32 = UInt32(optionKey)
    static let signature: OSType = 0x53505450 // SPTP
}

private var sharedHotkeyHandler: (@Sendable () -> Void)?

private func hotkeyEventHandler(
    _ nextHandler: EventHandlerCallRef?,
    _ event: EventRef?,
    _ userData: UnsafeMutableRawPointer?
) -> OSStatus {
    guard let event else { return OSStatus(eventNotHandledErr) }

    var hotKeyID = EventHotKeyID()
    let status = GetEventParameter(
        event,
        EventParamName(kEventParamDirectObject),
        EventParamType(typeEventHotKeyID),
        nil,
        MemoryLayout<EventHotKeyID>.size,
        nil,
        &hotKeyID
    )

    guard
        status == noErr,
        hotKeyID.signature == HotkeyConstants.signature,
        hotKeyID.id == HotkeyConstants.hotkeyID
    else {
        return OSStatus(eventNotHandledErr)
    }

    DispatchQueue.main.async {
        sharedHotkeyHandler?()
    }

    return noErr
}

final class LiveGlobalHotkeyService: GlobalHotkeyService {
    private var eventHandlerRef: EventHandlerRef?
    private var hotKeyRef: EventHotKeyRef?

    func start(handler: @escaping @Sendable () -> Void) throws {
        stop()
        sharedHotkeyHandler = handler

        var eventSpec = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        let installStatus = InstallEventHandler(
            GetApplicationEventTarget(),
            hotkeyEventHandler,
            1,
            &eventSpec,
            nil,
            &eventHandlerRef
        )

        guard installStatus == noErr else {
            throw GlobalHotkeyError.installFailed(status: installStatus)
        }

        let hotKeyID = EventHotKeyID(signature: HotkeyConstants.signature, id: HotkeyConstants.hotkeyID)
        let registerStatus = RegisterEventHotKey(
            HotkeyConstants.keyCode,
            HotkeyConstants.modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )

        guard registerStatus == noErr else {
            stop()
            throw GlobalHotkeyError.registrationFailed(status: registerStatus)
        }
    }

    func stop() {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
            self.hotKeyRef = nil
        }

        if let eventHandlerRef {
            RemoveEventHandler(eventHandlerRef)
            self.eventHandlerRef = nil
        }

        sharedHotkeyHandler = nil
    }
}

enum GlobalHotkeyError: LocalizedError {
    case installFailed(status: OSStatus)
    case registrationFailed(status: OSStatus)

    var errorDescription: String? {
        switch self {
        case .installFailed(let status):
            return "The app could not install the global hotkey handler. OSStatus: \(status)."
        case .registrationFailed(let status):
            return "The app could not register Option+Space. OSStatus: \(status)."
        }
    }
}
