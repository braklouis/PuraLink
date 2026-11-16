import XCTest

final class RotationTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testLandscapeLayout() throws {
        let app = XCUIApplication()
        app.launchArguments = [
            "-demoLink",
            "https://www.bilibili.com/video/BV1xx411c7mD?p=1&buvid=DEMO-DEVICE-ID&mid=DEMO-ACCOUNT-ID"
        ]
        app.launch()

        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(app.navigationBars.firstMatch.waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 1.5)
        XCTAssertGreaterThan(app.windows.firstMatch.frame.width, app.windows.firstMatch.frame.height)

        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = "landscape"
        attachment.lifetime = .keepAlways
        add(attachment)

        XCUIDevice.shared.orientation = .portrait
    }
}
