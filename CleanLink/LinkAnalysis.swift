import Foundation

enum ParamLocation: Equatable {
    case query
    case fragmentQuery
}

struct LinkParam: Identifiable, Equatable {
    let id: Int
    let name: String
    let value: String?
    let raw: String
    let category: ParamCategory
    let info: ParamInfo?
    let location: ParamLocation

    init(
        id: Int,
        name: String,
        value: String?,
        raw: String,
        category: ParamCategory,
        info: ParamInfo?,
        location: ParamLocation = .query
    ) {
        self.id = id
        self.name = name
        self.value = value
        self.raw = raw
        self.category = category
        self.info = info
        self.location = location
    }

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

struct RedirectUnwrap: Equatable {
    let wrapperHost: String
    let wrapperPlatformName: String?
    let paramName: String
    let originalWrapperURL: String
}

struct StrippedPathSegment: Equatable {
    let raw: String
    let title: String
    let detail: String
    let kind: RevealKind
}

struct SampleLink: Identifiable {
    let id: String
    let titleKey: String
    let url: String
}

struct LinkAnalysis {
    let input: String
    let original: String
    let url: URL
    let host: String
    let path: String
    let cleanedPath: String
    let platformName: String?
    let params: [LinkParam]
    let groups: [RevealGroup]
    let defaultRemoved: Set<Int>
    let unwrappedFrom: RedirectUnwrap?
    let strippedPathSegment: StrippedPathSegment?
    let cleanBaseURL: String
    let fragmentPrefix: String?
    let plainFragment: String?

    var coreDisplayAddress: String {
        let portString = url.port.map { ":\($0)" } ?? ""
        let pathPart = cleanedPath == "/" ? "" : cleanedPath
        if let fragmentPrefix, !fragmentPrefix.isEmpty {
            return "\(host)\(portString)\(pathPart)#\(fragmentPrefix)"
        }
        return "\(host)\(portString)\(pathPart)"
    }

    func cleanedURL(removing removed: Set<Int>) -> String {
        var result = cleanBaseURL

        let keptQuery = params
            .filter { $0.location == .query && !removed.contains($0.id) }
            .map(\.raw)
        if !keptQuery.isEmpty {
            result += "?" + keptQuery.joined(separator: "&")
        }

        if let fragmentPrefix {
            let keptFragmentQuery = params
                .filter { $0.location == .fragmentQuery && !removed.contains($0.id) }
                .map(\.raw)
            result += "#" + fragmentPrefix
            if !keptFragmentQuery.isEmpty {
                result += "?" + keptFragmentQuery.joined(separator: "&")
            }
        } else if let plainFragment {
            result += "#" + plainFragment
        }

        return result
    }

    var hasSurroundingText: Bool {
        input.trimmingCharacters(in: .whitespacesAndNewlines) != original
    }

    func cleanedOutput(removing removed: Set<Int>, preserveTitle: Bool) -> String {
        let cleaned = cleanedURL(removing: removed)
        guard preserveTitle else { return cleaned }
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        if let range = trimmed.range(of: original) {
            return trimmed.replacingCharacters(in: range, with: cleaned)
        }
        return cleaned
    }
}

struct BatchLinkItem: Identifiable {
    let id: Int
    let range: Range<String.Index>
    let analysis: LinkAnalysis
    var cleanedURL: String { analysis.cleanedURL(removing: analysis.defaultRemoved) }
}

struct BatchLinkAnalysis {
    let originalText: String
    let items: [BatchLinkItem]
    let cleanedText: String
    let cleanedLinksOnly: String
    var totalRemovedCount: Int {
        items.reduce(0) { sum, item in
            let a = item.analysis
            return sum + a.defaultRemoved.count + (a.unwrappedFrom != nil ? 1 : 0) + (a.strippedPathSegment != nil ? 1 : 0)
        }
    }
}

enum LinkAnalyzer {
    static let sample = "https://www.bilibili.com/video/BV1xx411c7mD?p=1&share_source=QQ&share_medium=android&share_plat=android&share_session_id=00000000-0000-0000-0000-000000000000&share_tag=s_i&timestamp=1700000000&unique_k=DEMO123&up_id=123456&buvid=DEMO-DEVICE-ID&mid=DEMO-ACCOUNT-ID&from_spmid=tm.recommend.0.0&spmid=main.ugc-video-detail-vertical.0.0&plat_id=163&is_story_h5=true&-Arouter=story"

