import Foundation

enum Destination: String {
    case codex = "com.openai.codex"
    case claude = "com.anthropic.claudefordesktop"
    var name: String { self == .codex ? "Codex" : "Claude Code" }

    func permits(webTitle: String, url: URL?) -> Bool {
        let path = url?.path.lowercased() ?? ""
        let scheme = url?.scheme?.lowercased()
        let web = scheme == "https" || scheme == "http"
        switch self {
        case .claude:
            if web && url?.host != "claude.ai" { return false }
            return path == "/epitaxy" || path.hasPrefix("/epitaxy/") ||
                path == "/code" || path.hasPrefix("/code/") ||
                webTitle.localizedCaseInsensitiveContains("Claude Code")
        case .codex:
            // Never process an embedded browser page in the desktop client.
            if web { return url?.host == "chatgpt.com" && (path == "/codex" || path.hasPrefix("/codex/")) }
            return true
        }
    }

    // A running Codex turn can replace Send with a changing queue control.
    // Return belongs to the focused prompt even while that button is absent.
    func acceptsReturn(role: String, label: String, classes: String, hasButton: Bool) -> Bool {
        guard role == "AXTextArea" || role == "AXTextField" else { return false }
        let description = label.lowercased()
        let excluded = ["search", "rename", "find in", "terminal", "password", "comment", "code editor",
                        "monaco", "filter", "搜索", "终端", "密码", "备注", "重命名"]
        if excluded.contains(where: description.contains) { return false }
        let words = ["prompt", "message", "ask", "follow-up", "follow up", "composer", "codex", "claude",
                     "steer", "提示", "消息", "询问", "输入", "追加"]
        let named = words.contains(where: description.contains)
        if hasButton { return named || role == "AXTextArea" }
        guard self == .codex else { return false }
        let editor = classes.lowercased()
        return named || ["prosemirror", "tiptap", "composer", "prompt-input"].contains(where: editor.contains)
    }

    static func isSend(_ name: String) -> Bool {
        let label = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let action = label.split(whereSeparator: { "(（⌘↵".contains($0) }).first
        return ["send", "send-button", "submit-button", "composer-submit-button", "send message", "send prompt", "send now", "submit", "submit prompt",
                "submit message", "queue", "queue message", "queue prompt", "send to codex",
                "steer", "steer now", "steer conversation", "send follow-up", "queue follow-up",
                "add to queue", "queue next message", "send a message", "send a follow-up",
                "发送跟进消息", "追加消息", "引导", "立即发送",
                "发送", "发送消息", "发送提示", "提交", "排队", "加入队列", "傳送", "傳送訊息"]
            .contains(action?.trimmingCharacters(in: .whitespaces) ?? "")
    }
}

protocol Composer: AnyObject {
    var destination: Destination { get }
    var isCurrent: Bool { get }
    var text: String? { get }
    func insert(_ rewrite: Rewrite) -> Bool
    func submit() -> Bool
}

struct DeliveryOptions {
    var previewOnly = false
    var online = true
    var previewTime = 0.45
    var readbackInterval = 0.10
}

// All state transitions run on the main run loop. A ticket is valid for only
// one physical Send gesture. A late model response cannot submit a stale draft.
@MainActor final class Delivery {
    var report: (String) -> Void = { _ in }
    var voice: (Rewrite) -> Void = { _ in }
    var generate: (RewriteRequest) async -> String? = { await $0.generate() }
    let variations = Variations()
    var usedProvider: (String) -> Void = { _ in }
    var timeout = 12.0
    private var confirmation: UUID?
    private var ticket: UUID?
    private var modelTask: Task<Void, Never>?
    var busy: Bool { ticket != nil }

    func cancel(_ reason: String = "Canceled. Check your draft.") {
        confirmation = nil
        guard busy else { return }
        ticket = nil
        modelTask?.cancel()
        modelTask = nil
        report(reason)
    }

