import Foundation
import Observation

enum CustomRuleAction: String, Codable, CaseIterable, Identifiable {
    case remove
    case keep

    var id: String { rawValue }
}

enum CustomMatchMode: String, Codable, CaseIterable, Identifiable {
    case exact
    case prefix
    case regex

    var id: String { rawValue }
}

struct CustomRuleParseError: Identifiable, Equatable {
    let id: Int
    let line: Int
    let source: String
    let reason: String
}

struct CustomRule: Identifiable, Codable, Equatable {
    var id: UUID
    var enabled: Bool
    var domain: String {
        didSet {
            let normalized = Self.normalizeDomain(domain)
            if domain != normalized {
                domain = normalized
            }
        }
    }
    var pattern: String {
        didSet {
            compiledRegex = Self.compileRegex(pattern: pattern, matchMode: matchMode)
        }
    }
    var matchMode: CustomMatchMode {
        didSet {
            compiledRegex = Self.compileRegex(pattern: pattern, matchMode: matchMode)
        }
    }
    var action: CustomRuleAction
    var note: String

    private var compiledRegex: NSRegularExpression?

    private enum CodingKeys: String, CodingKey {
        case id
        case enabled
        case domain
        case pattern
        case matchMode
        case action
        case note
    }

    init(
        id: UUID = UUID(),
        enabled: Bool = true,
        domain: String = "",
        pattern: String = "",
        matchMode: CustomMatchMode = .exact,
        action: CustomRuleAction = .remove,
        note: String = ""
    ) {
        let normalizedDomain = Self.normalizeDomain(domain)
        let trimmedPattern = pattern.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedPattern: String
        if matchMode == .prefix && trimmedPattern.hasSuffix("*") {
            resolvedPattern = String(trimmedPattern.dropLast())
        } else {
            resolvedPattern = trimmedPattern
        }

        self.id = id
        self.enabled = enabled
        self.domain = normalizedDomain
        self.pattern = resolvedPattern
        self.matchMode = matchMode
        self.action = action
        self.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        self.compiledRegex = Self.compileRegex(pattern: resolvedPattern, matchMode: matchMode)
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        let enabled = try container.decodeIfPresent(Bool.self, forKey: .enabled) ?? true
        let rawDomain = try container.decodeIfPresent(String.self, forKey: .domain) ?? ""
        let rawPattern = try container.decode(String.self, forKey: .pattern)
        let matchMode = try container.decode(CustomMatchMode.self, forKey: .matchMode)
        let action = try container.decode(CustomRuleAction.self, forKey: .action)
        let note = try container.decodeIfPresent(String.self, forKey: .note) ?? ""

        self.init(
            id: id,
            enabled: enabled,
            domain: rawDomain,
            pattern: rawPattern,
            matchMode: matchMode,
            action: action,
            note: note
        )
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(enabled, forKey: .enabled)
        try container.encode(domain, forKey: .domain)
        try container.encode(pattern, forKey: .pattern)
        try container.encode(matchMode, forKey: .matchMode)
        try container.encode(action, forKey: .action)
        try container.encode(note, forKey: .note)
    }

    static func == (lhs: CustomRule, rhs: CustomRule) -> Bool {
        lhs.id == rhs.id
            && lhs.enabled == rhs.enabled
            && lhs.domain == rhs.domain
            && lhs.pattern == rhs.pattern
            && lhs.matchMode == rhs.matchMode
            && lhs.action == rhs.action
            && lhs.note == rhs.note
    }

    var displayExpression: String {
        switch matchMode {
        case .exact:
            return pattern
        case .prefix:
            return pattern.hasSuffix("*") ? pattern : "\(pattern)*"
        case .regex:
            return "/\(pattern)/"
        }
    }

    func matches(host: String) -> Bool {
        let d = Self.normalizeDomain(domain)
        guard !d.isEmpty else { return true }
        var lowerHost = host.lowercased()
        while lowerHost.hasSuffix(".") {
            lowerHost.removeLast()
        }
        return lowerHost == d || lowerHost.hasSuffix("." + d)
    }

