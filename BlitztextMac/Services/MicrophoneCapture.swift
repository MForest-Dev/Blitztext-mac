import AVFoundation

/// Nimmt von genau einem Mikrofon in eine Datei auf, ohne das Standardgerät von macOS anzufassen.
/// Start und Stopp der Session können dauern (iPhone), deshalb laufen sie nie auf dem Hauptthread.
final class MicrophoneCapture: NSObject, AVCaptureAudioDataOutputSampleBufferDelegate {
    /// Alle Rückrufe kommen auf dem Hauptthread.
    var onReady: (() -> Void)?
    var onLevel: ((Float) -> Void)?
    var onFailure: (() -> Void)?

    static let outputSettings: [String: Any] = [
        AVFormatIDKey: Int(kAudioFormatLinearPCM),
        AVSampleRateKey: 16000,
        AVNumberOfChannelsKey: 1,
        AVLinearPCMBitDepthKey: 32,
        AVLinearPCMIsFloatKey: true,
        AVLinearPCMIsBigEndianKey: false,
        AVLinearPCMIsNonInterleaved: false,
    ]

    private let deviceID: String
    private let fileURL: URL
    private let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "app.blitztext.microphone.session")
    private let audioQueue = DispatchQueue(label: "app.blitztext.microphone.audio", qos: .userInitiated)

    // Nur auf audioQueue verwenden.
    private var file: AVAudioFile?
    private var isFinished = false
    private var isReady = false
    private var receivedDuration: TimeInterval = 0
    private var recordedDuration: TimeInterval = 0

    init(deviceID: String, fileURL: URL) {
        self.deviceID = deviceID
        self.fileURL = fileURL
    }

    func start() {
        sessionQueue.async { [self] in
            guard let device = AVCaptureDevice(uniqueID: deviceID),
                  let input = try? AVCaptureDeviceInput(device: device),
                  session.canAddInput(input) else {
                return reportFailure()
            }
            let output = AVCaptureAudioDataOutput()
            output.audioSettings = Self.outputSettings
            output.setSampleBufferDelegate(self, queue: audioQueue)
            guard session.canAddOutput(output) else { return reportFailure() }

            session.beginConfiguration()
            session.addInput(input)
            session.addOutput(output)
            session.commitConfiguration()
            session.startRunning()
            if !session.isRunning { reportFailure() }
        }
    }

    /// Schließt die Datei sofort und liefert die aufgenommene Dauer.
    func finish() -> TimeInterval {
        let duration = audioQueue.sync {
            isFinished = true
            file = nil
            return recordedDuration
        }
        sessionQueue.async { [self] in
            if session.isRunning { session.stopRunning() }
        }
        return duration
    }

    func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        append(sampleBuffer)
    }

    /// Läuft auf audioQueue.
    func append(_ sampleBuffer: CMSampleBuffer) {
        guard !isFinished,
              let description = CMSampleBufferGetFormatDescription(sampleBuffer),
              let format = AVAudioFormat(cmAudioFormatDescription: description) as AVAudioFormat?,
              let buffer = AVAudioPCMBuffer(
                  pcmFormat: format,
                  frameCapacity: AVAudioFrameCount(CMSampleBufferGetNumSamples(sampleBuffer))
              ), buffer.frameCapacity > 0 else { return }

        buffer.frameLength = buffer.frameCapacity
        guard CMSampleBufferCopyPCMDataIntoAudioBufferList(
            sampleBuffer, at: 0, frameCount: Int32(buffer.frameLength), into: buffer.mutableAudioBufferList
        ) == noErr else { return }

        let duration = Double(buffer.frameLength) / format.sampleRate
        let rms = Self.rms(buffer)
        receivedDuration += duration

        // Ein Mikrofon, das noch verbindet, kann zuerst reine Nullen liefern.
        if !isReady {
            guard rms > 0 || receivedDuration > 1.5 else { return }
            isReady = true
            DispatchQueue.main.async { [weak self] in self?.onReady?() }
        }

        do {
            if file == nil {
                file = try AVAudioFile(
                    forWriting: fileURL,
                    settings: [
                        AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                        AVSampleRateKey: format.sampleRate,
                        AVNumberOfChannelsKey: format.channelCount,
                        AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue,
                    ],
                    commonFormat: format.commonFormat,
                    interleaved: format.isInterleaved
                )
            }
            try file?.write(from: buffer)
            recordedDuration += duration
        } catch {
            isFinished = true
            return reportFailure()
        }

        let power = rms > 0 ? 20 * log10(rms) : -160
        let level = max(0, min(1, (power + 50) / 50))
        DispatchQueue.main.async { [weak self] in self?.onLevel?(level) }
    }

    private static func rms(_ buffer: AVAudioPCMBuffer) -> Float {
        guard let samples = buffer.floatChannelData?[0] else { return 0 }
        let count = Int(buffer.frameLength)
        var sum: Float = 0
        for index in 0..<count {
            let sample = samples[index * buffer.stride]
            sum += sample * sample
        }
        return (sum / Float(count)).squareRoot()
    }

    private func reportFailure() {
        DispatchQueue.main.async { [weak self] in self?.onFailure?() }
    }
}
