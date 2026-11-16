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

    func testAnalyzePerformance() {
        let url = LinkAnalyzer.sample
        measure(metrics: [XCTClockMetric(), XCTMemoryMetric()]) {
            for _ in 0..<1000 {
                _ = LinkAnalyzer.analyze(url)
            }
        }
    }
}