    func matchesParam(_ name: String, lowercased: String) -> Bool {
        guard !pattern.isEmpty else { return false }
        switch matchMode {
        case .exact:
            return lowercased == pattern.lowercased()
        case .prefix:
            return lowercased.hasPrefix(pattern.lowercased())
        case .regex:
            guard let regex = compiledRegex else { return false }
            let range = NSRange(name.startIndex..<name.endIndex, in: name)
            return regex.firstMatch(in: name, options: [], range: range) != nil
        }
    }

    static func isValidRegex(_ pattern: String) -> Bool {
        guard !pattern.isEmpty else { return false }
        return compileRegex(pattern: pattern, matchMode: .regex) != nil
    }

    static func normalizeDomain(_ raw: String) -> String {
        var trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else { return "" }

        if trimmed.contains("://"), let url = URL(string: trimmed), let host = url.host?.lowercased() {
            trimmed = host
        }
        if trimmed.hasPrefix("*.") {
            trimmed = String(trimmed.dropFirst(2))
        }
        while trimmed.hasPrefix(".") {
            trimmed.removeFirst()
        }
        while trimmed.hasSuffix("/") || trimmed.hasSuffix(".") {
            trimmed.removeLast()
        }
        return trimmed
    }

    private static func compileRegex(pattern: String, matchMode: CustomMatchMode) -> NSRegularExpression? {
        guard matchMode == .regex, !pattern.isEmpty else { return nil }
        return try? NSRegularExpression(pattern: pattern, options: [])
    }
}

enum CustomRuleParser {
    static func parse(_ text: String) -> (rules: [CustomRule], errors: [CustomRuleParseError]) {
        var rules: [CustomRule] = []
        var errors: [CustomRuleParseError] = []
        var nextErrorID = 0

        let lines = text.components(separatedBy: .newlines)
        for (index, rawLine) in lines.enumerated() {
            let lineNumber = index + 1
            let trimmed = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            if trimmed.hasPrefix("#") || trimmed.hasPrefix("//") {
                continue
            }

            let (rawBody, note) = splitRuleAndNote(trimmed)
            var body = rawBody.trimmingCharacters(in: .whitespaces)
            var enabled = true
            var action: CustomRuleAction = .remove

            while let first = body.first, first == "!" || first == "+" {
                if first == "!" {
                    enabled = false
                } else {
                    action = .keep
                }
                body = String(body.dropFirst()).trimmingCharacters(in: .whitespaces)
            }

            guard !body.isEmpty else {
                errors.append(
                    CustomRuleParseError(
                        id: nextErrorID,
                        line: lineNumber,
                        source: rawLine,
                        reason: L10n.text("customRules.emptyPattern")
                    )
                )
                nextErrorID += 1
                continue
            }

            var domain = ""
            var patternPart = body

            if !body.hasPrefix("/"), let colonIndex = findDomainSeparator(in: body) {
                domain = CustomRule.normalizeDomain(String(body[..<colonIndex]))
                patternPart = String(body[body.index(after: colonIndex)...]).trimmingCharacters(in: .whitespaces)

                while let first = patternPart.first, first == "!" || first == "+" {
                    if first == "!" {
                        enabled = false
                    } else {
                        action = .keep
                    }
                    patternPart = String(patternPart.dropFirst()).trimmingCharacters(in: .whitespaces)
                }
            }

            guard !patternPart.isEmpty else {
                errors.append(
                    CustomRuleParseError(
                        id: nextErrorID,
                        line: lineNumber,
                        source: rawLine,
                        reason: L10n.text("customRules.emptyPattern")
                    )
                )
                nextErrorID += 1
                continue
            }

            let matchMode: CustomMatchMode
            let pattern: String

            if patternPart.hasPrefix("/") {
                guard patternPart.count >= 2, patternPart.hasSuffix("/") else {
                    errors.append(
                        CustomRuleParseError(
                            id: nextErrorID,
                            line: lineNumber,
                            source: rawLine,
                            reason: L10n.text("customRules.invalidRegex")
                        )
                    )
                    nextErrorID += 1
                    continue
                }
                let inner = String(patternPart.dropFirst().dropLast())
                guard !inner.isEmpty else {
                    errors.append(
                        CustomRuleParseError(
                            id: nextErrorID,
                            line: lineNumber,
                            source: rawLine,
                            reason: L10n.text("customRules.emptyPattern")
                        )
                    )
                    nextErrorID += 1
                    continue
                }
                guard CustomRule.isValidRegex(inner) else {
                    errors.append(
                        CustomRuleParseError(
                            id: nextErrorID,
                            line: lineNumber,
                            source: rawLine,
                            reason: L10n.text("customRules.invalidRegex")
                        )
                    )
                    nextErrorID += 1
                    continue
                }
                matchMode = .regex
                pattern = inner
            } else if patternPart.hasSuffix("*") {
                let prefix = String(patternPart.dropLast()).trimmingCharacters(in: .whitespaces)
                guard !prefix.isEmpty else {
                    errors.append(
                        CustomRuleParseError(
                            id: nextErrorID,
                            line: lineNumber,
                            source: rawLine,
                            reason: L10n.text("customRules.emptyPattern")
                        )
                    )
                    nextErrorID += 1
                    continue
                }
                matchMode = .prefix
                pattern = prefix
            } else {
                matchMode = .exact
                pattern = patternPart
            }

            rules.append(
                CustomRule(
                    enabled: enabled,
                    domain: domain,
                    pattern: pattern,
                    matchMode: matchMode,
                    action: action,
                    note: note
                )
            )
        }

        return (rules, errors)
    }

