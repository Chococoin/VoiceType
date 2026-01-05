import SwiftUI

@main
struct VoiceTypeApp: App {
    @StateObject private var appState = AppState.shared
    @StateObject private var widgetController = FloatingWidgetController.shared

    init() {
        // Configurar hotkey global al iniciar
        HotKeyManager.shared.onHotKeyPressed = {
            Task { @MainActor in
                await AppState.shared.toggleRecording()
            }
        }

        // Mostrar widget al iniciar
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            FloatingWidgetController.shared.show()
        }
    }

    var body: some Scene {
        MenuBarExtra {
            MenuBarView()
                .environmentObject(appState)
        } label: {
            Image(systemName: appState.menuBarIcon)
                .symbolRenderingMode(.hierarchical)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
                .environmentObject(appState)
        }
    }
}
