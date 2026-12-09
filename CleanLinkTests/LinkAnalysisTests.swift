import XCTest
@testable import CleanLink

final class LinkAnalysisTests: XCTestCase {
    func testBilibiliSampleStripsTracking() throws {
        let analysis = try XCTUnwrap(LinkAnalyzer.analyze(LinkAnalyzer.sample))

        XCTAssertEqual(analysis.platformName, "Bilibili")
        XCTAssertEqual(
            analysis.cleanedURL(removing: analysis.defaultRemoved),
            "https://www.bilibili.com/video/BV1xx411c7mD?p=1"
        )
        XCTAssertEqual(
            analysis.groups.map(\.kind),
            [.account, .device, .session, .source, .time, .referrer, .creator, .other]
        )
    }

    func testXiaohongshuKeepsAccessToken() throws {
        let analysis = try XCTUnwrap(
            LinkAnalyzer.analyze(
                "https://www.xiaohongshu.com/explore/abc?xsec_token=XYZ987&appuid=123"
            )
        )

        XCTAssertEqual(analysis.platformName, "Xiaohongshu")
        XCTAssertEqual(
            analysis.cleanedURL(removing: analysis.defaultRemoved),
            "https://www.xiaohongshu.com/explore/abc?xsec_token=XYZ987"
        )
        XCTAssertEqual(analysis.params.first { $0.name == "xsec_token" }?.category, .functional)
        XCTAssertEqual(analysis.params.first { $0.name == "appuid" }?.category, .tracking)
    }

    func testRedNoteQQShareStripsAllTrackersAndKeepsXsecTokens() throws {
        let raw = "https://www.rednote.com/discovery/item/6b18be3c00000000040190bf?app_platform=android&ignoreEngage=true&app_version=9.57.0&share_from_user_hidden=true&xsec_source=app_share&type=normal&xsec_token=DEMO_XSEC_TOKEN%3D&author_share=1&commentAnchorType=0&xhsshare=QQ&shareRedId=DEMO_RED_ID&apptime=1796807906&share_id=1b0f7e4240174ab0ab4525fb344a09d8&share_channel=qq&track_code=DEMO_TRACK&qq_aio_chat_type=3"
        let analysis = try XCTUnwrap(LinkAnalyzer.analyze(raw))

        XCTAssertEqual(analysis.platformName, "Xiaohongshu")
        XCTAssertEqual(analysis.defaultRemoved.count, 14)
        XCTAssertEqual(
            analysis.cleanedURL(removing: analysis.defaultRemoved),
            "https://www.rednote.com/discovery/item/6b18be3c00000000040190bf?xsec_source=app_share&xsec_token=DEMO_XSEC_TOKEN%3D"
        )

        let generic = try XCTUnwrap(
            LinkAnalyzer.analyze("https://example.com/post?id=1&qq_aio_chat_type=3&track_code=abc")
        )
        XCTAssertEqual(
            generic.cleanedURL(removing: generic.defaultRemoved),
            "https://example.com/post?id=1"
        )
    }

    func testYouTubeRemovesShareTokenButKeepsTimestamp() throws {
        let analysis = try XCTUnwrap(
            LinkAnalyzer.analyze("https://youtu.be/abc?si=tracking123&t=42")
        )

        XCTAssertEqual(
            analysis.cleanedURL(removing: analysis.defaultRemoved),
            "https://youtu.be/abc?t=42"
        )
    }

    func testGenericAdParametersAreRemoved() throws {
        let analysis = try XCTUnwrap(
            LinkAnalyzer.analyze(
                "https://example.com/page?utm_source=news&utm_medium=email&fbclid=abc&id=42"
            )
        )

        XCTAssertNil(analysis.platformName)
        XCTAssertEqual(
            analysis.cleanedURL(removing: analysis.defaultRemoved),
            "https://example.com/page?id=42"
        )
        XCTAssertEqual(analysis.params.first { $0.name == "utm_source" }?.category, .tracking)
        XCTAssertEqual(analysis.params.first { $0.name == "fbclid" }?.category, .tracking)
        XCTAssertEqual(analysis.params.first { $0.name == "id" }?.category, .unknown)
    }

