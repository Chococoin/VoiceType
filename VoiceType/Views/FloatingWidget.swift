import SwiftUI
import AppKit

class FloatingWidgetController: ObservableObject {
    static let shared = FloatingWidgetController()

    private var window: NSWindow?
    @Published var isVisible = false

    func show() {
        if window == nil {
            createWindow()
        }
        window?.orderFront(nil)
        isVisible = true
    }

    func hide() {
        window?.orderOut(nil)
        isVisible = false
    }

    func toggle() {
        if isVisible {
            hide()
        } else {
            show()
        }
    }

    private func createWindow() {
        let contentView = FloatingWidgetView()

        let hostingView = NSHostingView(rootView: contentView)
        hostingView.frame = NSRect(x: 0, y: 0, width: 340, height: 160)

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 340, height: 160),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        window.contentView = hostingView
        window.isOpaque = false
        window.backgroundColor = .clear
        window.level = .floating
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.isMovableByWindowBackground = true
        window.hasShadow = true

        // Posicionar en esquina superior derecha
        if let screen = NSScreen.main {
            let screenFrame = screen.visibleFrame
            let x = screenFrame.maxX - 360
            let y = screenFrame.maxY - 180
            window.setFrameOrigin(NSPoint(x: x, y: y))
        }

        self.window = window
    }
}

// Vista de forma de onda animada
struct WaveformView: View {
    @ObservedObject var audioLevel = AudioLevelPublisher.shared
    let barSpacing: CGFloat = 2

    var body: some View {
        HStack(spacing: barSpacing) {
            ForEach(0..<AudioLevelPublisher.barCount, id: \.self) { index in
                WaveformBar(level: audioLevel.levels[index])
            }
        }
        .frame(height: 40)
        .padding(.horizontal, 16)
    }
}

struct WaveformBar: View {
    let level: Float
    private let minHeight: CGFloat = 3
    private let maxHeight: CGFloat = 36

    var body: some View {
        RoundedRectangle(cornerRadius: 1.5)
            .fill(Color.white.opacity(0.9))
            .frame(width: 3, height: barHeight)
            .animation(.easeOut(duration: 0.1), value: level)
    }

    private var barHeight: CGFloat {
        let height = minHeight + CGFloat(level) * (maxHeight - minHeight)
        return max(minHeight, min(maxHeight, height))
    }
}

struct FloatingWidgetView: View {
    @StateObject private var appState = AppState.shared

    var body: some View {
        VStack(spacing: 8) {
            // Header con drag handle
            HStack {
                Image(systemName: "waveform")
                    .foregroundColor(.white.opacity(0.7))
                Text("VoiceType")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.white.opacity(0.9))
                Spacer()

                // Estado
                Circle()
                    .fill(statusColor)
                    .frame(width: 8, height: 8)
            }
            .padding(.horizontal, 12)
            .padding(.top, 8)

            // Forma de onda cuando está grabando
            if appState.isRecording {
                WaveformView()
                    .transition(.opacity.combined(with: .scale(scale: 0.8)))
            }

            // Botón de grabación
            Button {
                Task {
                    await appState.toggleRecording()
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: appState.isRecording ? "stop.fill" : "mic.fill")
                        .font(.system(size: 16))
                    Text(buttonText)
                        .font(.system(size: 13, weight: .medium))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(buttonColor)
                .foregroundColor(.white)
                .cornerRadius(8)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 12)

            // Texto de estado
            Text(appState.statusText)
                .font(.caption2)
                .foregroundColor(.white.opacity(0.6))
                .padding(.bottom, 8)
        }
        .frame(width: 340, height: appState.isRecording ? 160 : 120)
        .animation(.easeInOut(duration: 0.2), value: appState.isRecording)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.white.opacity(0.2), lineWidth: 1)
                )
        )
        .environment(\.colorScheme, .dark)
    }

    private var statusColor: Color {
        switch appState.status {
        case .idle: return .green
        case .recording: return .red
        case .processing: return .orange
        case .typing: return .blue
        case .error: return .red
        }
    }

    private var buttonColor: Color {
        appState.isRecording ? .red : .blue
    }

    private var buttonText: String {
        switch appState.status {
        case .idle: return "Grabar (⌘⇧R)"
        case .recording: return "Detener"
        case .processing: return "Transcribiendo..."
        case .typing: return "Escribiendo..."
        case .error: return "Reintentar"
        }
    }
}
