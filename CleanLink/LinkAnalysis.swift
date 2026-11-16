import Foundation

struct LinkParam: Identifiable, Equatable {
    let id: Int
    let name: String
    let value: String?
    let raw: String
    let category: ParamCategory
    let info: ParamInfo?

    var isRemovedByDefault: Bool { category == .tracking }
}

struct RevealItem: Identifiable, Equatable {
    let id: Int
    let name: String
    let value: String
    let detail: String
}

struct RevealGroup: Identifiable, Equatable {
    let kind: RevealKind
    let items: [RevealItem]

    var id: String { kind.rawValue }
}

struct LinkAnalysis {
    let input: String
    let original: String
    let url: URL
    let host: String
    let path: String
    let platformName: String?
    let params: [LinkParam]
    let groups: [RevealGroup]
    let defaultRemoved: Set<Int>

    func cleanedURL(removing removed: Set<Int>) -> String {
        guard var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            return original
        }
        let kept = params
            .filter { !removed.contains($0.id) }
            .map(\.raw)
        components.percentEncodedQuery = kept.isEmpty ? nil : kept.joined(separator: "&")
        return components.string ?? original
    }
}

enum LinkAnalyzer {
    static let sample = "https://www.bilibili.com/video/BV1xx411c7mD?p=1&share_source=QQ&share_medium=android&share_plat=android&share_session_id=00000000-0000-0000-0000-000000000000&share_tag=s_i&timestamp=1700000000&unique_k=DEMO123&up_id=123456&buvid=DEMO-DEVICE-ID&mid=DEMO-ACCOUNT-ID&from_spmid=tm.recommend.0.0&spmid=main.ugc-video-detail-vertical.0.0&plat_id=163&is_story_h5=true&-Arouter=story"

    static func analyze(_ text: String) -> LinkAnalysis? {
        guard let extracted = extractURL(from: text) else { return nil }
        guard let url = URL(string: extracted),
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let scheme = components.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let host = components.host,
              !host.isEmpty else {
            return nil
        }

        let platform = TrackingRules.platform(for: host)
        let rawQuery = components.percentEncodedQuery ?? ""
        let rawPairs = rawQuery.isEmpty
            ? []
            : rawQuery.split(separator: "&", omittingEmptySubsequences: false).map(String.init)

        var params: [LinkParam] = []
        for (index, raw) in rawPairs.enumerated() {
            guard !raw.isEmpty else { continue }
            let pieces = raw.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
            guard let first = pieces.first else { continue }
            let rawName = String(first)
            let name = rawName.removingPercentEncoding ?? rawName
            let rawValue = pieces.count > 1 ? String(pieces[1]) : nil
            let value = rawValue?.removingPercentEncoding ?? rawValue
            let (category, info) = classify(name: name, platform: platform)
            params.append(
                LinkParam(
                    id: index,
                    name: name,
                    value: value,
                    raw: raw,
                    category: category,
                    info: info
                )
            )
        }

        let defaultRemoved = Set(params.filter { $0.category == .tracking }.map(\.id))
        return LinkAnalysis(
            input: text,
            original: extracted,
            url: url,
            host: host,
            path: components.percentEncodedPath,
            platformName: platform?.name,
            params: params,
            groups: makeGroups(from: params),
            defaultRemoved: defaultRemoved
        )
    }

    static func extractURL(from text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        if let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) {
            let range = NSRange(trimmed.startIndex..<trimmed.endIndex, in: trimmed)
            if let match = detector.firstMatch(in: trimmed, options: [], range: range),
               let url = match.url {
                return trimURL(url.absoluteString)
            }
        }

        let pattern = #"https?://[^\s<>"']+"#
        if let regex = try? NSRegularExpression(pattern: pattern),
           let match = regex.firstMatch(
               in: trimmed,
               options: [],
               range: NSRange(trimmed.startIndex..<trimmed.endIndex, in: trimmed)
           ),
           let range = Range(match.range, in: trimmed) {
            return trimURL(String(trimmed[range]))
        }

        if !trimmed.contains(where: \.isWhitespace),
           trimmed.contains("."),
           !trimmed.contains("://") {
            return trimURL("https://" + trimmed)
        }

        return nil
    }

    static func displayValue(name: String, value: String?, kind: RevealKind) -> String {
        guard let value, !value.isEmpty else { return L10n.text("value.empty") }

        if kind == .time,
           value.allSatisfy({ $0.isNumber }),
           let raw = Double(value) {
            let seconds = value.count >= 13 ? raw / 1000 : raw
            if seconds > 946_684_800 && seconds < 4_102_444_800 {
                return timestampFormatter.string(from: Date(timeIntervalSince1970: seconds))
            }
        }

        switch (name.lowercased(), value.lowercased()) {
        case ("share_source", "qq"):
            return "QQ"
        case ("share_source", "wechat"), ("share_source", "weixin"):
            return L10n.text("value.wechat")
        case ("share_medium", "android"), ("share_plat", "android"):
            return "Android"
        case ("share_medium", "ios"), ("share_plat", "ios"):
            return "iOS"
        case ("-arouter", "story"):
            return L10n.text("value.story")
        case ("is_story_h5", "true"):
            return L10n.text("value.yes")
        case ("is_story_h5", "false"):
            return L10n.text("value.no")
        default:
            return value
        }
    }

    private static func trimURL(_ string: String) -> String {
        var result = string
        let trailing = CharacterSet(charactersIn: ".,;:!?)]}>，。；：！？）】》」』")
        while let last = result.last,
              last.unicodeScalars.allSatisfy({ trailing.contains($0) }) {
            result.removeLast()
        }
        return result
    }

    private static func classify(name: String, platform: PlatformRule?) -> (ParamCategory, ParamInfo?) {
        if let info = platform?.keep[name] { return (.functional, info) }
        if let info = platform?.remove[name] { return (.tracking, info) }
        if let prefix = platform?.removePrefixes.first(where: { name.hasPrefix($0.0) }) {
            return (.tracking, prefix.1)
        }
        if let info = TrackingRules.globalRemove[name] { return (.tracking, info) }
        if let prefix = TrackingRules.globalPrefixes.first(where: { name.hasPrefix($0.0) }) {
            return (.tracking, prefix.1)
        }
        return (.unknown, nil)
    }

    private static func makeGroups(from params: [LinkParam]) -> [RevealGroup] {
        let tracking = params.filter { $0.category == .tracking && $0.info != nil }
        let grouped = Dictionary(grouping: tracking) { $0.info!.kind }
        return grouped.map { kind, items in
            RevealGroup(
                kind: kind,
                items: items.map { param in
                    RevealItem(
                        id: param.id,
                        name: param.name,
                        value: displayValue(name: param.name, value: param.value, kind: kind),
                        detail: param.info?.detail ?? ""
                    )
                }
            )
        }
        .sorted { $0.kind.order < $1.kind.order }
    }

    private static let timestampFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter
    }()
}
