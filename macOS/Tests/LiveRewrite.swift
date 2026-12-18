import Foundation

private final class DemoEditor: Composer {
    let destination: Destination
    var isCurrent = true
    var text: String?
    var sent = [String]()
    init(_ destination: Destination, _ input: String) { self.destination = destination; text = input }
    func insert(_ rewrite: Rewrite) -> Bool { text = rewrite.text; return true }
    func submit() -> Bool { sent.append(text!); text = ""; return true }
}

@main struct LiveRewriteTests {
    @MainActor static func main() async {
        signal(SIGPIPE, SIG_IGN)
        var failures = 0
        let repeated = "My jump feels floaty. Keep its height unchanged."
        let prompts = ["i am testing it", repeated, repeated, "暂停菜单的按钮挡住了分数，不要改字号。",
                       "The coin count flashes twice.\nOnly fix the HUD. Keep 120 ms timing."]
        let service = Delivery()
        var generated = Set<String>()
        var primary = [Destination: Int]()
        for destination in [Destination.codex, .claude] {
            for prompt in prompts {
                let editor = DemoEditor(destination, prompt)
                var speech: Rewrite?, status = "", provider = ""
                service.voice = { speech = $0 }
                service.usedProvider = { provider = $0 }
                service.report = { status = $0 }
                let start = Date()
                service.start(editor, options: DeliveryOptions(previewTime: 0.015))
                while service.busy && -start.timeIntervalSinceNow < 15 {
                    try! await Task.sleep(for: .milliseconds(25))
                }
                let elapsed = String(format: "%.2fs", -start.timeIntervalSinceNow)
                if let s = speech, editor.sent == [s.text], s.text.hasSuffix(prompt), generated.insert(s.reaction).inserted {
                    if provider == destination.name { primary[destination, default: 0] += 1 }
                    print(destination.name, elapsed, provider, s.reaction)
                } else {
                    failures += 1
                    print("FAILED", destination.name, elapsed, status)
                }
                fflush(stdout)
            }
        }
        let local = RewriteRequest(destination: .codex, input: "My player slides on stairs.", angle: 0, online: false)
        let result = await local.generate()
        print("On-device model:", result ?? "unavailable")
        print("Direct CLI successes:", primary, "Distinct generated reactions:", generated.count)
        if failures != 0 || primary.count != 2 { exit(1) }
    }
}
