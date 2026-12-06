import AVFoundation
import SherpaOnnx

/// On-device Cantonese / 中英夾雜 dictation with SenseVoice (sherpa-onnx), run in the app because
/// the 226 MB model does not fit in a keyboard extension's memory.
/// The model is downloaded once at first setup; nothing you say leaves the phone.
/// The text is handed to the keyboard through the shared App Group.
@MainActor
final class Dictation: ObservableObject {
    static let group = UserDefaults(suiteName: "group.com.hn7c2b48mt.sucheng")
    private static let files = ["model.int8.onnx", "tokens.txt"]
    private static let base = URL(string: "https://huggingface.co/csukuangfj/sherpa-onnx-sense-voice-zh-en-ja-ko-yue-int8-2025-09-09/resolve/main/")!
    private static var dir: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("sensevoice")
    }

    @Published var ready = files.allSatisfy { FileManager.default.fileExists(atPath: dir.appendingPathComponent($0).path) }
    @Published var downloading = false
    @Published var recording = false
    @Published var text = ""
    @Published var error: String?

    private var recognizer: SherpaOnnxOfflineRecognizer?
    private let engine = AVAudioEngine()
    private var samples: [Float] = []
    private var rate = 16_000.0

    /// First setup: fetch the model (about 230 MB) into Application Support, not backed up.
    func download() async {
        downloading = true
        defer { downloading = false }
        do {
            var dir = Self.dir
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try dir.setResourceValues(values)
            for f in Self.files {
                let (tmp, response) = try await URLSession.shared.download(from: Self.base.appendingPathComponent(f))
                guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
                let dst = dir.appendingPathComponent(f)
                try? FileManager.default.removeItem(at: dst)
                try FileManager.default.moveItem(at: tmp, to: dst)
            }
            ready = true
        } catch {
            self.error = "下載唔到：\(error.localizedDescription)"
        }
    }

    func start() {
        guard ready, !recording else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement)
            try session.setActive(true)
            samples = []
            text = ""
            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            rate = format.sampleRate
            input.installTap(onBus: 0, bufferSize: 4096, format: format) { [weak self] buffer, _ in
                guard let ch = buffer.floatChannelData?[0] else { return }
                let chunk = Array(UnsafeBufferPointer(start: ch, count: Int(buffer.frameLength)))
                Task { @MainActor in self?.samples += chunk }
            }
            try engine.start()
            recording = true
            error = nil
        } catch {
            self.error = "開唔到咪：\(error.localizedDescription)"
        }
    }

    /// Stops, transcribes, and leaves the text for the keyboard to type.
    func stop() {
        guard recording else { return }
        engine.stop()
        engine.inputNode.removeTap(onBus: 0)
        try? AVAudioSession.sharedInstance().setActive(false)
        recording = false
        // ponytail: decodes on the main thread; SenseVoice takes well under a second for short clips.
        text = load().decode(samples: samples, sampleRate: Int(rate)).text
            .trimmingCharacters(in: .whitespaces)
        if !text.isEmpty { Self.group?.set(text, forKey: "pendingDictation") }
    }

    private func load() -> SherpaOnnxOfflineRecognizer {
        if let recognizer { return recognizer }
        let senseVoice = sherpaOnnxOfflineSenseVoiceModelConfig(
            model: Self.dir.appendingPathComponent("model.int8.onnx").path,
            language: "auto",
            useInverseTextNormalization: true
        )
        let model = sherpaOnnxOfflineModelConfig(
            tokens: Self.dir.appendingPathComponent("tokens.txt").path,
            numThreads: 2,
            senseVoice: senseVoice
        )
        var config = sherpaOnnxOfflineRecognizerConfig(
            featConfig: sherpaOnnxFeatureConfig(sampleRate: 16000, featureDim: 80),
            modelConfig: model
        )
        let r = SherpaOnnxOfflineRecognizer(config: &config)
        recognizer = r
        return r
    }
}
