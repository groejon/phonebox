import AVFoundation
import Speech
import WebKit

@MainActor
final class PanelSpeech {
    private(set) var id: Int?
    private weak var view: WKWebView?
    private var recognizer: SFSpeechRecognizer?
    private var job: SFSpeechRecognitionTask?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var engine: AVAudioEngine?
    private var timeout: Task<Void, Never>?
    private var audioActive = false
    private var generation = UUID()

    func start(_ number: Int, view: WKWebView, language: String) {
        cancel()
        self.view = view
        id = number
        let token = generation
        guard UIApplication.shared.applicationState == .active,
              !UserDefaults.standard.bool(forKey: "disableDictation"),
              let recognizer = SFSpeechRecognizer(locale: language.isEmpty ? .current : Locale(identifier: language)),
              recognizer.supportsOnDeviceRecognition else { finish("error", "offline-unsupported"); return }
        self.recognizer = recognizer
        SFSpeechRecognizer.requestAuthorization { [weak self] status in
            Task { @MainActor in
                guard let self, self.generation == token else { return }
                guard status == .authorized else { self.finish("error", "permission"); return }
                AVAudioSession.sharedInstance().requestRecordPermission { [weak self] granted in
                    Task { @MainActor in
                        guard let self, self.generation == token else { return }
                        guard granted else { self.finish("error", "permission"); return }
                        self.record(token)
                    }
                }
            }
        }
    }

    private func record(_ token: UUID) {
        guard let recognizer, recognizer.isAvailable, view?.window != nil,
              UIApplication.shared.applicationState != .background else { finish("error", "unavailable"); return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker])
            try session.setActive(true)
            audioActive = true
            let engine = AVAudioEngine()
            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            guard format.sampleRate > 0, format.channelCount > 0 else { finish("error", "unavailable"); return }
            let request = SFSpeechAudioBufferRecognitionRequest()
            request.requiresOnDeviceRecognition = true
            request.shouldReportPartialResults = true
            self.request = request
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in request.append(buffer) }
            self.engine = engine
            job = recognizer.recognitionTask(with: request) { [weak self] result, error in
                Task { @MainActor in
                    guard let self, self.generation == token else { return }
                    if let result, result.isFinal {
                        self.finish("final", result.bestTranscription.formattedString)
                    } else if error != nil { self.finish("error", "7") }
                    else if let result { self.emit("partial", result.bestTranscription.formattedString) }
                }
            }
            try engine.start()
            emit("ready", "")
            timeout = Task { [weak self] in
                do { try await Task.sleep(nanoseconds: 59_000_000_000) } catch { return }
                self?.stop()
            }
        } catch { finish("error", "unavailable") }
    }

    private func releaseAudio() {
        engine?.stop()
        engine?.inputNode.removeTap(onBus: 0)
        engine = nil
        request?.endAudio()
        request = nil
        if audioActive {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            audioActive = false
        }
    }

    func stop() {
        guard engine != nil else { cancel(); return }
        releaseAudio()
        timeout?.cancel()
        timeout = Task { [weak self] in
            do { try await Task.sleep(nanoseconds: 5_000_000_000) } catch { return }
            self?.cancel()
        }
    }

    func cancel() { finish("error", "cancelled") }

    private func finish(_ kind: String, _ text: String) {
        generation = UUID()
        timeout?.cancel()
        releaseAudio()
        job?.cancel()
        job = nil
        recognizer = nil
        emit(kind, text)
        id = nil
    }

    private func emit(_ kind: String, _ text: String) {
        guard let id else { return }
        view?.callAsyncJavaScript("window.onAndroidSpeech?.(kind, text, id)",
            arguments: ["kind": kind, "text": text, "id": id], in: nil, in: .page, completionHandler: nil)
    }
}
