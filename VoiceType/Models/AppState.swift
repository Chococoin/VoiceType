import SwiftUI
import Combine

enum RecordingStatus: Equatable {
    case idle
    case recording
    case processing
    case typing
    case error(String)

    static func == (lhs: RecordingStatus, rhs: RecordingStatus) -> Bool {
        switch (lhs, rhs) {
        case (.idle, .idle), (.recording, .recording), (.processing, .processing), (.typing, .typing):
            return true
        case (.error(let a), .error(let b)):
            return a == b
        default:
            return false
        }
    }
}

@MainActor
final class AppState: ObservableObject {
    static let shared = AppState()

    @Published var status: RecordingStatus = .idle
    @Published var showWidget = true
    @Published var lastTranscription: String?
    @Published var recordingDuration: TimeInterval = 0
    @Published var selectedLanguage: String = "es"

    private let audioRecorder = AudioRecorder()
    private let transcriber = WhisperTranscriber()
    private let keyboardSimulator = KeyboardSimulator()

    private var recordingTimer: Timer?
    private let maxRecordingDuration: TimeInterval = 300 // 5 minutos

    var isRecording: Bool {
        if case .recording = status { return true }
        return false
    }

    var menuBarIcon: String {
        switch status {
        case .idle: return "mic"
        case .recording: return "mic.fill"
        case .processing: return "waveform"
        case .typing: return "keyboard"
        case .error: return "exclamationmark.triangle"
        }
    }

    var statusText: String {
        switch status {
        case .idle: return "Listo"
        case .recording: return "Grabando... \(formatDuration(recordingDuration))"
        case .processing: return "Transcribiendo..."
        case .typing: return "Escribiendo..."
        case .error(let msg): return "Error: \(msg)"
        }
    }

    // MARK: - Actions

    func toggleRecording() async {
        if isRecording {
            await stopAndTranscribe()
        } else {
            await startRecording()
        }
    }

    func startRecording() async {
        // Capturar la app activa para volver a ella después
        KeyboardSimulator.captureTargetApp()

        guard await checkPermissions() else { return }

        do {
            try await audioRecorder.startRecording()
            status = .recording
            recordingDuration = 0
            startTimer()

            // Auto-stop después del límite
            Task {
                try? await Task.sleep(nanoseconds: UInt64(maxRecordingDuration * 1_000_000_000))
                if isRecording {
                    await stopAndTranscribe()
                }
            }
        } catch {
            status = .error(error.localizedDescription)
        }
    }

    func stopAndTranscribe() async {
        stopTimer()

        do {
            let audioURL = try await audioRecorder.stopRecording()
            status = .processing

            let transcription = try await transcriber.transcribe(audioURL: audioURL, language: selectedLanguage)
            lastTranscription = transcription

            if !transcription.isEmpty {
                status = .typing
                try keyboardSimulator.typeText(transcription)
            }

            try? FileManager.default.removeItem(at: audioURL)
            status = .idle
        } catch {
            status = .error(error.localizedDescription)
            Task {
                try? await Task.sleep(nanoseconds: 3_000_000_000)
                status = .idle
            }
        }
    }

    // MARK: - Private

    private func checkPermissions() async -> Bool {
        let micStatus = await audioRecorder.requestPermission()
        guard micStatus else {
            status = .error("Permiso de micrófono denegado")
            return false
        }
        // No verificamos accesibilidad aquí - lo haremos al intentar pegar
        return true
    }

    private func startTimer() {
        recordingTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.recordingDuration += 0.1
            }
        }
    }

    private func stopTimer() {
        recordingTimer?.invalidate()
        recordingTimer = nil
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        let ms = Int((duration.truncatingRemainder(dividingBy: 1)) * 10)
        if minutes > 0 {
            return String(format: "%d:%02d.%d", minutes, seconds, ms)
        }
        return String(format: "%d.%d s", seconds, ms)
    }
}
