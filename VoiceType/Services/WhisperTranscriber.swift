import Foundation

actor WhisperTranscriber {
    private let whisperPath: String
    private let modelPath: String

    init() {
        // Buscar primero en el bundle de la app, luego en ubicaciones externas
        if let bundledWhisper = Bundle.main.path(forResource: "whisper-cli", ofType: nil) {
            self.whisperPath = bundledWhisper
        } else {
            self.whisperPath = "/opt/homebrew/bin/whisper-cli"
        }

        if let bundledModel = Bundle.main.path(forResource: "ggml-medium", ofType: "bin") {
            self.modelPath = bundledModel
        } else {
            self.modelPath = NSString(string: "~/.whisper/ggml-medium.bin").expandingTildeInPath
        }
    }

    func transcribe(audioURL: URL, language: String = "es") async throws -> String {
        // Verificar que whisper-cli existe
        guard FileManager.default.fileExists(atPath: whisperPath) else {
            throw TranscriptionError.whisperNotFound
        }

        // Verificar que el modelo existe
        guard FileManager.default.fileExists(atPath: modelPath) else {
            throw TranscriptionError.modelNotFound
        }

        // Hacer ejecutable el binario si está en el bundle
        if whisperPath.contains(".app/") {
            try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: whisperPath)
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: whisperPath)

        process.arguments = [
            "-m", modelPath,
            "-f", audioURL.path,
            "-l", language,
            "-t", "8",
            "--no-timestamps",
            "-np"
        ]

        let outputPipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = errorPipe

        try process.run()
        process.waitUntilExit()

        guard process.terminationStatus == 0 else {
            let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
            let errorString = String(data: errorData, encoding: .utf8) ?? "Error desconocido"
            throw TranscriptionError.whisperFailed(errorString)
        }

        let outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
        let rawOutput = String(data: outputData, encoding: .utf8) ?? ""

        return rawOutput
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && !$0.hasPrefix("[") }
            .joined(separator: " ")
    }
}

enum TranscriptionError: LocalizedError {
    case whisperFailed(String)
    case whisperNotFound
    case modelNotFound
    case audioFileNotFound

    var errorDescription: String? {
        switch self {
        case .whisperFailed(let message):
            return "Transcripción falló: \(message)"
        case .whisperNotFound:
            return "whisper-cli no encontrado"
        case .modelNotFound:
            return "Modelo de transcripción no encontrado"
        case .audioFileNotFound:
            return "Archivo de audio no encontrado"
        }
    }
}
