import SwiftUI

struct MenuBarView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(spacing: 12) {
            // Header
            HStack {
                Text("VoiceType")
                    .font(.headline)
                Spacer()
                StatusBadge(status: appState.status)
            }

            Divider()

            // Botón principal
            RecordingButton()

            // Indicador de grabación
            if appState.isRecording {
                RecordingIndicator(duration: appState.recordingDuration)
            }

            // Última transcripción
            if let lastTranscription = appState.lastTranscription, !lastTranscription.isEmpty {
                LastTranscriptionView(text: lastTranscription)
            }

            Divider()

            // Selector de idioma
            HStack {
                Text("Idioma:")
                    .font(.caption)
                Picker("", selection: $appState.selectedLanguage) {
                    Text("Español").tag("es")
                    Text("English").tag("en")
                    Text("Auto").tag("auto")
                }
                .pickerStyle(.menu)
                .frame(width: 100)
            }

            Divider()

            // Widget toggle
            Button {
                FloatingWidgetController.shared.toggle()
            } label: {
                HStack {
                    Image(systemName: FloatingWidgetController.shared.isVisible ? "eye.slash" : "eye")
                    Text(FloatingWidgetController.shared.isVisible ? "Ocultar Widget" : "Mostrar Widget")
                }
            }
            .buttonStyle(.plain)

            Divider()

            // Acciones
            HStack {
                Text("Cmd+Shift+R")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                Button("Salir") {
                    NSApplication.shared.terminate(nil)
                }
                .buttonStyle(.plain)
                .foregroundColor(.red)
            }
        }
        .padding()
        .frame(width: 280)
    }
}

struct StatusBadge: View {
    let status: RecordingStatus

    var body: some View {
        Text(statusText)
            .font(.caption2)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(statusColor.opacity(0.2))
            .foregroundColor(statusColor)
            .cornerRadius(4)
    }

    private var statusText: String {
        switch status {
        case .idle: return "Listo"
        case .recording: return "Grabando"
        case .processing: return "Procesando"
        case .typing: return "Escribiendo"
        case .error: return "Error"
        }
    }

    private var statusColor: Color {
        switch status {
        case .idle: return .green
        case .recording: return .red
        case .processing: return .orange
        case .typing: return .blue
        case .error: return .red
        }
    }
}

struct RecordingButton: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        Button {
            Task {
                await appState.toggleRecording()
            }
        } label: {
            HStack {
                Image(systemName: appState.isRecording ? "stop.circle.fill" : "mic.circle.fill")
                    .font(.title2)
                Text(appState.isRecording ? "Detener" : "Grabar")
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
        .buttonStyle(.borderedProminent)
        .tint(appState.isRecording ? .red : .blue)
        .disabled(appState.status == .processing || appState.status == .typing)
    }
}

struct RecordingIndicator: View {
    let duration: TimeInterval
    @State private var isAnimating = false

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(.red)
                .frame(width: 10, height: 10)
                .scaleEffect(isAnimating ? 1.2 : 1.0)
                .animation(
                    .easeInOut(duration: 0.5).repeatForever(autoreverses: true),
                    value: isAnimating
                )

            Text("Grabando")
                .foregroundColor(.red)

            Spacer()

            Text(formatDuration(duration))
                .monospacedDigit()
        }
        .font(.caption)
        .onAppear { isAnimating = true }
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        let ms = Int((duration.truncatingRemainder(dividingBy: 1)) * 10)
        return String(format: "%02d:%02d.%d", minutes, seconds, ms)
    }
}

struct LastTranscriptionView: View {
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Última transcripción:")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(text, forType: .string)
                } label: {
                    Image(systemName: "doc.on.doc")
                }
                .buttonStyle(.plain)
                .help("Copiar")
            }

            Text(text)
                .font(.caption)
                .lineLimit(4)
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.secondary.opacity(0.1))
                .cornerRadius(6)
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        Form {
            Section("General") {
                Picker("Idioma predeterminado", selection: $appState.selectedLanguage) {
                    Text("Español").tag("es")
                    Text("English").tag("en")
                    Text("Automático").tag("auto")
                }
            }

            Section("Atajo de teclado") {
                Text("Cmd + Shift + R")
                    .foregroundColor(.secondary)
            }

            Section("Información") {
                LabeledContent("Modelo", value: "whisper-base")
                LabeledContent("Ubicación", value: "~/.whisper/ggml-base.bin")
            }
        }
        .formStyle(.grouped)
        .frame(width: 400, height: 250)
    }
}
