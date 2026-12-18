import Foundation
import Combine

/// A self-contained voice runtime for DMG users. Keep it separate from
/// manually managed Python environments and custom voice references.
struct VoiceFiles {
    let root: URL
    static let standard = VoiceFiles(root: FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Application Support/Rage Prompt", isDirectory: true))
    var managed: URL { root.appendingPathComponent("Fan-v1", isDirectory: true) }

    func runtime(_ mode: VoiceMode) -> (python: URL, directory: URL)? {
        guard let profile = mode.profile else { return nil }
        var files = ["model.safetensors", "speech_tokenizer/model.safetensors"]
            .map { (mode == .streamer ? "voice/" : "base/") + $0 }
        if mode != .streamer { files += ["voice.wav", "transcript.txt"].map { "profiles/" + profile + "/" + $0 } }
        func check(_ directory: URL, _ path: String) -> (URL, URL)? {
            let python = directory.appendingPathComponent(path)
            let fm = FileManager.default
            guard fm.isExecutableFile(atPath: python.path), files.allSatisfy({
                let attrs = try? fm.attributesOfItem(atPath: directory.appendingPathComponent($0).path)
                return (attrs?[.size] as? NSNumber)?.intValue ?? 0 > 0
            }) else { return nil }
            return (python, directory)
        }
        if mode == .fan, FileManager.default.fileExists(atPath: managed.appendingPathComponent("ready-v1").path),
           let auto = check(managed, "python/bin/python3") { return auto }
        return check(root, "venv/bin/python")
    }
}

@MainActor final class VoiceSetup: ObservableObject {
    enum Stage: Equatable {
        case idle, runtime, packages, model(Int), checking, paused, failure(String), ready
        var running: Bool {
            switch self {
            case .runtime, .packages, .model, .checking: return true
            default: return false
            }
        }
        var message: String {
            switch self {
            case .runtime: return "Downloading the voice runtime…"
            case .packages: return "Installing prebuilt audio libraries…"
            case .model(let percent): return "Downloading xQc · AI — \(percent)% of 2.34 GB"
            case .checking: return "Testing the voice locally…"
            case .paused: return "Voice download paused"
            case .failure(let reason): return reason
            default: return ""
            }
        }
    }
    static var supported: Bool {
        #if arch(arm64)
        return true
        #else
        return false
        #endif
    }
    @Published private(set) var stage = Stage.idle
    var onReady: () -> Void = {}
    private let files: VoiceFiles
    private let defaults: UserDefaults
    private let resources: URL?
    private var process: Process?
    private var output = Data()
    private let pauseKey = "fanSetupPausedV1"
    init(files: VoiceFiles = .standard, defaults: UserDefaults = .standard, resources: URL? = Bundle.main.resourceURL) {
        self.files = files
        self.defaults = defaults
        self.resources = resources
    }

    func firstLaunch() {
        guard Self.supported else { return }
        if files.runtime(.fan) != nil { stage = .ready; return }
        if defaults.bool(forKey: pauseKey) { stage = .paused; return }
        start()
    }

    func start() {
        guard Self.supported, process == nil else { return }
        defaults.removeObject(forKey: pauseKey)
        guard let script = resources?.appendingPathComponent("first-run.sh"),
              FileManager.default.isReadableFile(atPath: script.path) else {
            stage = .failure("Voice installer missing. Reinstall Rage Prompt.")
            return
        }
        let directory = files.managed
        let child = Process()
        let pipe = Pipe()
        do {
            let fm = FileManager.default
            try fm.createDirectory(at: directory, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
            let free = try directory.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
                .volumeAvailableCapacityForImportantUsage
            let previous = ["base/model.safetensors", "base/speech_tokenizer/model.safetensors"]
                .flatMap { [$0, $0 + ".part"] }.reduce(Int64(0)) { size, file in
                    let attributes = try? fm.attributesOfItem(atPath: directory.appendingPathComponent(file).path)
                    return size + ((attributes?[.size] as? NSNumber)?.int64Value ?? 0)
                }
            if let free, free < max(600_000_000, 3_500_000_000 - previous) {
                stage = .failure("Free up 3.5 GB to finish voice setup.")
                return
            }
            child.executableURL = URL(fileURLWithPath: "/bin/bash")
            child.arguments = [script.path, directory.path]
            child.currentDirectoryURL = directory
            child.environment = [
                "HOME": fm.homeDirectoryForCurrentUser.path, "LANG": "en_US.UTF-8",
                "TMPDIR": fm.temporaryDirectory.path, "PATH": "/usr/bin:/bin:/usr/sbin:/sbin",
                "HF_HUB_DISABLE_TELEMETRY": "1"
            ]
            child.standardInput = FileHandle.nullDevice
            child.standardError = FileHandle.nullDevice
            child.standardOutput = pipe
            pipe.fileHandleForReading.readabilityHandler = { [weak self, weak child] file in
                let data = file.availableData
                if data.isEmpty { file.readabilityHandler = nil; return }
                DispatchQueue.main.async {
                    guard let self, let child, self.process === child else { return }
                    self.consume(data)
                }
            }
            child.terminationHandler = { [weak self] ended in
                DispatchQueue.main.async {
                    guard let self, self.process === ended else { return }
                    self.process = nil
                    if ended.terminationStatus == 0 && self.files.runtime(.fan) != nil {
                        self.stage = .ready
                        self.onReady()
                    } else {
                        self.stage = .failure(Self.errorMessage(ended.terminationStatus))
                    }
                }
            }
            output.removeAll()
            process = child
            stage = .runtime
            try child.run()
        } catch {
            pipe.fileHandleForReading.readabilityHandler = nil
            process = nil
            stage = .failure("Couldn’t start voice setup. Check disk access.")
        }
    }

    private func consume(_ data: Data) {
        output.append(data)
        while let newline = output.firstIndex(of: 10) {
            let line = String(decoding: output[..<newline], as: UTF8.self)
            output.removeSubrange(...newline)
            if line == "packages" { stage = .packages }
            if line == "checking" { stage = .checking }
            if line.hasPrefix("model "), let n = Int(line.dropFirst(6)), (0...100).contains(n) { stage = .model(n) }
        }
    }

    static func errorMessage(_ code: Int32) -> String {
        switch code {
        case 28: return "Insufficient disk space for the voice."
        case 31: return "Runtime download failed. Check your connection."
        case 32: return "Runtime verification failed. Download again."
        case 33: return "Couldn’t install voice libraries. Check your connection."
        default: return "Voice setup interrupted. Retry to resume."
        }
    }

    func stop(pause: Bool) {
        guard let child = process else { return }
        if pause { defaults.set(true, forKey: pauseKey) }
        process = nil
        stage = .paused
        guard child.isRunning else { return }
        let pid = child.processIdentifier
        // Only signal a process group owned by this installer, never the app's.
        if pid > 1, getpgid(pid) == pid { kill(-pid, SIGTERM) }
        else { child.terminate() }
    }
}
