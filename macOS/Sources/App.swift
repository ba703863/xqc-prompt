import AppKit
import SwiftUI

@MainActor final class Settings: ObservableObject {
    let monitor = Monitor(), voice = Voice(), voiceSetup = VoiceSetup()
    private let defaults = UserDefaults.standard
    private let feedback = RewriteFeedback()
    private var timer: Timer?
    private var loading = true
    @Published var trusted = AXIsProcessTrusted()
    @Published var status = "Starting…"
    @Published var lastAction = "A solid flame means the prompt is ready."
    @Published var ready = false
    @Published var paused = false { didSet { apply() } }
    @Published var codex = true { didSet { apply() } }
    @Published var claude = true { didSet { apply() } }
    @Published var preview = false { didSet { apply() } }
    @Published var online = true { didSet { clearSample(); apply() } }
    @Published var example: Rewrite?
    @Published var sampling = false
    private var sampleTask: Task<Void, Never>?
    @Published var sampleInput = "Fix the jump. It feels too floaty." { didSet { clearSample() } }
    @Published var key = ReturnMode.plain { didSet { apply() } }
    @Published var mode = VoiceMode.streamer {
        didSet {
            guard !loading else { return }
            defaults.removeObject(forKey: "selectFanAfterSetup")
            defaults.set(mode.rawValue, forKey: "mode")
            // A background download completing must never cancel a pending Send.
            applyVoice()
        }
    }
    @Published var full = true { didSet { apply() } }
    var refreshIcon: () -> Void = {}
    func clearSample() {
        sampleTask?.cancel()
        sampleTask = nil
        sampling = false
        example = nil
    }

    func tryModel(_ app: Destination) {
        guard !sampling, Rewrite.eligible(sampleInput) else { return }
        let variations = monitor.delivery.variations
        let request = RewriteRequest(destination: app, input: sampleInput,
                                     angle: variations.nextAngle(), online: online)
        sampling = true
        let name = online ? app.name : "On device"
        lastAction = "Trying " + name + "…"
        sampleTask = Task { [weak self] in
            let response = await request.generate()
            guard !Task.isCancelled, let self else { return }
            if let accepted = variations.accept(response, for: request) {
                let sample = Rewrite(request.input, line: accepted, destination: app)
                variations.remember(sample)
                self.example = sample
                self.lastAction = "Generated with " + name + " · Sample only"
            } else {
                self.example = nil
                self.lastAction = response == nil ? "Check " + name + " sign-in or connection." : "Repeated or invalid line. Try again."
            }
            self.sampling = false
            self.sampleTask = nil
        }
    }

    init() {
        defaults.register(defaults: ["codex": true, "claude": true, "full": true, "online": true])
        online = defaults.bool(forKey: "online")
        codex = defaults.bool(forKey: "codex")
        claude = defaults.bool(forKey: "claude")
        paused = defaults.bool(forKey: "paused")
        preview = defaults.bool(forKey: "preview")
        key = ReturnMode(rawValue: defaults.integer(forKey: "key")) ?? .plain
        if defaults.object(forKey: "mode") == nil {
            defaults.set(true, forKey: "selectFanAfterSetup")
        }
        mode = VoiceMode(rawValue: defaults.integer(forKey: "mode")) ?? .streamer
        if voice.installed(.fan) && (defaults.bool(forKey: "selectFanAfterSetup") ||
            (mode == .streamer && !defaults.bool(forKey: "fanConfigured"))) {
            defaults.removeObject(forKey: "selectFanAfterSetup")
            mode = .fan
            defaults.set(true, forKey: "fanConfigured")
        }
        if !voice.installed(mode) { mode = .device }
        full = defaults.bool(forKey: "full")
        monitor.status = { [weak self] label, connected in
            guard let self else { return }
            if self.status != label { self.status = label }
            if self.ready != connected { self.ready = connected; self.refreshIcon() }
        }
        monitor.delivery.voice = { [weak self] rewrite in self?.voice.speak(rewrite) }

        monitor.delivery.report = { [weak self] label in
            guard let self else { return }
            self.lastAction = label
            self.refreshIcon()
            let busy = self.monitor.delivery.busy
            // Keep all window creation off the synchronous event callback.
            DispatchQueue.main.async { [weak self] in self?.feedback.show(label, busy: busy) }
        }
        voice.report = { [weak self] label in
            guard let self, !self.monitor.delivery.busy else { return }
            self.lastAction = label
        }
        voiceSetup.onReady = { [weak self] in
            guard let self else { return }
            self.defaults.set(true, forKey: "fanConfigured")
            if self.defaults.bool(forKey: "selectFanAfterSetup") {
                self.mode = .fan
            }
            if !self.monitor.delivery.busy { self.lastAction = "xQc · AI is ready for offline playback" }
        }
        loading = false
        apply()
        voiceSetup.firstLaunch()
        timer = Timer.scheduledTimer(withTimeInterval: 0.32, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.poll() }
        }
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(poll),
                                                          name: NSWorkspace.didActivateApplicationNotification, object: nil)
    }

    @objc func poll() {
        let allowed = AXIsProcessTrusted()
        if allowed != trusted {
            trusted = allowed
            if trusted && !paused { voice.warm() }
            refreshIcon()
        }
        monitor.update(trusted: trusted)
    }
    func apply() {
        guard !loading else { return }
        let values: [String: Any] = ["codex": codex, "claude": claude, "paused": paused, "online": online,
            "key": key.rawValue, "mode": mode.rawValue, "full": full, "preview": preview]
        for (key, value) in values { defaults.set(value, forKey: key) }
        monitor.delivery.cancel()
        monitor.enabled = []
        if !paused {
            if codex { monitor.enabled.insert(.codex) }
            if claude { monitor.enabled.insert(.claude) }
        }
        monitor.returnMode = key
        monitor.options = DeliveryOptions(previewOnly: preview, online: online)
        applyVoice()
        poll()
        refreshIcon()
    }

    private func applyVoice() {
        if mode != voice.mode || paused { voice.stop(); voice.shutdownWorker() }
        voice.mode = mode
        voice.full = full
        if trusted && !paused { voice.warm() }
    }

    func requestAccess() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }
    func stop() {
        voice.stop()
        lastAction = "Playback stopped"
    }
}