    func testPercentEncodedValuesSurviveCleaning() throws {
        let analysis = try XCTUnwrap(
            LinkAnalyzer.analyze("https://example.com/a?q=a%2Bb&utm_source=x")
        )

        XCTAssertEqual(
            analysis.cleanedURL(removing: analysis.defaultRemoved),
            "https://example.com/a?q=a%2Bb"
        )
    }

    func testExtractsLinkFromShareText() {
        let text = "看看这个 https://www.bilibili.com/video/BV1xx411c7mD?p=1 很好看"
        XCTAssertEqual(
            LinkAnalyzer.extractURL(from: text),
            "https://www.bilibili.com/video/BV1xx411c7mD?p=1"
        )
    }

    func testUnknownParametersAreKeptByDefault() throws {
        let analysis = try XCTUnwrap(
            LinkAnalyzer.analyze("https://example.com/?foo=bar")
        )

        XCTAssertEqual(analysis.params.count, 1)
        XCTAssertEqual(analysis.params.first?.category, .unknown)
        XCTAssertTrue(analysis.defaultRemoved.isEmpty)
        XCTAssertEqual(
            analysis.cleanedURL(removing: analysis.defaultRemoved),
            "https://example.com/?foo=bar"
        )
    }

    func testManualRemovalOfKeptParameter() throws {
        let analysis = try XCTUnwrap(LinkAnalyzer.analyze(LinkAnalyzer.sample))
        var removed = analysis.defaultRemoved
        removed.insert(0)

        XCTAssertEqual(
            analysis.cleanedURL(removing: removed),
            "https://www.bilibili.com/video/BV1xx411c7mD"
        )
    }

