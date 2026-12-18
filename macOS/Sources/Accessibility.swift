import AppKit
import ApplicationServices

private extension AXUIElement {
    func attribute(_ name: String) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(self, name as CFString, &value) == .success else { return nil }
        return value
    }
    func string(_ name: String) -> String { attribute(name) as? String ?? "" }
    func element(_ name: String) -> AXUIElement? {
        guard let value = attribute(name), CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return (value as! AXUIElement)
    }
    func writable(_ name: String) -> Bool {
        var settable = DarwinBoolean(false)
        return AXUIElementIsAttributeSettable(self, name as CFString, &settable) == .success && settable.boolValue
    }
    func set(_ name: String, _ value: CFTypeRef) -> Bool {
        AXUIElementSetAttributeValue(self, name as CFString, value) == .success
    }
    func same(_ other: AXUIElement?) -> Bool { other.map { CFEqual(self, $0) } ?? false }
    var role: String { string(kAXRoleAttribute) }
    var parent: AXUIElement? { element(kAXParentAttribute) }
    var children: [AXUIElement] { attribute(kAXChildrenAttribute) as? [AXUIElement] ?? [] }
    var frame: CGRect? {
        guard let p = attribute(kAXPositionAttribute), let s = attribute(kAXSizeAttribute),
              CFGetTypeID(p) == AXValueGetTypeID(), CFGetTypeID(s) == AXValueGetTypeID() else { return nil }
        var origin = CGPoint.zero
        var size = CGSize.zero
        guard AXValueGetValue(p as! AXValue, .cgPoint, &origin),
              AXValueGetValue(s as! AXValue, .cgSize, &size) else { return nil }
        return CGRect(origin: origin, size: size)
    }
    var isSend: Bool {
        guard role == kAXButtonRole, attribute(kAXEnabledAttribute) as? Bool != false else { return false }
        let name = [kAXTitleAttribute, kAXDescriptionAttribute, kAXHelpAttribute, kAXIdentifierAttribute]
            .lazy.map { self.string($0) }.first { !$0.isEmpty } ?? ""
        return Destination.isSend(name)
    }
    func hitButton(_ point: CGPoint) -> AXUIElement? {
        var item: AXUIElement?
        guard AXUIElementCopyElementAtPosition(self, Float(point.x), Float(point.y), &item) == .success else { return nil }
        for _ in 0..<5 {
            guard let node = item else { break }
            if node.role == kAXButtonRole { return node }
            item = node.parent
        }
        return nil
    }
}

struct ActiveClient: Equatable {
    let pid: pid_t
    let destination: Destination

    static var front: Self? {
        guard let front = NSWorkspace.shared.frontmostApplication,
              let target = Destination(rawValue: front.bundleIdentifier ?? "") else { return nil }
        return Self(pid: front.processIdentifier, destination: target)
    }

    func connect() -> AXUIElement {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.06)
        // Ask Chromium for accessibility elements, including contenteditable.
        _ = app.set("AXManualAccessibility", kCFBooleanTrue)
        return app
    }
}

final class DesktopComposer: Composer {
    let client: ActiveClient
    var destination: Destination { client.destination }
    private let app: AXUIElement
    private let field: AXUIElement
    private let window: AXUIElement
    private let button: AXUIElement?
    private var userReturn: CGEvent?
    static let replayTag: Int64 = 0x52504752544e
    var hasButton: Bool { button != nil }
    private let webArea: AXUIElement?
    private let documentURL: URL?

    private init(_ client: ActiveClient, _ app: AXUIElement, _ field: AXUIElement,
                 _ window: AXUIElement, _ button: AXUIElement?, _ webArea: AXUIElement?) {
        self.client = client
        self.app = app
        self.field = field
        self.window = window
        self.button = button
        self.webArea = webArea
        documentURL = webArea?.attribute(kAXURLAttribute) as? URL
    }