private let ember = Color(red: 1, green: 0.435, blue: 0.243)
private let mint = Color(red: 0.36, green: 0.87, blue: 0.66)

private struct EmberButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.fontWeight(.semibold).foregroundStyle(.black)
            .padding(.vertical, 6).padding(.horizontal, 12)
            .background(ember.opacity(configuration.isPressed ? 0.7 : 1), in: Capsule())
    }
}

private struct SwitchRow: View {
    let title: String
    let subtitle: String
    var icon: NSImage?
    @Binding var enabled: Bool

    var body: some View {
        Button {
            enabled.toggle()
        } label: {
            HStack(spacing: 10) {
                if let icon { Image(nsImage: icon).resizable().frame(width: 34, height: 34) }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).fontWeight(.medium)
                    Text(subtitle).font(.caption).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                Capsule().fill(enabled ? mint : Color(white: 0.34))
                    .frame(width: 36, height: 21)
                    .overlay(alignment: enabled ? .trailing : .leading) {
                        Circle().fill(.white).frame(width: 17, height: 17)
                            .shadow(color: .black.opacity(0.2), radius: 1, y: 1).padding(2)
                    }
                    .animation(.easeOut(duration: 0.13), value: enabled)
            }.contentShape(Rectangle())
        }.buttonStyle(.plain)
            .accessibilityRepresentation { Toggle(title, isOn: $enabled).toggleStyle(.switch) }
    }
}

private struct VoiceDownload: View {
    @ObservedObject var setup: VoiceSetup
    var body: some View {
        if !VoiceSetup.supported {
            Text("The xQc · AI voice requires Apple silicon. Mac voices are available here.")
                .font(.caption).foregroundStyle(.secondary)
        } else if setup.stage != .idle && setup.stage != .ready {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(setup.stage.message).fontWeight(.semibold)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("xQc · AI fan voice · About 2.5 GB to download")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 1)
                    if setup.stage.running {
                        Button("Pause download") { setup.stop(pause: true) }
                    } else {
                        Button(setup.stage == .paused ? "Resume" : "Retry") { setup.start() }
                    }
                }
                if case let .model(percent) = setup.stage {
                    ProgressView(value: Double(percent), total: 100)
                } else if setup.stage.running {
                    ProgressView().progressViewStyle(.linear)
                }
            }.padding(11).background(ember.opacity(0.09), in: RoundedRectangle(cornerRadius: 10))
        }
    }
}

struct ControlRoom: View {
    @ObservedObject var state: Settings