    static func serialize(_ rules: [CustomRule]) -> String {
        rules.map { rule in
            var line = ""
            if !rule.enabled {
                line += "!"
            }
            if rule.action == .keep {
                line += "+"
            }
            if !rule.domain.isEmpty {
                line += "\(rule.domain): "
            }
            line += rule.displayExpression
            if !rule.note.isEmpty {
                line += " # \(rule.note)"
            }
            return line
        }
        .joined(separator: "\n")
    }

    private static func findDomainSeparator(in body: String) -> String.Index? {
        var idx = body.startIndex
        while idx < body.endIndex {
            if body[idx] == ":" {
                let after = body.index(after: idx)
                if body[after...].hasPrefix("//") {
                    idx = after
                    continue
                }
                return idx
            }
            idx = body.index(after: idx)
        }
        return nil
    }

    private static func splitRuleAndNote(_ trimmed: String) -> (body: String, note: String) {
        var inRegex = false
        var escaped = false
        var previousWasDelimiter = true
        var idx = trimmed.startIndex

        while idx < trimmed.endIndex {
            let ch = trimmed[idx]
            if escaped {
                escaped = false
                previousWasDelimiter = false
                idx = trimmed.index(after: idx)
                continue
            }

            if ch == "\\" && inRegex {
                escaped = true
                previousWasDelimiter = false
                idx = trimmed.index(after: idx)
                continue
            }

            if ch == "/" {
                if !inRegex && previousWasDelimiter {
                    inRegex = true
                    previousWasDelimiter = false
                    idx = trimmed.index(after: idx)
                    continue
                } else if inRegex {
                    inRegex = false
                    previousWasDelimiter = false
                    idx = trimmed.index(after: idx)
                    continue
                }
            }

            if !inRegex {
                let precededByWhitespace: Bool
                if idx > trimmed.startIndex {
                    let prev = trimmed[trimmed.index(before: idx)]
                    precededByWhitespace = prev.isWhitespace
                } else {
                    precededByWhitespace = false
                }

                if precededByWhitespace && ch == "#" {
                    let body = String(trimmed[..<idx]).trimmingCharacters(in: .whitespaces)
                    let note = String(trimmed[trimmed.index(after: idx)...]).trimmingCharacters(in: .whitespaces)
                    return (body, note)
                }

                if precededByWhitespace && trimmed[idx...].hasPrefix("//") {
                    let body = String(trimmed[..<idx]).trimmingCharacters(in: .whitespaces)
                    let note = String(trimmed[trimmed.index(idx, offsetBy: 2)...]).trimmingCharacters(in: .whitespaces)
                    return (body, note)
                }
            }

            previousWasDelimiter = ch.isWhitespace || ch == "+" || ch == "!" || ch == ":"
            idx = trimmed.index(after: idx)
        }

        return (trimmed, "")
    }
}

