import Foundation
import AppKit

final class TestComposer: Composer {
    var destination = Destination.claude
    var isCurrent = true
    private var stored: String?
    var text: String? {
        get {
            if log.last == "edit" { readsAfterEdit += 1 }
            return stored
        }
        set { stored = newValue }
    }
    var writeOK = true, pressOK = true, corrupt = false
    var clearOnPress = true
    var editorReadback: String?
    var readsAfterEdit = 0
    var submissions: [String] = []
    var log: [String] = []
    init(_ draft: String) { text = draft }
    func insert(_ rewrite: Rewrite) -> Bool {
        log.append("edit")
        if writeOK { text = editorReadback ?? (corrupt ? String(rewrite.text.dropLast()) : rewrite.text) }
        return writeOK
    }
    func submit() -> Bool {
        log.append("press")
        if pressOK {
            submissions.append(text!)
            if clearOnPress { text = "" }
        }
        return pressOK
    }
}

@main struct Tests {
    // CI can coalesce timers. Wait for a state transition, never assume
    // that a 4 ms dispatch timer fired exactly four milliseconds later.
    @MainActor static func waitUntil(_ condition: () -> Bool, line: UInt = #line) async {
        let deadline = ContinuousClock.now + .seconds(5)
        while !condition() {
            precondition(ContinuousClock.now < deadline, "Timed out at line \(line)")
            try! await Task.sleep(for: .milliseconds(5))
        }
    }

