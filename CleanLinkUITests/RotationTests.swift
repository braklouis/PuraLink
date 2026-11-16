import XCTest

final class RotationTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testLandscapeLayout() throws {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(zh-Hans)",
            "-AppleLocale", "zh_Hans_CN",
            "-disableAutoPaste", "YES",
            "-demoLink",
            "https://www.bilibili.com/video/BV1xx411c7mD?p=1&buvid=DEMO-DEVICE-ID&mid=DEMO-ACCOUNT-ID"
        ]
        app.launch()

        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(app.navigationBars.firstMatch.waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 1.5)
        XCTAssertGreaterThan(app.windows.firstMatch.frame.width, app.windows.firstMatch.frame.height)
        XCTAssertTrue(app.descendants(matching: .any)["cleanHeader"].waitForExistence(timeout: 10))

        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = "landscape"
        attachment.lifetime = .keepAlways
        add(attachment)

        XCUIDevice.shared.orientation = .portrait
    }

    func testScrolledLayout() throws {
        let app = XCUIApplication()
        app.launchArguments = [
            "-disableAutoPaste", "YES",
            "-demoLink",
            "https://www.bilibili.com/video/BV1xx411c7mD?p=1&buvid=DEMO-DEVICE-ID&mid=DEMO-ACCOUNT-ID&share_source=QQ&timestamp=1700000000&up_id=123456"
        ]
        app.launch()

        XCTAssertTrue(app.navigationBars.firstMatch.waitForExistence(timeout: 10))

        app.swipeUp()
        Thread.sleep(forTimeInterval: 0.8)
        let first = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        first.name = "scrolled-1"
        first.lifetime = .keepAlways
        add(first)

        app.swipeUp()
        Thread.sleep(forTimeInterval: 0.8)
        let second = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        second.name = "scrolled-2"
        second.lifetime = .keepAlways
        add(second)
    }

    func testAutoCleanClipboard() throws {
        let original = "https://www.bilibili.com/video/BV1xx411c7mD?p=1&buvid=DEMO-DEVICE-ID&mid=DEMO-ACCOUNT-ID"
        let app = XCUIApplication()
        app.launchArguments = ["-clipboardText", original]
        app.launch()

        XCTAssertTrue(
            app.staticTexts["https://www.bilibili.com/video/BV1xx411c7mD?p=1"]
                .waitForExistence(timeout: 10)
        )
    }

    func testLaunchPerformance() throws {
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            let app = XCUIApplication()
            app.launchArguments = ["-disableAutoPaste", "YES"]
            app.launch()
        }
    }
}