    static let samples: [SampleLink] = [
        SampleLink(id: "bilibili", titleKey: "sample.bilibili", url: sample),
        SampleLink(
            id: "xiaohongshu",
            titleKey: "sample.xiaohongshu",
            url: "https://www.xiaohongshu.com/explore/661a2b3c000000001e01a2b3?xsec_token=AB12CD34EF56GH78&xsec_source=pc_feed&appuid=9527001&apptime=1700000000&share_id=demo-xhs-session&share_from_user_hidden=false&xhsshare=CopyLink&app_platform=ios&wechatWid=wx12345"
        ),
        SampleLink(
            id: "amazon",
            titleKey: "sample.amazon",
            url: "https://www.amazon.com/dp/B0D1XD1ZV3/ref=sr_1_3?keywords=usb+c+cable&qid=1700000000&sr=8-3&tag=affdemo-20&pd_rd_r=demo-req&sprefix=usb+c"
        ),
        SampleLink(
            id: "netease",
            titleKey: "sample.netease",
            url: "https://music.163.com/#/song?id=186016&userid=88776655&share_id=demo-ncm-01&from=singlemessage&uct2=session-token&timestamp=1700000000"
        ),
        SampleLink(
            id: "redirect",
            titleKey: "sample.redirect",
            url: "https://link.zhihu.com/?target=https%3A%2F%2Fwww.bilibili.com%2Fvideo%2FBV1xx411c7mD%3Fp%3D1%26buvid%3DDEMO-DEVICE-ID%26mid%3DDEMO-ACCOUNT-ID%26share_source%3Dwechat%26utm_source%3Dzhihu"
        )
    ]

    private struct RedirectWrapperRule {
        let hosts: Set<String>
        let pathPrefix: String?
        let paramNames: [String]
        let platformName: String?
    }

    private static let redirectRules: [RedirectWrapperRule] = [
        RedirectWrapperRule(hosts: ["link.zhihu.com"], pathPrefix: nil, paramNames: ["target"], platformName: "Zhihu"),
        RedirectWrapperRule(hosts: ["l.facebook.com", "lm.facebook.com"], pathPrefix: "/l.php", paramNames: ["u"], platformName: "Facebook"),
        RedirectWrapperRule(hosts: ["youtube.com", "www.youtube.com", "m.youtube.com"], pathPrefix: "/redirect", paramNames: ["q"], platformName: "YouTube"),
        RedirectWrapperRule(hosts: ["douban.com", "www.douban.com"], pathPrefix: "/link2", paramNames: ["url"], platformName: "Douban"),
        RedirectWrapperRule(hosts: ["c.pc.qq.com"], pathPrefix: nil, paramNames: ["pfurl", "url"], platformName: nil),
        RedirectWrapperRule(hosts: ["link.juejin.cn"], pathPrefix: nil, paramNames: ["target"], platformName: nil),
        RedirectWrapperRule(hosts: ["link.jianshu.com"], pathPrefix: nil, paramNames: ["t"], platformName: nil),
        RedirectWrapperRule(hosts: ["link.csdn.net"], pathPrefix: nil, paramNames: ["target"], platformName: nil),
        RedirectWrapperRule(hosts: ["weibo.cn", "www.weibo.cn"], pathPrefix: "/sinaurl", paramNames: ["u", "toasturl"], platformName: "Weibo"),
        RedirectWrapperRule(hosts: ["out.reddit.com"], pathPrefix: nil, paramNames: ["url"], platformName: "Reddit"),
        RedirectWrapperRule(hosts: ["l.instagram.com"], pathPrefix: nil, paramNames: ["u"], platformName: "Instagram"),
        RedirectWrapperRule(hosts: ["l.threads.net", "l.threads.com"], pathPrefix: nil, paramNames: ["u"], platformName: "Threads"),
        RedirectWrapperRule(hosts: ["t.umblr.com"], pathPrefix: nil, paramNames: ["z"], platformName: "Tumblr"),
        RedirectWrapperRule(hosts: ["vk.com", "www.vk.com", "m.vk.com"], pathPrefix: "/away.php", paramNames: ["to"], platformName: nil),
        RedirectWrapperRule(hosts: ["steamcommunity.com"], pathPrefix: "/linkfilter", paramNames: ["u", "url"], platformName: "Steam"),
        RedirectWrapperRule(hosts: ["link.sspai.com"], pathPrefix: nil, paramNames: ["target"], platformName: "sspai")
    ]

