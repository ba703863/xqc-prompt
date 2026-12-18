import Foundation

@main struct VoiceSetupTests {
    @MainActor static func waitFor(_ setup: VoiceSetup, timeout: Int = 10) async throws {
        let deadline = ContinuousClock.now + .seconds(timeout)
        var stage: VoiceSetup.Stage?
        while setup.stage.running {
            precondition(ContinuousClock.now < deadline, "Timed out in \(setup.stage)")
            if setup.stage != stage {
                stage = setup.stage
                print(setup.stage.message)
            }
            try await Task.sleep(for: .milliseconds(100))
        }
    }

    @MainActor static func main() async throws {
        let fm = FileManager.default
        let suite = "voice-tests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let temp = fm.temporaryDirectory.appendingPathComponent("Voice setup \(UUID().uuidString)")
        try fm.createDirectory(at: temp, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: temp) }

        // Optional live run takes the unpacked app's resources and a fresh test directory.
        let args = CommandLine.arguments
        let live = args.count == 3
        let resources = live ? URL(fileURLWithPath: args[1]) : temp
        let files = VoiceFiles(root: live ? URL(fileURLWithPath: args[2]) : temp)
        precondition(files.runtime(.fan) == nil)
        func launch() -> VoiceSetup {
            let setup = VoiceSetup(files: files, defaults: defaults, resources: resources)
            setup.firstLaunch()
            return setup
        }
        guard VoiceSetup.supported else {
            precondition(launch().stage == .idle)
            return
        }
        let script = resources.appendingPathComponent("first-run.sh")
        if !live {
            precondition(launch().stage == .failure("Voice installer missing. Reinstall Rage Prompt."))
            try "exec /bin/sleep 60\n".write(to: script, atomically: true, encoding: .utf8)
        }
        var setup = launch()
        precondition(setup.stage == .runtime)
        if live {
            let deadline = ContinuousClock.now + .seconds(600)
            while setup.stage.running && ContinuousClock.now < deadline {
                if case let .model(percent) = setup.stage, percent >= 5 { break }
                try await Task.sleep(for: .milliseconds(250))
            }
        }
        precondition(setup.stage.running, "Early stop: \(setup.stage)")
        setup.stop(pause: true)
        try await Task.sleep(for: .milliseconds(400))
        setup = launch()
        precondition(setup.stage == .paused)
        if !live {
            try "exit 32\n".write(to: script, atomically: true, encoding: .utf8)
            setup.start()
            try await waitFor(setup)
            precondition(setup.stage == .failure(VoiceSetup.errorMessage(32)))
            let fixture = """
                set -e
                mkdir -p python/bin base/speech_tokenizer profiles/xqc
                ln -s /usr/bin/true python/bin/python3
                echo x > base/model.safetensors
                echo x > base/speech_tokenizer/model.safetensors
                echo x > profiles/xqc/voice.wav
                echo x > profiles/xqc/transcript.txt
                touch ready-v1
                """
            try fixture.write(to: script, atomically: true, encoding: .utf8)
        }
        var callbacks = 0
        setup.onReady = { callbacks += 1 }
        setup.start()
        try await waitFor(setup, timeout: live ? 1800 : 10)
        precondition(setup.stage == .ready && callbacks == 1, "Setup failed: \(setup.stage)")
        precondition(files.runtime(.fan)?.directory == files.managed)
        precondition(files.runtime(.custom) == nil)
        precondition(launch().stage == .ready)
        if !live {
            try fm.removeItem(at: files.managed.appendingPathComponent("ready-v1"))
            precondition(files.runtime(.fan) == nil)
            try fm.moveItem(at: files.managed.appendingPathComponent("base"), to: temp.appendingPathComponent("base"))
            try fm.moveItem(at: files.managed.appendingPathComponent("profiles"), to: temp.appendingPathComponent("profiles"))
            try fm.createDirectory(at: temp.appendingPathComponent("venv/bin"), withIntermediateDirectories: true)
            try fm.createSymbolicLink(atPath: temp.appendingPathComponent("venv/bin/python").path, withDestinationPath: "/usr/bin/true")
            precondition(launch().stage == .ready && files.runtime(.fan)?.directory == temp)
        }
        print("First launch, persistent pause, resume and cached launch passed.")
    }
}
