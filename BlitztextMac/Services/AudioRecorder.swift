import AVFoundation
import Observation

@Observable
final class AudioRecorder {
    /// Wird vor jedem Start aus den Einstellungen gesetzt.
    @ObservationIgnored static var selection = MicrophoneSelection()

    var isRecording = false
    var recordingURL: URL?
    var errorMessage: String?
    var audioLevel: Float = 0
    var lastRecordingDuration: TimeInterval = 0
    /// Gesetzt, solange das Mikrofon noch keinen Ton liefert.
    var waitingText: String?

    /// Meldet einen Fehler, der erst nach dem Start auftritt.
    @ObservationIgnored var onFailure: ((String) -> Void)?

    /// So lange darf ein Mikrofon brauchen, bevor das nächste versucht wird.
    private static let connectionTimeout: TimeInterval = 6
    /// Das interne Mikrofon ist schneller da, dann soll kein Hinweis aufblitzen.
    private static let waitingTextDelay: TimeInterval = 0.35

    @ObservationIgnored private var capture: MicrophoneCapture?
    @ObservationIgnored private var currentFileURL: URL?
    @ObservationIgnored private var device: AudioInputDevice?
    @ObservationIgnored private var isMicrophoneReady = false

    /// Text für eine Aufnahme ohne brauchbaren Ton.
    var emptyRecordingMessage: String {
        guard !isMicrophoneReady, let device else { return "Keine Aufnahme erkannt." }
        return "Mikrofon war noch nicht bereit (\(device.shortName))."
    }

    func startRecording() {
        errorMessage = nil
        lastRecordingDuration = 0
        recordingURL = nil
        removeCurrentFile()

        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .denied, .restricted:
            errorMessage = "Mikrofon ist nicht erlaubt. Bitte in den Systemeinstellungen unter Datenschutz & Sicherheit freigeben."
            return
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .audio) { _ in }
            errorMessage = "Bitte Mikrofon erlauben. Danach nochmal aufnehmen."
            return
        default:
            break
        }

        let candidates = Self.selection.currentCandidates()
        guard !candidates.isEmpty else {
            errorMessage = LidState.isClosed
                ? "Kein iPhone in Reichweite. Bei geschlossenem Deckel ist das MacBook-Mikrofon aus."
                : "Kein Mikrofon gefunden."
            return
        }

        isRecording = true
        record(with: candidates[...])
    }

    func stopRecording() {
        lastRecordingDuration = capture?.finish() ?? 0
        capture = nil
        isRecording = false
        waitingText = nil
        audioLevel = 0
        recordingURL = currentFileURL
        currentFileURL = nil
    }

    func discardRecording() {
        if let recordingURL {
            try? FileManager.default.removeItem(at: recordingURL)
            self.recordingURL = nil
        }
        removeCurrentFile()
    }

    private func record(with candidates: ArraySlice<AudioInputDevice>) {
        guard let device = candidates.first else {
            stopRecording()
            discardRecording()
            onFailure?("Mikrofon antwortet nicht. Bitte nochmal versuchen.")
            return
        }

        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("blitztext-\(UUID().uuidString).m4a")
        let capture = MicrophoneCapture(deviceID: device.id, fileURL: fileURL)
        self.capture = capture
        self.device = device
        currentFileURL = fileURL
        isMicrophoneReady = false

        capture.onReady = { [weak self, weak capture] in
            guard let self, let capture, self.capture === capture else { return }
            self.isMicrophoneReady = true
            self.waitingText = nil
        }
        capture.onLevel = { [weak self, weak capture] level in
            guard let self, let capture, self.capture === capture else { return }
            self.audioLevel = level
        }
        capture.onFailure = { [weak self, weak capture] in
            guard let self, let capture, self.capture === capture else { return }
            self.tryNext(after: capture, remaining: candidates.dropFirst())
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + Self.waitingTextDelay) { [weak self, weak capture] in
            guard let self, let capture, self.capture === capture, !self.isMicrophoneReady else { return }
            self.waitingText = "Verbinde \(device.shortName) \u{2026}"
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.connectionTimeout) { [weak self, weak capture] in
            guard let self, let capture, self.capture === capture, !self.isMicrophoneReady else { return }
            self.tryNext(after: capture, remaining: candidates.dropFirst())
        }

        capture.start()
    }

    private func tryNext(after capture: MicrophoneCapture, remaining: ArraySlice<AudioInputDevice>) {
        _ = capture.finish()
        self.capture = nil
        waitingText = nil
        removeCurrentFile()
        // Nach den ersten Wörtern nicht stillschweigend neu beginnen.
        record(with: isMicrophoneReady ? [] : remaining)
    }

    private func removeCurrentFile() {
        guard let currentFileURL else { return }
        try? FileManager.default.removeItem(at: currentFileURL)
        self.currentFileURL = nil
    }
}
