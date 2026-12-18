@preconcurrency import ApplicationServices
import AppKit

enum ReturnMode: Int, CaseIterable {
    case plain, command, disabled
    func matches(_ code: Int64, flags: CGEventFlags) -> Bool {
        guard code == 36 || code == 76 else { return false }
        let modifiers = flags.intersection([.maskCommand, .maskControl, .maskAlternate, .maskShift])
        switch self {
        case .plain: return modifiers.isEmpty
        case .command: return modifiers == .maskCommand
        case .disabled: return false
        }
    }
}

private let handler: CGEventTapCallBack = { _, type, event, context in
    let monitor = Unmanaged<Monitor>.fromOpaque(context!).takeUnretainedValue()
    let swallow = MainActor.assumeIsolated { monitor.handle(type, event) }
    return swallow ? nil : Unmanaged.passUnretained(event)
}

@MainActor final class Monitor {
    let delivery = Delivery()
    var options = DeliveryOptions()
    var returnMode = ReturnMode.plain
    var enabled: Set<Destination> = [.codex, .claude]
    var status: (String, Bool) -> Void = { _, _ in }
    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    private var active: ActiveClient?
    private var axApp: AXUIElement?
    private var candidate: DesktopComposer?
    private var probing = false
    private var swallowedMouse = false
    private var swallowedKeys: Set<Int64> = []
    private let search = DispatchQueue(label: "RagePrompt.findComposer", qos: .userInitiated)

    func update(trusted: Bool) {
        let front = ActiveClient.front
        let client = front.flatMap { enabled.contains($0.destination) ? $0 : nil }
        if active != client || !trusted {
            delivery.cancel("App changed · Rewrite canceled")
            disconnect()
        }
        guard trusted else { status("Accessibility needed", false); return }
        guard let client else {
            status(enabled.isEmpty ? "Paused" : "Waiting for a coding app", false)
            return
        }
        if tap == nil {
            active = client
            axApp = client.connect()
            let mask = [CGEventType.keyDown, .keyUp, .leftMouseDown, .leftMouseUp].reduce(CGEventMask(0)) {
                $0 | (1 << $1.rawValue)
            }
            guard let port = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap,
                    options: .defaultTap, eventsOfInterest: mask, callback: handler,
                    userInfo: Unmanaged.passUnretained(self).toOpaque()) else {
                status("Event access unavailable · Reopen app", false)
                return
            }
            tap = port
            source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, port, 0)
            CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
            CGEvent.tapEnable(tap: port, enable: true)
        }
        guard !probing, !delivery.busy, let app = axApp else { return }
        probing = true
        search.async { [weak self] in
            let editor = DesktopComposer.find(client, app: app)
            DispatchQueue.main.async {
                guard let self else { return }
                self.probing = false
                guard self.active == client, !self.delivery.busy else { return }
                self.candidate = editor
                let ready = editor.map { $0.hasButton || self.returnMode != .disabled } ?? false
                let hint = !ready ? "Waiting for a draft" : editor?.hasButton == true ? "Ready to rewrite" : "Return ready"
                self.status(client.destination.name + " · " + hint, ready)
            }
        }
    }

    func disconnect() {
        if let tap { CFMachPortInvalidate(tap) }
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        tap = nil
        source = nil
        active = nil
        axApp = nil
        candidate = nil
        swallowedKeys.removeAll()
        swallowedMouse = false
    }

    fileprivate func handle(_ type: CGEventType, _ event: CGEvent) -> Bool {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            delivery.cancel("Input monitoring interrupted · Check the draft")
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return false
        }
        if event.getIntegerValueField(.eventSourceUserData) == DesktopComposer.replayTag { return false }
        guard let active, active == ActiveClient.front, enabled.contains(active.destination) else { return false }
        let code = (type == .keyDown || type == .keyUp) ? event.getIntegerValueField(.keyboardEventKeycode) : -1
        if type == .leftMouseUp {
            defer { swallowedMouse = false }
            return swallowedMouse
        }
        if type == .keyUp { return swallowedKeys.remove(code) != nil }

        let click = type == .leftMouseDown
        let sendKey = type == .keyDown && returnMode.matches(code, flags: event.flags)
        if type == .keyDown && swallowedKeys.contains(code) { return true }
        let point = click ? event.location : nil
        if delivery.busy {
            if sendKey || (click && candidate?.targets(point) == true) {
                if click { swallowedMouse = true } else { swallowedKeys.insert(code) }
                return true
            }
            // A click can simply move the caret. Verify identity and text
            // again at commit instead of canceling every pointer action.
            if !click { delivery.cancel(code == 53 ? "Canceled with Esc" : "Typing resumed · Rewrite canceled") }
            return false
        }
        guard click || sendKey else { return false }
        if click && !event.flags.intersection([.maskControl, .maskCommand, .maskAlternate, .maskShift]).isEmpty { return false }
        if sendKey && event.getIntegerValueField(.keyboardEventAutorepeat) != 0 { return false }

        // A very fast submission can precede the first background probe.
        let editor: DesktopComposer
        if let current = candidate, current.targets(point) {
            editor = current
        } else {
            guard let app = axApp, sendKey || DesktopComposer.hitSend(in: app, point: event.location),
                  let found = DesktopComposer.find(active, app: app,
                       deadline: ProcessInfo.processInfo.systemUptime + 0.09, keyOnly: sendKey),
                  found.targets(point) else {
                if sendKey { delivery.report("Return passed through · No matching prompt") }
                return false
            }
            editor = found
        }
        editor.captureReturn(sendKey ? event : nil)
        guard delivery.start(editor, options: options) else {
            delivery.report("Passed through · Check focus, draft or commands")
            return false
        }
        candidate = editor
        if click { swallowedMouse = true } else { swallowedKeys.insert(code) }
        return true
    }
}