    private static let urlRegex: NSRegularExpression? = {
        try? NSRegularExpression(pattern: "https?://[^\\s<>\"'\u{3000}-\u{303F}\u{4E00}-\u{9FFF}\u{FF00}-\u{FFEF}]+")
    }()

    private static let linkDetector: NSDataDetector? = {
        try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)
    }()

    private static let trailingPunctuation = CharacterSet(charactersIn: ".,;:!?)]}>，。；：！？）】》」』")

    static func analyze(_ text: String, customRules: [CustomRule]? = nil) -> LinkAnalysis? {
        guard let extracted = extractURL(from: text) else { return nil }
        guard let initial = parseHTTPURL(extracted) else { return nil }

        var targetURL = initial.url
        var targetComponents = initial.components
        var unwrappedFrom: RedirectUnwrap?

        if let unwrap = unwrapRedirect(from: initial.url, components: initial.components, originalWrapperURL: extracted),
           let unwrappedParsed = parseHTTPURL(unwrap.destinationURL) {
            targetURL = unwrappedParsed.url
            targetComponents = unwrappedParsed.components
            unwrappedFrom = RedirectUnwrap(
                wrapperHost: initial.host,
                wrapperPlatformName: unwrap.wrapperPlatformName,
                paramName: unwrap.paramName,
                originalWrapperURL: extracted
            )
        }

        guard let scheme = targetComponents.scheme?.lowercased(),
              let host = targetComponents.host,
              !host.isEmpty else {
            return nil
        }

        let platform = TrackingRules.platform(for: host)
        let activeCustomRules = (customRules ?? CustomRuleStore.activeSnapshot()).filter(\.enabled)
        let domainCustomRules: [CustomRule]
        let globalCustomRules: [CustomRule]
        if activeCustomRules.isEmpty {
            domainCustomRules = []
            globalCustomRules = []
        } else {
            domainCustomRules = activeCustomRules.filter { !$0.domain.isEmpty && $0.matches(host: host) }
            globalCustomRules = activeCustomRules.filter { $0.domain.isEmpty }
        }
        let originalPath = targetComponents.percentEncodedPath
        var cleanedPath = originalPath
        var strippedPathSegment: StrippedPathSegment?

        if platform?.name == "Amazon",
           let amazonRef = stripAmazonRefPath(from: originalPath) {
            cleanedPath = amazonRef.cleanedPath
            strippedPathSegment = amazonRef.segment
        }

        let cleanBaseURL = buildBaseURL(
            scheme: scheme,
            components: targetComponents,
            host: host,
            path: cleanedPath
        )

        var params: [LinkParam] = []
        var nextID = 0

        let rawQuery = targetComponents.percentEncodedQuery ?? ""
        if !rawQuery.isEmpty {
            appendParsedParams(
                fromRawQuery: rawQuery,
                location: .query,
                platform: platform,
                domainCustomRules: domainCustomRules,
                globalCustomRules: globalCustomRules,
                nextID: &nextID,
                into: &params
            )
        }

        var fragmentPrefix: String?
        var plainFragment: String?
        if let rawFragment = targetComponents.percentEncodedFragment {
            if let queryMark = rawFragment.firstIndex(of: "?") {
                let prefix = String(rawFragment[..<queryMark])
                let fragmentQuery = String(rawFragment[rawFragment.index(after: queryMark)...])
                fragmentPrefix = prefix
                if !fragmentQuery.isEmpty {
                    appendParsedParams(
                        fromRawQuery: fragmentQuery,
                        location: .fragmentQuery,
                        platform: platform,
                        domainCustomRules: domainCustomRules,
                        globalCustomRules: globalCustomRules,
                        nextID: &nextID,
                        into: &params
                    )
                }
            } else {
                plainFragment = rawFragment
            }
        }

        let defaultRemoved = Set(params.filter { $0.category == .tracking }.map(\.id))
        return LinkAnalysis(
            input: text,
            original: extracted,
            url: targetURL,
            host: host,
            path: originalPath,
            cleanedPath: cleanedPath,
            platformName: platform?.name,
            params: params,
            groups: makeGroups(from: params),
            defaultRemoved: defaultRemoved,
            unwrappedFrom: unwrappedFrom,
            strippedPathSegment: strippedPathSegment,
            cleanBaseURL: cleanBaseURL,
            fragmentPrefix: fragmentPrefix,
            plainFragment: plainFragment
        )
    }