    func testTimestampIsFormatted() {
        let value = LinkAnalyzer.displayValue(
            name: "timestamp",
            value: "1700000000",
            kind: .time
        )

        XCTAssertNotEqual(value, "1700000000")
        XCTAssertNotNil(
            value.range(of: #"^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}$"#, options: .regularExpression)
        )
    }

    func testLinkWithoutQuery() throws {
        let analysis = try XCTUnwrap(
            LinkAnalyzer.analyze("https://example.com/path")
        )

        XCTAssertTrue(analysis.params.isEmpty)
        XCTAssertTrue(analysis.groups.isEmpty)
        XCTAssertTrue(analysis.defaultRemoved.isEmpty)
        XCTAssertEqual(
            analysis.cleanedURL(removing: analysis.defaultRemoved),
            "https://example.com/path"
        )
    }

    func testHostMatchingDoesNotUseSubstring() throws {
        let analysis = try XCTUnwrap(
            LinkAnalyzer.analyze("https://notbilibili.com/video/x?buvid=1")
        )

        XCTAssertNil(analysis.platformName)
        XCTAssertEqual(analysis.params.first?.category, .unknown)
        XCTAssertTrue(analysis.defaultRemoved.isEmpty)
    }

    func testInvalidInput() {
        XCTAssertNil(LinkAnalyzer.analyze(""))
        XCTAssertNil(LinkAnalyzer.analyze("hello"))
        XCTAssertNil(LinkAnalyzer.analyze("not a link"))
    }

    func testBareDomainGetsScheme() {
        XCTAssertEqual(
            LinkAnalyzer.extractURL(from: "bilibili.com/video/BV1xx411c7mD"),
            "https://bilibili.com/video/BV1xx411c7mD"
        )
    }

    func testPlatformPrefixRules() throws {
        let analysis = try XCTUnwrap(
            LinkAnalyzer.analyze(
                "https://www.amazon.com/dp/B000?ref_=xyz&pd_rd_r=abc&keywords=usb"
            )
        )

        XCTAssertEqual(analysis.platformName, "Amazon")
        XCTAssertEqual(
            analysis.cleanedURL(removing: analysis.defaultRemoved),
            "https://www.amazon.com/dp/B000?keywords=usb"
        )
    }

    func testCaseInsensitiveParameterMatching() throws {
        let analysis = try XCTUnwrap(
            LinkAnalyzer.analyze("https://example.com/item?UTM_SOURCE=x&FBCLID=abc&id=7")
        )

        XCTAssertEqual(
            analysis.cleanedURL(removing: analysis.defaultRemoved),
            "https://example.com/item?id=7"
        )
    }

    func testHashRouteQueryCleaningAndPlainFragmentPreservation() throws {
        let netease = try XCTUnwrap(
            LinkAnalyzer.analyze(
                "https://music.163.com/#/song?id=186016&userid=887766&share_id=demo&from=singlemessage"
            )
        )
        XCTAssertEqual(netease.platformName, "NetEase Cloud Music")
        XCTAssertEqual(
            netease.cleanedURL(removing: netease.defaultRemoved),
            "https://music.163.com/#/song?id=186016"
        )

        let plain = try XCTUnwrap(
            LinkAnalyzer.analyze("https://example.com/article?utm_source=x#section-2")
        )
        XCTAssertEqual(
            plain.cleanedURL(removing: plain.defaultRemoved),
            "https://example.com/article#section-2"
        )
    }

    func testRedirectUnwrappingAndNestedCleaning() throws {
        let zhihu = try XCTUnwrap(
            LinkAnalyzer.analyze(
                "https://link.zhihu.com/?target=https%3A%2F%2Fwww.bilibili.com%2Fvideo%2FBV1xx411c7mD%3Fp%3D1%26buvid%3DDEMO%26utm_source%3Dzhihu"
            )
        )
        XCTAssertEqual(zhihu.platformName, "Bilibili")
        XCTAssertEqual(zhihu.unwrappedFrom?.wrapperHost, "link.zhihu.com")
        XCTAssertEqual(
            zhihu.cleanedURL(removing: zhihu.defaultRemoved),
            "https://www.bilibili.com/video/BV1xx411c7mD?p=1"
        )

        let google = try XCTUnwrap(
            LinkAnalyzer.analyze(
                "https://www.google.com/url?q=https%3A%2F%2Fyoutu.be%2Fabc%3Fsi%3Dtrack%26t%3D42&ved=123"
            )
        )
        XCTAssertEqual(google.platformName, "YouTube")
        XCTAssertEqual(
            google.cleanedURL(removing: google.defaultRemoved),
            "https://youtu.be/abc?t=42"
        )
    }

    func testAmazonPathRefStripping() throws {
        let analysis = try XCTUnwrap(
            LinkAnalyzer.analyze(
                "https://www.amazon.com/dp/B0D1XD1ZV3/ref=sr_1_3?keywords=usb+c&qid=1700000000&tag=aff-20"
            )
        )
        XCTAssertEqual(analysis.strippedPathSegment?.raw, "/ref=sr_1_3")
        XCTAssertEqual(
            analysis.cleanedURL(removing: analysis.defaultRemoved),
            "https://www.amazon.com/dp/B0D1XD1ZV3?keywords=usb+c"
        )
    }

    func testCJKShareTextAndBalancedParensExtraction() {
        let cjkText = "快来看这个视频https://www.bilibili.com/video/BV1xx411c7mD?p=1，超好看！"
        XCTAssertEqual(
            LinkAnalyzer.extractURL(from: cjkText),
            "https://www.bilibili.com/video/BV1xx411c7mD?p=1"
        )

        let wikiText = "参考 https://en.wikipedia.org/wiki/Swift_(programming_language)）"
        XCTAssertEqual(
            LinkAnalyzer.extractURL(from: wikiText),
            "https://en.wikipedia.org/wiki/Swift_(programming_language)"
        )
    }

    func testNewPlatformsAndChannelDecoding() throws {
        let appStore = try XCTUnwrap(
            LinkAnalyzer.analyze("https://apps.apple.com/app/id123456?pt=99&ct=camp&mt=8&l=zh")
        )
        XCTAssertEqual(appStore.platformName, "Apple App Store")
        XCTAssertEqual(
            appStore.cleanedURL(removing: appStore.defaultRemoved),
            "https://apps.apple.com/app/id123456?l=zh"
        )

        let decoded = LinkAnalyzer.displayValue(name: "share_source", value: "wxtimeline", kind: .source)
        XCTAssertFalse(decoded.isEmpty)
    }

    func testNewPlatformsBatch2() throws {
        let tencentVideo = try XCTUnwrap(
            LinkAnalyzer.analyze("https://v.qq.com/x/cover/abc.html?vid=v123&ptag=qq_share&share_id=s1&t=30")
        )
        XCTAssertEqual(tencentVideo.platformName, "Tencent Video")
        XCTAssertEqual(
            tencentVideo.cleanedURL(removing: tencentVideo.defaultRemoved),
            "https://v.qq.com/x/cover/abc.html?vid=v123&t=30"
        )

        let xiaoyuzhou = try XCTUnwrap(
            LinkAnalyzer.analyze("https://www.xiaoyuzhoufm.com/episode/ep123?s=share123&t=120")
        )
        XCTAssertEqual(xiaoyuzhou.platformName, "Xiaoyuzhou")
        XCTAssertEqual(
            xiaoyuzhou.cleanedURL(removing: xiaoyuzhou.defaultRemoved),
            "https://www.xiaoyuzhoufm.com/episode/ep123?t=120"
        )

        let figma = try XCTUnwrap(
            LinkAnalyzer.analyze("https://www.figma.com/design/FILE123/App?t=tok1&node-id=1-2&page-id=0-1&share_id=s1&fuid=u1")
        )
        XCTAssertEqual(figma.platformName, "Figma")
        XCTAssertEqual(
            figma.cleanedURL(removing: figma.defaultRemoved),
            "https://www.figma.com/design/FILE123/App?t=tok1&node-id=1-2&page-id=0-1"
        )

        let netflix = try XCTUnwrap(
            LinkAnalyzer.analyze("https://www.netflix.com/browse?jbv=80057281&trackId=255824129&tctx=abc")
        )
        XCTAssertEqual(netflix.platformName, "Netflix")
        XCTAssertEqual(
            netflix.cleanedURL(removing: netflix.defaultRemoved),
            "https://www.netflix.com/browse?jbv=80057281"
        )

        let bing = try XCTUnwrap(
            LinkAnalyzer.analyze("https://www.bing.com/search?q=swift&cvid=123&qs=AS&pq=swi&first=11&FORM=PERE")
        )
        XCTAssertEqual(bing.platformName, "Bing Search")
        XCTAssertEqual(
            bing.cleanedURL(removing: bing.defaultRemoved),
            "https://www.bing.com/search?q=swift&first=11&FORM=PERE"
        )

        let wiki = try XCTUnwrap(
            LinkAnalyzer.analyze("https://en.wikipedia.org/wiki/Swift?wprov=sfti1&title=Swift")
        )
        XCTAssertEqual(wiki.platformName, "Wikipedia")
        XCTAssertEqual(
            wiki.cleanedURL(removing: wiki.defaultRemoved),
            "https://en.wikipedia.org/wiki/Swift?title=Swift"
        )

        let stack = try XCTUnwrap(
            LinkAnalyzer.analyze("https://stackoverflow.com/questions/12345/swift?rq=1&s=share&answertab=votes")
        )
        XCTAssertEqual(stack.platformName, "Stack Exchange")
        XCTAssertEqual(
            stack.cleanedURL(removing: stack.defaultRemoved),
            "https://stackoverflow.com/questions/12345/swift?answertab=votes"
        )
    }

    func testAdditionalRedirectWrappers() throws {
        let reddit = try XCTUnwrap(
            LinkAnalyzer.analyze(
                "https://out.reddit.com/?url=https%3A%2F%2Fwww.figma.com%2Fdesign%2FABC%2FDoc%3Ft%3Dtok1%26fuid%3D99"
            )
        )
        XCTAssertEqual(reddit.platformName, "Figma")
        XCTAssertEqual(reddit.unwrappedFrom?.wrapperHost, "out.reddit.com")
        XCTAssertEqual(
            reddit.cleanedURL(removing: reddit.defaultRemoved),
            "https://www.figma.com/design/ABC/Doc?t=tok1"
        )

        let instagram = try XCTUnwrap(
            LinkAnalyzer.analyze(
                "https://l.instagram.com/?u=https%3A%2F%2Fmusic.youtube.com%2Fwatch%3Fv%3Dabc%26si%3Dtrack1%26t%3D15"
            )
        )
        XCTAssertEqual(instagram.platformName, "YouTube Music")
        XCTAssertEqual(instagram.unwrappedFrom?.wrapperHost, "l.instagram.com")
        XCTAssertEqual(
            instagram.cleanedURL(removing: instagram.defaultRemoved),
            "https://music.youtube.com/watch?v=abc&t=15"
        )
    }

    func testCustomRulesEvaluationAndParser() throws {
        let rules = [
            CustomRule(domain: "", pattern: "custom_exact", matchMode: .exact, action: .remove),
            CustomRule(domain: "", pattern: "trk_", matchMode: .prefix, action: .remove),
            CustomRule(domain: "", pattern: "^fb_.*$", matchMode: .regex, action: .remove),
            CustomRule(domain: "bilibili.com", pattern: "buvid", matchMode: .exact, action: .keep, note: "Keep buvid")
        ]

        let generic = try XCTUnwrap(
            LinkAnalyzer.analyze(
                "https://example.com/path?custom_exact=1&trk_id=2&fb_click=3&keep_me=4",
                customRules: rules
            )
        )
        XCTAssertEqual(
            generic.cleanedURL(removing: generic.defaultRemoved),
            "https://example.com/path?keep_me=4"
        )

        let bilibili = try XCTUnwrap(
            LinkAnalyzer.analyze(
                "https://www.bilibili.com/video/BV1xx411c7mD?p=1&buvid=KEEP_ME&mid=REMOVE_ME",
                customRules: rules
            )
        )
        XCTAssertEqual(
            bilibili.cleanedURL(removing: bilibili.defaultRemoved),
            "https://www.bilibili.com/video/BV1xx411c7mD?p=1&buvid=KEEP_ME"
        )

        let script = """
        # Comment line
        custom_exact
        trk_*
        /^fb_.*$/
        +bilibili.com: buvid # keep buvid
        !example.com: disabled_param
        """
        let parsed = CustomRuleParser.parse(script)
        XCTAssertTrue(parsed.errors.isEmpty)
        XCTAssertEqual(parsed.rules.count, 5)
        XCTAssertEqual(parsed.rules[0].matchMode, .exact)
        XCTAssertEqual(parsed.rules[1].matchMode, .prefix)
        XCTAssertEqual(parsed.rules[2].matchMode, .regex)
        XCTAssertEqual(parsed.rules[3].action, .keep)
        XCTAssertEqual(parsed.rules[3].domain, "bilibili.com")
        XCTAssertFalse(parsed.rules[4].enabled)

        let roundTrip = CustomRuleParser.parse(CustomRuleParser.serialize(parsed.rules))
        XCTAssertTrue(roundTrip.errors.isEmpty)
        XCTAssertEqual(roundTrip.rules.count, parsed.rules.count)

        let invalid = CustomRuleParser.parse("/[unclosed/")
        XCTAssertEqual(invalid.rules.count, 0)
        XCTAssertEqual(invalid.errors.count, 1)
    }

    func testCleanedOutputAndSurroundingText() throws {
        let plain = try XCTUnwrap(
            LinkAnalyzer.analyze("  https://www.bilibili.com/video/BV1xx411c7mD?p=1&share_source=QQ  ")
        )
        XCTAssertFalse(plain.hasSurroundingText)
        XCTAssertEqual(
            plain.cleanedOutput(removing: plain.defaultRemoved, preserveTitle: false),
            "https://www.bilibili.com/video/BV1xx411c7mD?p=1"
        )
        XCTAssertEqual(
            plain.cleanedOutput(removing: plain.defaultRemoved, preserveTitle: true),
            "https://www.bilibili.com/video/BV1xx411c7mD?p=1"
        )

        let shareText = try XCTUnwrap(
            LinkAnalyzer.analyze("  看看这个视频 https://www.bilibili.com/video/BV1xx411c7mD?p=1&share_source=QQ 很好看！ ")
        )
        XCTAssertTrue(shareText.hasSurroundingText)
        XCTAssertEqual(
            shareText.cleanedOutput(removing: shareText.defaultRemoved, preserveTitle: false),
            "https://www.bilibili.com/video/BV1xx411c7mD?p=1"
        )
        XCTAssertEqual(
            shareText.cleanedOutput(removing: shareText.defaultRemoved, preserveTitle: true),
            "看看这个视频 https://www.bilibili.com/video/BV1xx411c7mD?p=1 很好看！"
        )
    }

    func testBatchLinkAnalysis() throws {
        XCTAssertNil(LinkAnalyzer.analyzeBatch("Single link: https://example.com/?utm_source=x"))
        XCTAssertNil(LinkAnalyzer.analyzeBatch("No links here"))

        let mixed = "视频1：https://www.bilibili.com/video/BV1xx411c7mD?p=1&share_source=QQ，视频2：https://youtu.be/abc?si=track&t=42！"
        let batch = try XCTUnwrap(LinkAnalyzer.analyzeBatch(mixed))

        XCTAssertEqual(batch.originalText, mixed)
        XCTAssertEqual(batch.items.count, 2)
        XCTAssertEqual(batch.totalRemovedCount, 2)
        XCTAssertEqual(
            batch.cleanedText,
            "视频1：https://www.bilibili.com/video/BV1xx411c7mD?p=1，视频2：https://youtu.be/abc?t=42！"
        )
        XCTAssertEqual(
            batch.cleanedLinksOnly,
            "https://www.bilibili.com/video/BV1xx411c7mD?p=1\nhttps://youtu.be/abc?t=42"
        )
    }

    func testShortLinkExpanderHostDetection() {
        XCTAssertTrue(ShortLinkExpander.isShortLink(URL(string: "https://b23.tv/abc123")!))
        XCTAssertTrue(ShortLinkExpander.isShortLink(URL(string: "https://XHSLink.com/a/123")!))
        XCTAssertTrue(ShortLinkExpander.isShortLink(URL(string: "https://sub.t.co/xyz")!))
        XCTAssertTrue(ShortLinkExpander.isShortLink(URL(string: "https://s.click.taobao.com/t?e=1")!))
        XCTAssertFalse(ShortLinkExpander.isShortLink(URL(string: "https://notb23.tv/abc")!))
        XCTAssertFalse(ShortLinkExpander.isShortLink(URL(string: "https://www.bilibili.com/video/BV1xx411c7mD")!))
        XCTAssertFalse(ShortLinkExpander.isShortLink(URL(string: "ftp://b23.tv/abc")!))
    }

    func testSharedDefaultsReadWrite() {
        let dataKey = "test.sharedDefaults.data.\(UUID().uuidString)"
        let intKey = "test.sharedDefaults.int.\(UUID().uuidString)"
        defer {
            SharedDefaults.removeObject(forKey: dataKey)
            SharedDefaults.removeObject(forKey: intKey)
        }

        let payload = Data("cleanlink-test".utf8)
        SharedDefaults.set(payload, forKey: dataKey)
        XCTAssertEqual(SharedDefaults.readData(forKey: dataKey), payload)
        XCTAssertEqual(UserDefaults.standard.data(forKey: dataKey), payload)

        SharedDefaults.set(42, forKey: intKey)
        XCTAssertEqual(SharedDefaults.readInteger(forKey: intKey), 42)
        XCTAssertEqual(UserDefaults.standard.integer(forKey: intKey), 42)

        SharedDefaults.removeObject(forKey: intKey)
        XCTAssertEqual(SharedDefaults.readInteger(forKey: intKey), 0)
    }

    func testWelcomeOfferWindowAndCountdown() {
        let install = Date(timeIntervalSince1970: 1_700_000_000)

        XCTAssertTrue(ProStore.isWelcomeOfferActive(installDate: install, isPro: false, at: install))
        XCTAssertTrue(
            ProStore.isWelcomeOfferActive(
                installDate: install,
                isPro: false,
                at: install.addingTimeInterval(24 * 60 * 60 - 1)
            )
        )
        XCTAssertFalse(
            ProStore.isWelcomeOfferActive(
                installDate: install,
                isPro: false,
                at: install.addingTimeInterval(24 * 60 * 60)
            )
        )
        XCTAssertFalse(
            ProStore.isWelcomeOfferActive(
                installDate: install,
                isPro: true,
                at: install.addingTimeInterval(60)
            )
        )

        XCTAssertEqual(ProStore.formatCountdown(86_399), "23:59:59")
        XCTAssertEqual(ProStore.formatCountdown(3_661), "01:01:01")
        XCTAssertEqual(ProStore.formatCountdown(0), "00:00:00")
        XCTAssertEqual(ProStore.formatCountdown(-10), "00:00:00")
    }

    func testAnalyzePerformance() {
        let url = LinkAnalyzer.sample
        measure(metrics: [XCTClockMetric(), XCTMemoryMetric()]) {
            for _ in 0..<1000 {
                _ = LinkAnalyzer.analyze(url)
            }
        }
    }
}