    private static func icon(_ target: Destination) -> NSImage? {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: target.rawValue) else { return nil }
        return NSWorkspace.shared.icon(forFile: url.path)
    }
    private static let codexIcon = icon(.codex)
    private static let claudeIcon = icon(.claude)

    private func section(_ title: String) -> some View {
        Text(title).font(.system(size: 10, weight: .bold, design: .monospaced))
            .tracking(1.4).foregroundStyle(.secondary)
    }
    private var header: some View {
        HStack(spacing: 12) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 50, height: 50)
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 7) {
                    Text("Rage Prompt").font(.system(size: 23, weight: .bold, design: .rounded))
                    if let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String {
                        Text("v" + version).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                    }
                }
                HStack(spacing: 5) {
                    Circle().fill(state.ready ? mint : state.trusted ? Color.secondary : ember).frame(width: 7, height: 7)
                    Text(state.paused ? "Paused" : state.status).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
            Button(state.paused ? "Resume" : "Pause", systemImage: state.paused ? "play.fill" : "pause.fill") {
                state.paused.toggle()
            }
        }
    }

    private var access: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Enable Accessibility").fontWeight(.semibold).foregroundStyle(ember)
                Text("Allow Rage Prompt to edit and send drafts. If you upgraded from 2.1 or earlier, replace the old entry once.").font(.caption)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 2)
            VStack(spacing: 4) {
                Button("Open Settings", action: state.requestAccess).buttonStyle(EmberButton())
                Button("Show in Finder") {
                    NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL])
                }.buttonStyle(.plain).font(.caption).foregroundStyle(ember)
            }
        }.padding(12).background(ember.opacity(0.10), in: RoundedRectangle(cornerRadius: 12))
    }

    private var targets: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                section("DESKTOP APPS")
                Spacer()
                if state.trusted {
                    Label("Accessibility granted", systemImage: "checkmark.circle.fill")
                        .font(.caption).foregroundStyle(mint)
                }
            }
            VStack(spacing: 9) {
                SwitchRow(title: "Codex", subtitle: state.online ? "Rewritten by Codex" : "Rewritten on this Mac",
                          icon: Self.codexIcon, enabled: $state.codex)
                Divider()
                SwitchRow(title: "Claude Code", subtitle: state.online ? "Rewritten by Claude" : "Rewritten on this Mac",
                          icon: Self.claudeIcon, enabled: $state.claude)
            }.padding(12).background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 12))
            HStack {
                Text("Rewrite with")
                Spacer()
                Picker("Rewrite with", selection: $state.online) {
                    Text("Matching app").tag(true)
                    Text("On-device model").tag(false)
                }.labelsHidden().fixedSize()
            }
            Text(state.online ? "Each draft goes to its matching CLI and uses your account quota." :
                "Rewriting stays on this Mac. The coding app handles submission.")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            HStack {
                Text("Trigger")
                Spacer()
                Picker("Rewrite on", selection: $state.key) {
                    Text("Send + Return").tag(ReturnMode.plain)
                    Text("Send + ⌘ Return").tag(ReturnMode.command)
                    Text("Send button only").tag(ReturnMode.disabled)
                }.labelsHidden().fixedSize()
            }
            SwitchRow(title: "Preview only", subtitle: state.preview ?
                "Review a rewrite in the editor. Press Send again to submit." :
                "Send automatically after the rewrite. Esc cancels while editing.",
                enabled: $state.preview)
        }
    }

    private var studio: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                section("VOICE")
                Spacer()
                Text("ON DEVICE").font(.system(size: 10, weight: .medium, design: .monospaced)).foregroundStyle(mint)
            }
            VoiceDownload(setup: state.voiceSetup)
            HStack {
                Picker("Voice", selection: $state.mode) {
                    ForEach([VoiceMode.fan, .custom, .streamer, .device, .muted], id: \.self) { mode in
                        if state.voice.installed(mode) { Text(mode.label).tag(mode) }
                    }
                }.labelsHidden().fixedSize()
                Spacer()
                Picker("Read", selection: $state.full) {
                    Text("Full prompt").tag(true)
                    Text("Reaction only").tag(false)
                }.fixedSize().disabled(state.mode == .muted)
                Button {
                    state.voice.speak(Rewrite("Build a bee arena.", line: "MEGA COOK! SWARM! An arena for the bees?", destination: .codex))
                } label: {
                    Label("Test voice", systemImage: "speaker.wave.2.fill")
                        .labelStyle(.iconOnly)
                }.help("Test voice without calling a model").disabled(state.mode == .muted)
                Button("Stop", systemImage: "stop.fill", action: state.stop)
            }
            if state.mode == .fan {
                Text("Unofficial AI imitation · Generated on this Mac")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Divider()
            section("TRY A REWRITE")
            TextField("Sample draft", text: $state.sampleInput, axis: .vertical)
                .textFieldStyle(.roundedBorder).lineLimit(1...3)
            HStack(spacing: 8) {
                if state.online {
                    Button("Try Codex") { state.tryModel(.codex) }.buttonStyle(EmberButton())
                    Button("Try Claude") { state.tryModel(.claude) }.buttonStyle(EmberButton())
                } else {
                    Button("Try on this Mac") { state.tryModel(.codex) }.buttonStyle(EmberButton())
                }
                Spacer()
                if state.sampling {
                    ProgressView().controlSize(.small)
                } else if let sample = state.example {
                    Button("Play", systemImage: "play.fill") { state.voice.speak(sample) }.disabled(state.mode == .muted)
                }
            }.disabled(state.sampling || !Rewrite.eligible(state.sampleInput))
            if let sample = state.example {
                Text(sample.reaction).font(.system(size: 14, weight: .medium, design: .rounded))
                    .textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(12)
                    .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 12))
            } else {
                Text("Generate a sample without sending it to a coding session.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !state.trusted { access }
            targets
            Divider()
            studio
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            ViewThatFits(in: .vertical) {
                content.fixedSize(horizontal: false, vertical: true)
                ScrollView { content.padding(.trailing, 6) }
            }
            Divider()
            HStack {
                Text(state.lastAction).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                Spacer()
                Button("Quit") { NSApp.terminate(nil) }.buttonStyle(.plain).foregroundStyle(.secondary)
            }
        }.padding(18).frame(width: 458).frame(maxHeight: min(828, (NSScreen.main?.visibleFrame.height ?? 900) - 55))
            .background(Color(red: 0.085, green: 0.083, blue: 0.10))
            .preferredColorScheme(.dark).tint(ember)
    }
}

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate {
    private var state: Settings!
    private var item: NSStatusItem!
    private var window: NSWindow!

    func applicationDidFinishLaunching(_ notification: Notification) {
        if let identifier = Bundle.main.bundleIdentifier,
           let other = NSRunningApplication.runningApplications(withBundleIdentifier: identifier)
            .first(where: { $0.processIdentifier != ProcessInfo.processInfo.processIdentifier }) {
            other.activate(options: [])
            NSApp.terminate(nil)
            return
        }
        signal(SIGPIPE, SIG_IGN)
        let main = NSMenu()
        let appMenu = NSMenu()
        main.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = appMenu
        appMenu.addItem(withTitle: "About Rage Prompt", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Hide Rage Prompt", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(withTitle: "Quit Rage Prompt", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let edit = NSMenu(title: "Edit")
        main.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = edit
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        let windows = NSMenu(title: "Window")
        main.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = windows
        windows.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windows.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        NSApp.mainMenu = main
        NSApp.windowsMenu = windows
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.target = self
        item.button?.action = #selector(show)
        state = Settings()
        state.refreshIcon = { [weak self] in self?.icon() }
        icon()
        let controller = NSHostingController(rootView: ControlRoom(state: state))
        controller.sizingOptions = [.preferredContentSize, .intrinsicContentSize]
        window = NSWindow(contentViewController: controller)
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.appearance = NSAppearance(named: .darkAqua)
        window.title = "Rage Prompt"
        window.isReleasedWhenClosed = false
        window.center()
        show()
    }

    private func icon() {
        let busy = state.monitor.delivery.busy
        let glyph = state.paused ? "pause.circle" : busy ? "ellipsis.circle.fill" : state.ready ? "flame.fill" : "flame"
        item.button?.image = NSImage(systemSymbolName: glyph, accessibilityDescription: "Rage Prompt")
        item.button?.toolTip = busy ? state.lastAction : state.ready ? "Rage Prompt · Draft detected" : "Rage Prompt · Open controls"
    }

    @objc func show() {
        NSApp.activate(ignoringOtherApps: true)
        if window.isMiniaturized { window.deminiaturize(nil) }
        window.makeKeyAndOrderFront(nil)
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        show()
        return true
    }
    func applicationWillTerminate(_ notification: Notification) {
        state?.voiceSetup.stop(pause: false)
        state?.clearSample()
        state?.monitor.delivery.cancel()
        state?.monitor.disconnect()
        state?.voice.stop()
        state?.voice.shutdownWorker()
    }
}

@main struct RagePromptApp {
    @MainActor static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.setActivationPolicy(.regular)
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }
}