    var isCurrent: Bool {
        guard ActiveClient.front == client, window.same(app.element(kAXFocusedWindowAttribute)),
              field.same(app.element(kAXFocusedUIElementAttribute)),
              documentURL == (webArea?.attribute(kAXURLAttribute) as? URL) else { return false }
        return !hasPopup
    }

    private var hasPopup: Bool {
        if field.attribute(kAXExpandedAttribute) as? Bool == true { return true }
        guard let active = field.element("AXActiveDescendant") else { return false }
        let popups = [kAXMenuRole, kAXMenuItemRole, "AXListBox", "AXListBoxOption", "AXList"]
        return popups.contains(active.role) || popups.contains(active.parent?.role ?? "")
    }

    var text: String? { field.attribute(kAXValueAttribute) as? String }

    func targets(_ point: CGPoint?) -> Bool {
        if let point {
            guard let button, button.isSend else { return false }
            return button.same(app.hitButton(point))
        }
        // Delivery.start verifies actual focus and text immediately before
        // consuming the event. A keypress does not depend on the button.
        return field.same(app.element(kAXFocusedUIElementAttribute))
    }

    func captureReturn(_ event: CGEvent?) {
        userReturn = nil
        guard destination == .codex, let event, event.type == .keyDown,
              [36, 76].contains(event.getIntegerValueField(.keyboardEventKeycode)) else { return }
        userReturn = event.copy()
    }

    func insert(_ rewrite: Rewrite) -> Bool {
        // Claude exposes a settable multiline Prompt value. Prefer a single
        // atomic write there. Other editors may support only insertion.
        if client.destination == .claude && field.writable(kAXValueAttribute) {
            return field.set(kAXValueAttribute, rewrite.text as CFString)
        }
        // Insert at the start so that rich editor content can stay intact.
        // Do not use the clipboard or synthesize global typing.
        if field.writable(kAXSelectedTextRangeAttribute), field.writable(kAXSelectedTextAttribute) {
            var start = CFRange(location: 0, length: 0)
            if let position = AXValueCreate(.cfRange, &start),
               field.set(kAXSelectedTextRangeAttribute, position),
               let result = field.attribute(kAXSelectedTextRangeAttribute),
               CFGetTypeID(result) == AXValueGetTypeID() {
                var actual = CFRange()
                if AXValueGetValue(result as! AXValue, .cfRange, &actual), actual.location == 0, actual.length == 0,
                   isCurrent, text == rewrite.original {
                    if field.set(kAXSelectedTextAttribute, rewrite.prefix as CFString) { return true }
                }
            }
        }
        guard isCurrent, text == rewrite.original, field.writable(kAXValueAttribute) else { return false }
        return field.set(kAXValueAttribute, rewrite.text as CFString)
    }

    func submit() -> Bool {
        guard isCurrent else { return false }
        // An editor re-render may replace the AX button. Reacquire it only
        // before the first press, under the same verified field and window.
        if let down = userReturn {
            // Release the user's original Return to its original app only,
            // after verification. No additional button press or automatic retry.
            userReturn = nil
            guard let up = down.copy(), isCurrent else { return false }
            up.type = .keyUp
            for event in [down, up] {
                event.setIntegerValueField(.eventSourceUserData, value: Self.replayTag)
                event.timestamp = mach_absolute_time()
                event.postToPid(client.pid)
            }
            return true
        }
        let target: AXUIElement
        if let button, button.isSend {
            target = button
        } else {
            guard let fresh = Self.find(client, app: app, deadline: ProcessInfo.processInfo.systemUptime + 0.12),
                  field.same(fresh.field), window.same(fresh.window), fresh.isCurrent,
                  let replacement = fresh.button, replacement.isSend, isCurrent else { return false }
            target = replacement
        }
        return AXUIElementPerformAction(target, kAXPressAction as CFString) == .success
    }

