import Foundation
import Carbon.HIToolbox
import CoreGraphics
import AppKit

final class KeyboardSimulator {
    static var targetApp: NSRunningApplication?

    static func captureTargetApp() {
        targetApp = NSWorkspace.shared.frontmostApplication
    }

    static func hasAccessibilityPermission() -> Bool {
        return AXIsProcessTrusted()
    }

    static func requestAccessibilityPermission() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        AXIsProcessTrustedWithOptions(options as CFDictionary)
    }

    func typeText(_ text: String) throws {
        do {
            try pasteText(text)
        } catch {
            if !KeyboardSimulator.hasAccessibilityPermission() {
                KeyboardSimulator.requestAccessibilityPermission()
                throw KeyboardError.noAccessibilityPermission
            }
            throw error
        }
    }

    private func pasteText(_ text: String) throws {
        let pasteboard = NSPasteboard.general

        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)

        // Pausa para que el pasteboard se actualice
        usleep(100000) // 100ms

        // Activar la app donde estaba el cursor cuando se empezó a grabar
        if let targetApp = KeyboardSimulator.targetApp {
            targetApp.activate(options: [.activateIgnoringOtherApps, .activateAllWindows])

            // Esperar a que la app realmente tome el foco
            var attempts = 0
            while NSWorkspace.shared.frontmostApplication?.processIdentifier != targetApp.processIdentifier && attempts < 10 {
                usleep(50000) // 50ms
                attempts += 1
            }
            usleep(100000) // 100ms adicional para estabilidad
        }

        // Simular Cmd+V
        let source = CGEventSource(stateID: .hidSystemState)

        guard let keyDown = CGEvent(keyboardEventSource: source, virtualKey: UInt16(kVK_ANSI_V), keyDown: true),
              let keyUp = CGEvent(keyboardEventSource: source, virtualKey: UInt16(kVK_ANSI_V), keyDown: false) else {
            throw KeyboardError.eventCreationFailed
        }

        keyDown.flags = .maskCommand
        keyUp.flags = .maskCommand

        keyDown.post(tap: .cghidEventTap)
        usleep(50000)
        keyUp.post(tap: .cghidEventTap)

        // Esperar a que se pegue
        usleep(150000) // 150ms
    }
}

enum KeyboardError: LocalizedError {
    case noAccessibilityPermission
    case eventCreationFailed

    var errorDescription: String? {
        switch self {
        case .noAccessibilityPermission:
            return "Se requiere permiso de Accesibilidad. Habilitar en Ajustes del Sistema > Privacidad y Seguridad > Accesibilidad"
        case .eventCreationFailed:
            return "Error al crear evento de teclado"
        }
    }
}