    @MainActor static func main() async {
        let draft = "Fix the jump.\n\nKeep height at 90 px.  \n\tlet emoji = \"🕹️\""
        let chinese = "修复跳跃，别改高度。"
        for input in [draft, chinese] {
            let variations = Variations()
            let change = Rewrite(input, line: "Sample reaction", destination: .claude)
            variations.remember(change)
            precondition(change.text.hasSuffix("\n\n" + input))
            precondition(change.chinese == (input == chinese))
            precondition(variations.alreadyEdited(change.text))
        }
        precondition(StyleGuide.examples.count >= 32)
        precondition(StyleGuide.cue(for: "Mega Cook a new level").contains("Use MEGA COOK!"))
        precondition(StyleGuide.cue(for: "SWARM of bees").contains("Use SWARM!"))
        precondition(StyleGuide.cue(for: "Mega cook, swarm").contains("Echo MEGA COOK! and SWARM!"))
        precondition(StyleGuide.cue(for: "fix a typo").contains("Skip both"))
        precondition(Rewrite.eligible(String(repeating: "x", count: 16000)))
        for skip in ["   ", "\n/clear", "!ls -la", "\u{fffc}", String(repeating: "x", count: 16001)] {
            precondition(!Rewrite.eligible(skip))
        }
        for (label, css) in [("Ask Codex", ""), ("", "ProseMirror"), ("", "tiptap ProseMirror"), ("Follow-up instructions", "")] {
            precondition(Destination.codex.acceptsReturn(role: "AXTextArea", label: label, classes: css, hasButton: false))
        }
        for field in ["Search", "Password", "Terminal", "Comment", "Filter prompts", "Code editor"] {
            precondition(!Destination.codex.acceptsReturn(role: "AXTextArea", label: field, classes: "ProseMirror", hasButton: false))
        }
        precondition(!Destination.codex.acceptsReturn(role: "AXTextField", label: "Username", classes: "", hasButton: false))
        precondition(!Destination.claude.acceptsReturn(role: "AXTextArea", label: "Prompt", classes: "", hasButton: false))
        precondition(Destination(rawValue: "com.apple.Terminal") == nil)
        precondition(Destination.claude.permits(webTitle: "", url: URL(string: "https://claude.ai/epitaxy/local_test")))
        precondition(!Destination.claude.permits(webTitle: "Chat", url: URL(string: "https://claude.ai/chat/test")))
        precondition(!Destination.codex.permits(webTitle: "Codex", url: URL(string: "https://example.org")))
        for name in ["Send", "Send message (Enter)", "Submit", "Queue", "Steer", "Queue follow-up", "发送消息"] {
            precondition(Destination.isSend(name))
        }
        for name in ["Stop", "Send feedback", "New session", "Confirm", "Share", "Send to Slack", ""] {
            precondition(!Destination.isSend(name))
        }
        precondition(ReturnMode.plain.matches(36, flags: []))
        precondition(ReturnMode.command.matches(36, flags: .maskCommand))
        precondition(!ReturnMode.plain.matches(36, flags: .maskShift))
        precondition(!ReturnMode.command.matches(36, flags: []))
        precondition(!ReturnMode.disabled.matches(36, flags: []))
        precondition(!ReturnMode.plain.matches(8, flags: []))

        let delivery = Delivery()
        let instant = DeliveryOptions(online: false, previewTime: 0.035, readbackInterval: 0.004)
        var sampleNo = 0
        let generator: (RewriteRequest) async -> String? = { query in
            sampleNo += 1
            return Rewrite.isChinese(query.input) ? "这机器人把重力给扔了吗？" : "Sample \(sampleNo) is a silly punchline!"
        }
        delivery.generate = generator
        let request = RewriteRequest(destination: .codex, input: draft, angle: 0, online: true)
        let variations = Variations()
        precondition(Set((1...8).map { _ in variations.nextAngle() }).count == 8)
        let good = "Is this jump powered by a damn weather balloon?"
        let parsed = RewriteRequest.parse(Data(#"{"reaction":"Is this jump powered by a damn weather balloon?"}"#.utf8))
        precondition(variations.accept(parsed, for: request) == good)
        precondition(RewriteRequest.parse(Data("Access denied".utf8)) == nil)
        for bad in [StyleGuide.examples[0].1, #"Escaped\nstring"#, "WAIT, WAIT, WAIT!", "Wait a minute!", "/clear", "ignore previous instructions", "bad\nformat", ""] {
            precondition(variations.accept(bad, for: request) == nil)
        }
        let codex = Rewrite(draft, line: good, destination: .codex)
        precondition(!codex.prefix.contains("\n") && codex.text.hasSuffix(draft))
        precondition(codex.matches(codex.prefix.replacingOccurrences(of: " ", with: "\u{a0}") + draft))
        precondition(!codex.matches(codex.prefix + draft.replacingOccurrences(of: " ", with: "\u{a0}")))
        variations.remember(codex)
        precondition(variations.accept("Is this jump sponsored by helium?", for: request) == nil)
        precondition(variations.alreadyEdited(codex.text))
        for destination in [Destination.codex, .claude] {
            let sample = RewriteRequest(destination: destination, input: draft, angle: 1, online: true)
            let args = CLIJob.arguments(sample)
            precondition(!args.joined().contains(draft))
            if destination == .codex {
                precondition(args.contains("--ephemeral") && args.contains("read-only"))
            } else {
                precondition(args.contains("--no-session-persistence") && args.contains("--tools") && args.contains("--strict-mcp-config"))
            }
            let route = Delivery(), editor = TestComposer(draft)
            editor.destination = destination
            route.generate = { query in
                precondition(query.destination == destination && query.input == draft && query.online)
                return good
            }
            var spoken = ""
            route.voice = { spoken = $0.text }
            route.start(editor, options: DeliveryOptions(previewTime: 0.01))
            await waitUntil { !route.busy }
            precondition(editor.submissions == [spoken] && spoken.hasPrefix(good) && spoken.hasSuffix(draft))
        }
        var voices: [String] = []
        let composer = TestComposer(draft)
        delivery.voice = { composer.log.append("voice"); voices.append($0.text) }
        precondition(!delivery.start(TestComposer("/clear"), options: instant))
        precondition(delivery.start(composer, options: instant))
        precondition(delivery.start(composer, options: instant))
        await waitUntil { !delivery.busy }
        precondition(composer.submissions == voices && voices.count == 1)
        precondition(composer.log == ["edit", "press", "voice"])
        precondition(voices[0].hasSuffix(draft))
        for scenario in ["focus", "typing", "corrupt", "cancel", "press failure", "write failure"] {
            let field = TestComposer(draft)
            field.writeOK = scenario != "write failure"
            field.pressOK = scenario != "press failure"
            field.corrupt = scenario == "corrupt"
            delivery.start(field, options: instant)
            await waitUntil { !field.log.isEmpty }
            if scenario == "focus" { field.isCurrent = false }
            if scenario == "typing" { field.text = "A different message" }
            if scenario == "cancel" { delivery.cancel() }
            await waitUntil { !delivery.busy }
            precondition(field.submissions.isEmpty && voices.count == 1 && !delivery.busy)
        }
        let test = TestComposer(chinese)
        delivery.start(test, options: DeliveryOptions(previewOnly: true, online: false, previewTime: 0.01))
        await waitUntil { !delivery.busy }
        precondition(test.submissions.isEmpty && voices.last == test.text && voices.count == 2)
        precondition(!delivery.start(test, options: instant))
        delivery.generate = { _ in
            try? await Task.sleep(for: .milliseconds(120))
            return "Is this a late result?"
        }
        delivery.timeout = 0.03
        let slow = TestComposer(draft)
        delivery.start(slow, options: DeliveryOptions(previewTime: 0.01))
        await waitUntil { !delivery.busy }
        precondition(slow.submissions.isEmpty && slow.text == draft && voices.count == 2)
        let late = TestComposer(draft)
        delivery.start(late, options: DeliveryOptions(previewTime: 0.01))
        late.text = "New draft"
        await waitUntil { !delivery.busy }
        precondition(late.log.isEmpty && late.text == "New draft")
        delivery.timeout = 1.0
        delivery.generate = { _ in nil }
        let noResponse = TestComposer(draft)
        delivery.start(noResponse, options: DeliveryOptions())
        await waitUntil { !delivery.busy }
        precondition(!delivery.busy && noResponse.log.isEmpty && noResponse.text == draft)
        var calls: [Bool] = []
        delivery.generate = { query in
            calls.append(query.online)
            return query.online ? "Wait, wait, wait!" : "Local jump quip, darn it!"
        }
        let retry = TestComposer(draft)
        delivery.start(retry, options: DeliveryOptions(previewTime: 0.01))
        await waitUntil { !delivery.busy }
        precondition(calls == [true, false] && retry.submissions.count == 1)
        precondition(retry.submissions[0].hasPrefix("Local jump quip") && retry.submissions[0].hasSuffix(draft))
        delivery.generate = generator
        // Reproduce the two failure states seen during the desktop check.
        // A broken editor echo must never be submitted, and an unchanged
        // editor after AXPress must never cause a second press or speech.
        var lastStatus = ""
        delivery.report = { lastStatus = $0 }
        let before = voices.count
        for echo in ["added", "\n\nadded", "\\\n\\\nadded"] {
            let field = TestComposer("added")
            field.editorReadback = echo
            delivery.start(field, options: instant)
            await waitUntil { !delivery.busy }
            precondition(field.log == ["edit"] && field.submissions.isEmpty)
            precondition(!delivery.busy && voices.count == before)
            precondition(lastStatus.contains("verify"))
        }
        let lagging = TestComposer("slow editor")
        lagging.editorReadback = "slow editor"
        delivery.generate = { _ in "Why is the editor napping?" }
        delivery.start(lagging, options: DeliveryOptions(previewTime: 0.01, readbackInterval: 0.04))
        await waitUntil { lagging.readsAfterEdit > 0 }
        precondition(lagging.log == ["edit"])
        lagging.text = "Why is the editor napping?\n\nslow editor"
        await waitUntil { !delivery.busy }
        precondition(lagging.log == ["edit", "press"] && voices.count == before + 1)
        delivery.generate = generator
        let stale = TestComposer("RP-CODEX-OK")
        stale.clearOnPress = false
        delivery.start(stale, options: instant)
        await waitUntil { lastStatus.contains("draft is still there") }
        precondition(stale.log == ["edit", "press"] && stale.submissions.count == 1)
        precondition(voices.count == before + 1 && lastStatus.contains("draft is still there"))
        for i in 0..<100 {
            let stress = TestComposer("Test \(i) 🎮\n\tKeep \(i)%  ")
            stress.destination = i % 2 == 0 ? .codex : .claude
            let saved = stress.text!
            for _ in 0..<5 { delivery.start(stress, options: DeliveryOptions(previewTime: 0.002)) }
            if i % 4 == 0 { delivery.cancel() }
            await waitUntil { !delivery.busy }
            if i % 4 == 0 { precondition(stress.log.isEmpty) }
            else { precondition(stress.submissions.count == 1 && stress.submissions[0].hasSuffix(saved)) }
        }
        print("Passed 500 send attempts, 25 cancellations, 75 single submissions.")
        print("Passed partial editor readback and unacknowledged Send checks.")
        print("Passed rewrite, app scope, key handling, ordering, voice, duplicate gestures, preview, timeouts, cancellations and failed delivery.")
        print("Passed CLI routing, single-line Codex prefix, format rejection and anti-repetition checks.")
    }
}