    // Called off the event tap on a serial queue. Probe only roles, bounds and
    // control labels in the focused editor's surroundings. Never poll AXValue.
    static func hitSend(in app: AXUIElement, point: CGPoint) -> Bool {
        app.hitButton(point)?.isSend == true
    }

    static func find(_ client: ActiveClient, app: AXUIElement, deadline: TimeInterval = .infinity,
                     keyOnly: Bool = false) -> DesktopComposer? {
        guard let field = app.element(kAXFocusedUIElementAttribute),
              let window = app.element(kAXFocusedWindowAttribute),
              [kAXTextAreaRole, kAXTextFieldRole].contains(field.role),
              field.string(kAXSubroleAttribute) != kAXSecureTextFieldSubrole,
              field.attribute(kAXEnabledAttribute) as? Bool != false,
              let bounds = field.frame, bounds.width >= 90, bounds.height > 0 else { return nil }
        let label = [kAXDescriptionAttribute, kAXTitleAttribute, kAXPlaceholderValueAttribute, kAXIdentifierAttribute]
            .map { field.string($0) }.joined(separator: " ").lowercased()
        let classes = (field.attribute("AXDOMClassList") as? [String] ?? []).joined(separator: " ")
        let canReturn = client.destination.acceptsReturn(role: field.role, label: label, classes: classes, hasButton: false)
        guard canReturn || client.destination.acceptsReturn(role: field.role, label: label, classes: classes, hasButton: true) else { return nil }

        var path = [field]
        for _ in 0..<26 {
            guard ProcessInfo.processInfo.systemUptime < deadline, let parent = path.last?.parent else { break }
            path.append(parent)
            if ["AXWebArea", kAXWindowRole].contains(parent.role) { break }
        }
        let area = path.last?.role == "AXWebArea" ? path.last : nil
        let url = area?.attribute(kAXURLAttribute) as? URL
        let title = [area?.string(kAXTitleAttribute), area?.string(kAXDescriptionAttribute),
                     window.string(kAXTitleAttribute)].compactMap { $0 }.joined(separator: " ")
        guard client.destination.permits(webTitle: title, url: url),
              path.last?.same(window) == true || area != nil else { return nil }

        let keyTarget = canReturn ? DesktopComposer(client, app, field, window, nil, area) : nil
        if keyOnly, let keyTarget { return keyTarget }

        // Look only in adjacent subtrees, from the nearest common ancestor up.
        // Avoid the message history and sidebar, even for long conversations.
        var budget = 115
        let region = bounds.insetBy(dx: -165, dy: -125)
        func locate(_ node: AXUIElement, depth: Int) -> AXUIElement? {
            guard budget > 0, depth < 8, ProcessInfo.processInfo.systemUptime < deadline else { return nil }
            budget -= 1
            let role = node.role
            if role == kAXButtonRole {
                guard let rect = node.frame, !rect.isEmpty, region.intersects(rect),
                      rect.midX >= bounds.midX, node.isSend else { return nil }
                return node
            }
            guard [kAXGroupRole, kAXToolbarRole, "AXGenericContainer", "AXSection", "AXForm",
                   "AXUnknown", "AXScrollArea", "AXList"].contains(role) else { return nil }
            if let rect = node.frame, !rect.isEmpty && !region.intersects(rect) { return nil }
            let children = node.children
            guard children.count <= 25 else { return nil }
            for child in children.reversed() {
                if let found = locate(child, depth: depth + 1) { return found }
            }
            return nil
        }
        for i in 1..<min(path.count, 10) {
            let parent = path[i]
            if parent.same(area) || parent.same(window) || budget <= 0 { break }
            let peers = parent.children
            guard peers.count <= 22 else { break }
            for sibling in peers.reversed() where !sibling.same(path[i - 1]) {
                if let button = locate(sibling, depth: 0) {
                    return DesktopComposer(client, app, field, window, button, area)
                }
            }
        }
        return keyTarget
    }
}