    @discardableResult
    func start(_ composer: Composer, options: DeliveryOptions) -> Bool {
        guard !busy else { return true }
        guard composer.isCurrent, let text = composer.text, Rewrite.eligible(text),
              !variations.alreadyEdited(text) else { return false }
        let id = UUID()
        confirmation = nil
        ticket = id
        let request = RewriteRequest(destination: composer.destination, input: text,
                                     angle: variations.nextAngle(), online: options.online)
        let provider = request.online ? request.destination.name : "On device"
        report("Rewriting with " + provider + "…  Esc cancels")
        // Defer all writes until the event tap has returned.
        var chosen = false
        let proceed: (String?, String) -> Void = { [weak self] result, provider in
            guard let self, self.ticket == id, !chosen else { return }
            chosen = true
            self.modelTask?.cancel()
            self.modelTask = nil
            guard let line = self.variations.accept(result, for: request) else {
                self.cancel("No usable rewrite from " + provider + ". Draft unchanged.")
                return
            }
            let rewrite = Rewrite(text, line: line, destination: composer.destination)
            self.usedProvider(provider)
            guard composer.isCurrent, composer.text == text else {
                self.cancel("Draft or focus changed. Send canceled.")
                return
            }
            guard composer.insert(rewrite) else {
                self.cancel("Couldn't edit this draft. Check it before sending.")
                return
            }
            self.variations.remember(rewrite)
            self.report("Rewritten · Esc cancels")
            DispatchQueue.main.asyncAfter(deadline: .now() + options.previewTime) { [weak self] in
                self?.verify(composer, rewrite, id: id, options: options, retries: 4)
            }
        }
        modelTask = Task { [weak self] in
            guard let self, !Task.isCancelled else { return }
            let result = await self.generate(request)
            guard !Task.isCancelled, self.ticket == id else { return }
            if request.online && self.variations.accept(result, for: request) == nil {
                let local = RewriteRequest(destination: request.destination, input: text,
                                           angle: self.variations.nextAngle(), online: false)
                self.report("Trying the on-device model…")
                let retry = await self.generate(local)
                if !Task.isCancelled { proceed(retry, "On device") }
            } else {
                proceed(result, provider)
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + timeout) {
            if !chosen && self.ticket == id { self.cancel("Rewrite timed out. Draft unchanged.") }
        }
        return true
    }

    private func verify(_ composer: Composer, _ rewrite: Rewrite, id: UUID, options: DeliveryOptions, retries: Int) {
        guard ticket == id else { return }
        guard composer.isCurrent else {
            cancel("Focus changed. Check your draft.")
            return
        }
        guard rewrite.matches(composer.text) else {
            guard retries > 0 else {
                cancel("Couldn't verify the rewrite. Check your draft.")
                return
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + options.readbackInterval) { [weak self] in
                self?.verify(composer, rewrite, id: id, options: options, retries: retries - 1)
            }
            return
        }
        ticket = nil
        if options.previewOnly {
            report("Preview only · Draft left in place")
            voice(rewrite)
        } else if composer.submit() {
            report("Send pressed · Waiting for the editor")
            confirmation = id
            confirm(composer, rewrite, id: id, attempts: 10)
        } else {
            report("Send unavailable. Review the draft and send manually.")
        }
    }

    private func confirm(_ composer: Composer, _ rewrite: Rewrite, id: UUID, attempts: Int) {
        // No retries on Send. A slow or ambiguous acknowledgement must never
        // cause a second submission. A new conversation may replace the editor.
        guard confirmation == id else { return }
        if rewrite.matches(composer.text) {
            if attempts > 0 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { [weak self] in
                    self?.confirm(composer, rewrite, id: id, attempts: attempts - 1)
                }
            } else { report("The draft is still there. Check Send in the app.") }
            return
        }
        confirmation = nil
        report("Send pressed · Editor updated")
        voice(rewrite)
    }
}