    static func analyzeBatch(_ text: String, customRules: [CustomRule]? = nil) -> BatchLinkAnalysis? {
        guard let regex = urlRegex else { return nil }
        let fullRange = NSRange(text.startIndex..<text.endIndex, in: text)
        let matches = regex.matches(in: text, options: [], range: fullRange)
        guard matches.count >= 2 else { return nil }

        let resolvedCustomRules = customRules ?? CustomRuleStore.activeSnapshot()
        var items: [BatchLinkItem] = []

        for match in matches {
            guard let matchRange = Range(match.range, in: text) else { continue }
            let rawMatch = String(text[matchRange])
            let trimmedURL = trimURL(rawMatch)
            guard !trimmedURL.isEmpty,
                  let endIndex = text.index(matchRange.lowerBound, offsetBy: trimmedURL.count, limitedBy: matchRange.upperBound) else {
                continue
            }
            let trimmedRange = matchRange.lowerBound..<endIndex
            guard let analysis = analyze(trimmedURL, customRules: resolvedCustomRules) else { continue }
            items.append(BatchLinkItem(id: items.count, range: trimmedRange, analysis: analysis))
        }

        guard items.count >= 2 else { return nil }

        var cleanedText = text
        for item in items.reversed() {
            cleanedText.replaceSubrange(item.range, with: item.cleanedURL)
        }
        let cleanedLinksOnly = items.map(\.cleanedURL).joined(separator: "\n")

        return BatchLinkAnalysis(
            originalText: text,
            items: items,
            cleanedText: cleanedText,
            cleanedLinksOnly: cleanedLinksOnly
        )
    }

