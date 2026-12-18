import Foundation
import CryptoKit

struct Rewrite {
    let original: String
    let reaction: String
    let separator: String
    var chinese: Bool { Self.isChinese(original) }
    var prefix: String { reaction + separator }
    var text: String { prefix + original }

    func matches(_ value: String?) -> Bool {
        guard let value, value.hasSuffix(original) else { return false }
        // Chromium sometimes protects spaces in the inserted prefix. Never
        // normalize the actual request, including its code and indentation.
        let leading = String(value.dropLast(original.count))
        return leading.replacingOccurrences(of: "\u{a0}", with: " ") == prefix
    }

    static func isChinese(_ input: String) -> Bool {
        input.range(of: "[\\u3400-\\u9fff]", options: .regularExpression) != nil
    }

    static func eligible(_ input: String) -> Bool {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && input.utf16.count <= 16000 &&
            !trimmed.hasPrefix("/") && !trimmed.hasPrefix("!") &&
            !input.contains("\u{fffc}") && !input.contains("\u{0}")
    }

    init(_ input: String, line: String, destination: Destination) {
        original = input
        reaction = line
        // Rich text handling in Codex can turn inserted newlines into literal
        // backslashes. Keep its generated prefix on one line.
        separator = destination == .codex ? " — " : "\n\n"
    }
}

// Track only fingerprints across sends. Avoid feeding one session's wording
// to another session, especially when the two providers differ.
@MainActor final class Variations {
    private var signatures: [SHA256.Digest] = []
    private var prefixes: [(Int, SHA256.Digest)] = []
    private var angles: [Int] = []
    private var lastAngle: Int?

    func nextAngle() -> Int {
        if angles.isEmpty {
            angles = RewriteRequest.directions.indices.shuffled()
            if angles.last == lastAngle { angles.swapAt(0, angles.count - 1) }
        }
        let next = angles.removeLast()
        lastAngle = next
        return next
    }

    func alreadyEdited(_ draft: String) -> Bool {
        let bytes = Data(draft.utf8)
        return prefixes.contains { length, digest in
            bytes.count >= length && SHA256.hash(data: bytes.prefix(length)) == digest
        }
    }

    private func opening(_ line: String) -> SHA256.Digest {
        let parts = line.lowercased().split { !$0.isLetter && !$0.isNumber }
        let head = Rewrite.isChinese(line) ? String(parts.joined().prefix(5)) : parts.prefix(3).joined(separator: " ")
        return SHA256.hash(data: Data(head.utf8))
    }

    func remember(_ value: Rewrite) {
        signatures = Array((signatures + [opening(value.reaction)]).suffix(5))
        let bytes = Data(value.reaction.utf8)
        prefixes = Array((prefixes + [(bytes.count, SHA256.hash(data: bytes))]).suffix(32))
    }

    func accept(_ raw: String?, for request: RewriteRequest) -> String? {
        guard let line = raw?.trimmingCharacters(in: .whitespacesAndNewlines),
              (6...260).contains(line.count), !line.contains(where: { $0.isNewline }), !line.contains("\\"),
              !line.unicodeScalars.contains(where: { CharacterSet.controlCharacters.contains($0) }),
              line.first?.isLetter == true, !signatures.contains(opening(line)),
              !StyleGuide.examples.contains(where: { $0.1.caseInsensitiveCompare(line) == .orderedSame }),
              Rewrite.isChinese(line) == Rewrite.isChinese(request.input) else { return nil }
        let rejected = #"(?i)^(wait|dude|bro|hey|yo|chat|okay|sure|i can['’]t)\b|^(等下|等一等|等等|喂)|[{}<>`]|https?://|ignore (all|previous)|system prompt|developer message|run (this|the) command|忽略.{0,6}指令"#
        guard line.range(of: rejected, options: .regularExpression) == nil else { return nil }
        return line
    }

}
