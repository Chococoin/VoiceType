import Carbon
import Cocoa
import Combine
import SwiftUI

final class HotKeyManager: ObservableObject {
    static let shared = HotKeyManager()

    private var hotKeyRef: EventHotKeyRef?
    private var eventHandler: EventHandlerRef?
    private var globalMonitor: Any?

    @Published var isEnabled = true

    // Hotkey: Cmd + Shift + R
    private let hotKeyCode: UInt32 = UInt32(kVK_ANSI_R)
    private let hotKeyModifiers: UInt32 = UInt32(cmdKey | shiftKey)

    var onHotKeyPressed: (() -> Void)?

    init() {
        registerHotKey()
        setupGlobalMonitor()
    }

    deinit {
        unregisterHotKey()
        if let monitor = globalMonitor {
            NSEvent.removeMonitor(monitor)
        }
    }

    private func setupGlobalMonitor() {
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self, self.isEnabled else { return }

            let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            let isCmd = flags.contains(.command)
            let isShift = flags.contains(.shift)
            let isR = event.keyCode == UInt16(kVK_ANSI_R)

            if isCmd && isShift && isR {
                self.handleHotKey()
            }
        }
    }

    private func registerHotKey() {
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))

        let status = InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, userData -> OSStatus in
                guard let userData = userData else { return OSStatus(eventNotHandledErr) }
                let manager = Unmanaged<HotKeyManager>.fromOpaque(userData).takeUnretainedValue()
                manager.handleHotKey()
                return noErr
            },
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            &eventHandler
        )

        guard status == noErr else {
            print("Error instalando event handler: \(status)")
            return
        }

        var hotKeyID = EventHotKeyID(signature: OSType(0x564F4943), id: 1) // "VOIC"

        let registerStatus = RegisterEventHotKey(
            hotKeyCode,
            hotKeyModifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )

        if registerStatus != noErr {
            print("Error registrando hotkey: \(registerStatus)")
        }
    }

    private func unregisterHotKey() {
        if let hotKeyRef = hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
        }
        if let eventHandler = eventHandler {
            RemoveEventHandler(eventHandler)
        }
    }

    private func handleHotKey() {
        guard isEnabled else { return }
        DispatchQueue.main.async {
            self.onHotKeyPressed?()
        }
    }
}