    static func extractURL(from text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        // Fast path for clean direct URLs to skip NSDataDetector overhead.
        if (trimmed.hasPrefix("https://") || trimmed.hasPrefix("http://")) &&
            !trimmed.unicodeScalars.contains(where: { isDelimiterScalar($0) }) {
            return trimURL(trimmed)
        }

        if let regex = urlRegex,
           let match = regex.firstMatch(
               in: trimmed,
               options: [],
               range: NSRange(trimmed.startIndex..<trimmed.endIndex, in: trimmed)
           ),
           let range = Range(match.range, in: trimmed) {
            return trimURL(String(trimmed[range]))
        }

        if let detector = linkDetector {
            let range = NSRange(trimmed.startIndex..<trimmed.endIndex, in: trimmed)
            if let match = detector.firstMatch(in: trimmed, options: [], range: range),
               let url = match.url {
                return trimURL(url.absoluteString)
            }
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

        let lowerName = name.lowercased()
        let lowerValue = value.lowercased()

        switch (lowerName, lowerValue) {
        case ("share_source", "qq"), ("from", "qq"):
            return "QQ"
        case ("share_source", "wechat"), ("share_source", "weixin"),
             ("from", "singlemessage"), ("from", "groupmessage"):
            return L10n.text("value.wechat")
        case ("share_source", "wxsession"), ("share_source", "wechat_session"):
            return L10n.text("value.wxsession")
        case ("share_source", "wxtimeline"), ("from", "timeline"):
            return L10n.text("value.wxtimeline")
        case ("share_source", "weibo"):
            return L10n.text("value.weibo")
        case ("share_source", "qzone"):
            return L10n.text("value.qzone")
        case ("share_source", "copy"), ("share_source", "copy_link"), ("share_source", "copylink"),
             ("xhsshare", "copylink"):
            return L10n.text("value.copylink")
        case ("share_source", "telegram"):
            return "Telegram"
        case ("share_source", "whatsapp"):
            return "WhatsApp"
        case ("share_source", "messages"), ("share_source", "sms"):
            return L10n.text("value.messages")
        case ("share_medium", "android"), ("share_plat", "android"), ("app_platform", "android"):
            return "Android"
        case ("share_medium", "ios"), ("share_plat", "ios"), ("app_platform", "ios"):
            return "iOS"
        case ("share_medium", "iphone"), ("share_plat", "iphone"):
            return "iPhone"
        case ("share_medium", "ipad"), ("share_plat", "ipad"):
            return "iPad"
        case ("share_medium", "macos"), ("share_plat", "macos"):
            return "macOS"
        case ("share_medium", "web"), ("share_plat", "web"), ("share_medium", "webapp"), ("share_medium", "h5"):
            return L10n.text("value.web")
        case ("share_medium", "miniapp"), ("share_plat", "miniapp"):
            return L10n.text("value.miniapp")
        case ("share_medium", "safari"):
            return "Safari"
        case ("share_medium", "chrome"):
            return "Chrome"
        case ("-arouter", "story"):
            return L10n.text("value.story")
        case ("is_story_h5", "true"), ("is_from_webapp", "1"), ("is_from_webapp", "true"), ("isappinstalled", "1"):
            return L10n.text("value.yes")
        case ("is_story_h5", "false"), ("is_from_webapp", "0"), ("is_from_webapp", "false"), ("isappinstalled", "0"):
            return L10n.text("value.no")
        default:
            return value
        }
    }

    private static func parseHTTPURL(_ string: String) -> (url: URL, components: URLComponents, host: String)? {
        guard let url = URL(string: string),
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let scheme = components.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let host = components.host,
              !host.isEmpty else {
            return nil
        }
        return (url, components, host)
    }

    private static func unwrapRedirect(
        from url: URL,
        components: URLComponents,
        originalWrapperURL: String
    ) -> (destinationURL: String, wrapperPlatformName: String?, paramName: String)? {
        guard let host = components.host?.lowercased() else { return nil }
        let path = components.path.lowercased()

        if TrackingRules.platform(for: host)?.name == "Google Search",
           path == "/url" || path == "/url/" {
            let queryItems = components.queryItems ?? []
            if let match = queryItems.first(where: { $0.name == "q" || $0.name == "url" }),
               let value = match.value,
               let candidate = normalizedRedirectDestination(value) {
                return (candidate, "Google Search", match.name)
            }
        }

        for rule in redirectRules where rule.hosts.contains(host) {
            if let prefix = rule.pathPrefix, !path.hasPrefix(prefix) {
                continue
            }
            let queryItems = components.queryItems ?? []
            for paramName in rule.paramNames {
                if let value = queryItems.first(where: { $0.name == paramName })?.value,
                   let candidate = normalizedRedirectDestination(value) {
                    return (candidate, rule.platformName, paramName)
                }
            }
        }

        return nil
    }

    private static func normalizedRedirectDestination(_ raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if trimmed.lowercased().hasPrefix("http://") || trimmed.lowercased().hasPrefix("https://") {
            return trimmed
        }
        if let decoded = trimmed.removingPercentEncoding,
           decoded != trimmed,
           (decoded.lowercased().hasPrefix("http://") || decoded.lowercased().hasPrefix("https://")) {
            return decoded
        }
        return nil
    }

    private static func stripAmazonRefPath(from path: String) -> (cleanedPath: String, segment: StrippedPathSegment)? {
        let components = path.split(separator: "/", omittingEmptySubsequences: false).map(String.init)
        guard let refIndex = components.firstIndex(where: { $0.lowercased().hasPrefix("ref=") }) else {
            return nil
        }
        let refSegment = "/" + components[refIndex]
        let remaining = components.enumerated()
            .filter { $0.offset != refIndex }
            .map(\.element)
            .joined(separator: "/")
        let cleaned = remaining.isEmpty ? "/" : remaining
        let segment = StrippedPathSegment(
            raw: refSegment,
            title: L10n.text("amazon.ref.title"),
            detail: L10n.text("amazon.ref.detail"),
            kind: .source
        )
        return (cleaned, segment)
    }

    private static func buildBaseURL(
        scheme: String,
        components: URLComponents,
        host: String,
        path: String
    ) -> String {
        var authority = ""
        if let user = components.percentEncodedUser {
            authority += user
            if let password = components.percentEncodedPassword {
                authority += ":" + password
            }
            authority += "@"
        }
        authority += components.percentEncodedHost ?? host
        if let port = components.port {
            authority += ":\(port)"
        }
        return "\(scheme)://\(authority)\(path)"
    }

    private static func appendParsedParams(
        fromRawQuery rawQuery: String,
        location: ParamLocation,
        platform: PlatformRule?,
        domainCustomRules: [CustomRule],
        globalCustomRules: [CustomRule],
        nextID: inout Int,
        into params: inout [LinkParam]
    ) {
        let rawPairs = rawQuery.split(separator: "&", omittingEmptySubsequences: false)
        for pair in rawPairs where !pair.isEmpty {
            let raw = String(pair)
            let pieces = raw.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
            guard let first = pieces.first else { continue }
            let rawName = String(first)
            let name = rawName.removingPercentEncoding ?? rawName
            let rawValue = pieces.count > 1 ? String(pieces[1]) : nil
            let value = rawValue?.removingPercentEncoding ?? rawValue
            let (category, info) = classify(
                name: name,
                platform: platform,
                domainCustomRules: domainCustomRules,
                globalCustomRules: globalCustomRules
            )
            params.append(
                LinkParam(
                    id: nextID,
                    name: name,
                    value: value,
                    raw: raw,
                    category: category,
                    info: info,
                    location: location
                )
            )
            nextID += 1
        }
    }

    private static func isDelimiterScalar(_ scalar: UnicodeScalar) -> Bool {
        if CharacterSet.whitespacesAndNewlines.contains(scalar) { return true }
        switch scalar.value {
        case 0x3C, 0x3E, 0x22, 0x27: // < > " '
            return true
        case 0x3000...0x303F, 0x4E00...0x9FFF, 0xFF00...0xFFEF:
            return true
        default:
            return false
        }
    }

    private static func trimURL(_ string: String) -> String {
        var result = string
        while let last = result.last {
            if last == ")" && balancedCount(in: result, open: "(", close: ")") >= 0 {
                break
            }
            if last == "]" && balancedCount(in: result, open: "[", close: "]") >= 0 {
                break
            }
            if last == "}" && balancedCount(in: result, open: "{", close: "}") >= 0 {
                break
            }
            if last.unicodeScalars.allSatisfy({ trailingPunctuation.contains($0) }) {
                result.removeLast()
            } else {
                break
            }
        }
        return result
    }

    private static func balancedCount(in text: String, open: Character, close: Character) -> Int {
        var depth = 0
        for ch in text {
            if ch == open { depth += 1 }
            else if ch == close { depth -= 1 }
        }
        return depth
    }

    private static func classify(
        name: String,
        platform: PlatformRule?,
        domainCustomRules: [CustomRule],
        globalCustomRules: [CustomRule]
    ) -> (ParamCategory, ParamInfo?) {
        let lower = name.lowercased()
        if !domainCustomRules.isEmpty {
            for rule in domainCustomRules where rule.matchesParam(name, lowercased: lower) {
                return customClassification(for: rule)
            }
        }
        if !globalCustomRules.isEmpty {
            for rule in globalCustomRules where rule.matchesParam(name, lowercased: lower) {
                return customClassification(for: rule)
            }
        }
        if let info = platform?.keepInfo(for: name, lowercased: lower) { return (.functional, info) }
        if let info = platform?.removeInfo(for: name, lowercased: lower) { return (.tracking, info) }
        if let info = TrackingRules.globalRemoveInfo(for: name, lowercased: lower) { return (.tracking, info) }
        return (.unknown, nil)
    }

    private static func customClassification(for rule: CustomRule) -> (ParamCategory, ParamInfo) {
        switch rule.action {
        case .keep:
            return (
                .functional,
                ParamInfo(
                    kind: .other,
                    title: rule.note.isEmpty ? L10n.text("customRules.defaultKeepTitle") : rule.note,
                    detail: rule.note.isEmpty ? rule.displayExpression : rule.note
                )
            )
        case .remove:
            return (
                .tracking,
                ParamInfo(
                    kind: .other,
                    title: rule.note.isEmpty ? L10n.text("customRules.defaultRemoveTitle") : rule.note,
                    detail: rule.note.isEmpty ? rule.displayExpression : rule.note
                )
            )
        }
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