private enum CustomRuleSnapshotCache {
    static let lock = NSLock()
    nonisolated(unsafe) static var isInitialized = false
    nonisolated(unsafe) static var enabledRules: [CustomRule] = []
}

@MainActor
@Observable
final class CustomRuleStore {
    static let shared = CustomRuleStore()

    nonisolated static let storageKey = "customRules.v1"

    static let sampleRules: [CustomRule] = [
        CustomRule(domain: "bilibili.com", pattern: "share_", matchMode: .prefix, action: .remove),
        CustomRule(domain: "", pattern: "^xsec_", matchMode: .regex, action: .keep),
        CustomRule(domain: "", pattern: "^trk_", matchMode: .regex, action: .remove)
    ]

    var rules: [CustomRule]
    var revision: Int = 0

    var enabledCount: Int {
        rules.filter(\.enabled).count
    }

    init() {
        var loaded = Self.loadPersistedRules()
        #if DEBUG
        if loaded.isEmpty && UserDefaults.standard.bool(forKey: "demoSeedCustomRules") {
            loaded = Self.sampleRules
        }
        #endif
        self.rules = loaded
        Self.publishSnapshot(for: loaded)
    }

    func add(_ rule: CustomRule) {
        rules.append(rule)
        commitChanges()
    }

    func update(_ rule: CustomRule) {
        if let idx = rules.firstIndex(where: { $0.id == rule.id }) {
            rules[idx] = rule
        } else {
            rules.append(rule)
        }
        commitChanges()
    }

    func delete(at offsets: IndexSet) {
        for index in offsets.sorted(by: >) where rules.indices.contains(index) {
            rules.remove(at: index)
        }
        commitChanges()
    }

    func delete(id: UUID) {
        rules.removeAll { $0.id == id }
        commitChanges()
    }

    func toggle(id: UUID) {
        guard let idx = rules.firstIndex(where: { $0.id == id }) else { return }
        rules[idx].enabled.toggle()
        commitChanges()
    }

    func replaceAll(_ newRules: [CustomRule]) {
        rules = newRules
        commitChanges()
    }

    nonisolated static func activeSnapshot() -> [CustomRule] {
        CustomRuleSnapshotCache.lock.lock()
        defer { CustomRuleSnapshotCache.lock.unlock() }

        if CustomRuleSnapshotCache.isInitialized {
            return CustomRuleSnapshotCache.enabledRules
        }

        let loaded = loadPersistedRules().filter(\.enabled)
        CustomRuleSnapshotCache.enabledRules = loaded
        CustomRuleSnapshotCache.isInitialized = true
        return loaded
    }

    private func commitChanges() {
        persistRules(rules)
        Self.publishSnapshot(for: rules)
        revision &+= 1
    }

    private func persistRules(_ rules: [CustomRule]) {
        guard let data = try? JSONEncoder().encode(rules) else { return }
        SharedDefaults.set(data, forKey: Self.storageKey)
    }

    nonisolated private static func publishSnapshot(for rules: [CustomRule]) {
        let enabled = rules.filter(\.enabled)
        CustomRuleSnapshotCache.lock.lock()
        CustomRuleSnapshotCache.enabledRules = enabled
        CustomRuleSnapshotCache.isInitialized = true
        CustomRuleSnapshotCache.lock.unlock()
    }

    nonisolated private static func loadPersistedRules() -> [CustomRule] {
        guard let data = SharedDefaults.readData(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([CustomRule].self, from: data) else {
            return []
        }
        return decoded
    }
}
