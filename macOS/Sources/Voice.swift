import AppKit
import AVFoundation

enum VoiceMode: Int {
    case streamer, device, muted, fan, custom
    var profile: String? {
        switch self {
        case .streamer: return "streamer"
        case .fan: return "xqc"
        case .custom: return "custom"
        default: return nil
        }
    }
    var label: String {
        ["Streamer", "Mac voice", "Off", "xQc · AI", "Custom"][rawValue]
    }
}

@MainActor final class Voice {
    private let synth = AVSpeechSynthesizer()
    private let files = VoiceFiles.standard
    private var worker: Process?
    private var input: FileHandle?
    private var buffer = Data()
    private var pending: Rewrite?
    private var sequence = 0
    private var ready = false
    private var playing = false
    var report: (String) -> Void = { _ in }
    var mode = VoiceMode.streamer
    var full = true

    func installed(_ selection: VoiceMode) -> Bool {
        selection.profile == nil || files.runtime(selection) != nil
    }

    func warm() {
        guard let profile = mode.profile, worker == nil, let runtime = files.runtime(mode),
              let script = Bundle.main.url(forResource: "streamer", withExtension: "py") else { return }
        let process = Process(), incoming = Pipe(), outgoing = Pipe()
        process.executableURL = runtime.python
        process.arguments = ["-IB", "-u", script.path, "--profile", profile]
        process.environment = [
            "HOME": FileManager.default.homeDirectoryForCurrentUser.path,
            "RAGE_VOICE_ROOT": runtime.directory.path,
            "PATH": "/usr/bin:/bin:/usr/sbin:/sbin", "LANG": "en_US.UTF-8",
            "TMPDIR": FileManager.default.temporaryDirectory.path
        ]
        process.standardInput = incoming
        process.standardOutput = outgoing
        process.standardError = FileHandle.nullDevice
        process.currentDirectoryURL = runtime.directory
        outgoing.fileHandleForReading.readabilityHandler = { [weak self, weak process] file in
            let bytes = file.availableData
            if bytes.isEmpty { file.readabilityHandler = nil; return }
            DispatchQueue.main.async {
                guard let self, let process, process === self.worker else { return }
                self.receive(bytes)
            }
        }
        process.terminationHandler = { [weak self] ended in
            DispatchQueue.main.async {
                guard let self, ended === self.worker else { return }
                self.worker = nil
                self.input = nil
                self.ready = false
                self.fallback()
            }
        }
        do {
            try process.run()
            worker = process
            input = incoming.fileHandleForWriting
            buffer.removeAll()
        } catch {
            outgoing.fileHandleForReading.readabilityHandler = nil
            report("Voice unavailable · Using Mac voice")
        }
    }

    private func receive(_ data: Data) {
        buffer.append(data)
        while let end = buffer.firstIndex(of: 10) {
            let line = String(decoding: buffer[..<end], as: UTF8.self)
            buffer.removeSubrange(...end)
            if line == "ready" { ready = true; continue }
            guard pending != nil else { continue }
            switch line {
            case "playing \(sequence)": playing = true; report("Playing · \(mode.label)")
            case "done \(sequence)": pending = nil; playing = false; report("Playback complete")
            case "failed \(sequence)": fallback()
            default: break
            }
        }
    }

    private func fallback() {
        guard let rewrite = pending else { return }
        pending = nil
        if !playing {
            device(rewrite)
            report("Voice unavailable · Using Mac voice")
        } else {
            report("Voice playback interrupted")
        }
        playing = false
    }

    private func send(_ json: [String: Any]) -> Bool {
        guard let input, let data = try? JSONSerialization.data(withJSONObject: json) else { return false }
        do { try input.write(contentsOf: data + Data([10])); return true }
        catch { return false }
    }

    func speak(_ rewrite: Rewrite) {
        stop()
        guard mode != .muted else { return }
        if mode.profile != nil {
            warm()
            let id = sequence
            let line = full ? rewrite.text : rewrite.reaction
            if send(["id": id, "zh": rewrite.chinese, "text": line]) {
                pending = rewrite
                report(ready ? "Generating voice…" : "Warming up voice…")
                DispatchQueue.main.asyncAfter(deadline: .now() + (ready ? 8 : 28)) { [weak self] in
                    guard let self, self.sequence == id, self.pending != nil, !self.playing else { return }
                    self.shutdownWorker()
                    self.fallback()
                }
                return
            }
        }
        device(rewrite)
    }

    private func device(_ rewrite: Rewrite) {
        let language = rewrite.chinese ? "zh-CN" : "en-US"
        let voices = AVSpeechSynthesisVoice.speechVoices().filter { $0.language == language }
        let voice = voices.first { $0.name.contains("Eddy") } ?? AVSpeechSynthesisVoice(language: language)
        let lines = full ? [rewrite.reaction, rewrite.original] : [rewrite.reaction]
        for (i, line) in lines.enumerated() {
            let utterance = AVSpeechUtterance(string: line)
            utterance.voice = voice
            utterance.rate = i == 0 ? 0.59 : 0.54
            utterance.pitchMultiplier = i == 0 ? 1.13 : 1.02
            utterance.postUtteranceDelay = 0.09
            synth.speak(utterance)
        }
        report("Playing · Mac voice")
    }

    func stop() {
        if pending != nil { _ = send([:]) }
        pending = nil
        sequence += 1
        playing = false
        if synth.isSpeaking { synth.stopSpeaking(at: .immediate) }
    }

    func shutdownWorker() {
        try? input?.close()
        input = nil
        if worker?.isRunning == true { worker?.terminate() }
        worker = nil
        ready = false
    }
}
