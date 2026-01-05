import AVFoundation
import Foundation
import Combine

// Publicador global de niveles de audio
class AudioLevelPublisher: ObservableObject {
    static let shared = AudioLevelPublisher()
    static let barCount = 40
    @Published var level: Float = 0
    @Published var levels: [Float] = Array(repeating: 0, count: barCount)

    func update(_ newLevel: Float) {
        DispatchQueue.main.async {
            self.level = newLevel
            self.levels.removeFirst()
            self.levels.append(newLevel)
        }
    }

    func reset() {
        DispatchQueue.main.async {
            self.level = 0
            self.levels = Array(repeating: 0, count: AudioLevelPublisher.barCount)
        }
    }
}

actor AudioRecorder {
    private var audioEngine: AVAudioEngine?
    private var audioFile: AVAudioFile?
    private var recordingURL: URL?

    private let sampleRate: Double = 16000
    private let channels: AVAudioChannelCount = 1

    func requestPermission() async -> Bool {
        await withCheckedContinuation { continuation in
            AVCaptureDevice.requestAccess(for: .audio) { granted in
                continuation.resume(returning: granted)
            }
        }
    }

    func startRecording() throws {
        let engine = AVAudioEngine()
        let inputNode = engine.inputNode
        let inputFormat = inputNode.outputFormat(forBus: 0)

        guard let outputFormat = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: sampleRate,
            channels: channels,
            interleaved: false
        ) else {
            throw AudioError.formatCreationFailed
        }

        guard let converter = AVAudioConverter(from: inputFormat, to: outputFormat) else {
            throw AudioError.formatCreationFailed
        }

        let tempDir = FileManager.default.temporaryDirectory
        let fileName = "voicetype_\(UUID().uuidString).wav"
        let fileURL = tempDir.appendingPathComponent(fileName)

        let fileSettings: [String: Any] = [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVSampleRateKey: sampleRate,
            AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false,
            AVLinearPCMIsBigEndianKey: false
        ]

        let audioFile = try AVAudioFile(forWriting: fileURL, settings: fileSettings)

        inputNode.installTap(onBus: 0, bufferSize: 4096, format: inputFormat) { buffer, _ in
            // Calcular nivel de audio (RMS)
            if let channelData = buffer.floatChannelData?[0] {
                let frameLength = Int(buffer.frameLength)
                var sum: Float = 0
                for i in 0..<frameLength {
                    let sample = channelData[i]
                    sum += sample * sample
                }
                let rms = sqrt(sum / Float(frameLength))
                let level = min(1.0, rms * 5) // Normalizar y amplificar
                AudioLevelPublisher.shared.update(level)
            }

            let frameCapacity = AVAudioFrameCount(
                Double(buffer.frameLength) * outputFormat.sampleRate / buffer.format.sampleRate
            )

            guard let convertedBuffer = AVAudioPCMBuffer(
                pcmFormat: outputFormat,
                frameCapacity: frameCapacity
            ) else { return }

            var error: NSError?
            let status = converter.convert(to: convertedBuffer, error: &error) { _, outStatus in
                outStatus.pointee = .haveData
                return buffer
            }

            if status != .error, error == nil {
                try? audioFile.write(from: convertedBuffer)
            }
        }

        engine.prepare()
        try engine.start()

        self.audioEngine = engine
        self.audioFile = audioFile
        self.recordingURL = fileURL
    }

    func stopRecording() throws -> URL {
        audioEngine?.inputNode.removeTap(onBus: 0)
        audioEngine?.stop()
        audioEngine = nil

        // Reset niveles de audio
        AudioLevelPublisher.shared.reset()

        guard let url = recordingURL else {
            throw AudioError.noRecordingURL
        }

        audioFile = nil
        recordingURL = nil

        return url
    }
}

enum AudioError: LocalizedError {
    case formatCreationFailed
    case noRecordingURL
    case permissionDenied

    var errorDescription: String? {
        switch self {
        case .formatCreationFailed:
            return "Error al crear formato de audio"
        case .noRecordingURL:
            return "No hay URL de grabación"
        case .permissionDenied:
            return "Permiso de micrófono denegado"
        }
    }
}
