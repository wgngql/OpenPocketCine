import MonitorPresentation
import OpenCineAppUITesting
import XCTest

final class LanguageSwitchUITests: SharedAppUITestCase {
    override func setUp() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    override func tearDown() {
        app?.terminate()
        XCUIDevice.shared.orientation = .portrait
    }

    func testLanguageSwitchPersistsAndKeepsSettingsOpen() {
        launch(ReviewLaunch(screen: .settings))
        openSystem()
        let languages = app.segmentedControls["monitor.settings.language"]
        XCTAssertTrue(languages.waitForExistence(timeout: 5))
        languages.buttons["English"].tap()
        assertSystemLabel("System")
        captureLanguage("language-english-portrait")

        languages.buttons["简体中文"].tap()
        assertSystemLabel("系统")
        XCTAssertTrue(languages.buttons["简体中文"].isSelected)
        captureLanguage("language-chinese-portrait")
        rotate(.landscapeLeft)
        assertSystemLabel("系统")
        XCTAssertTrue(languages.buttons["English"].isHittable)
        XCTAssertTrue(languages.buttons["简体中文"].isHittable)
        captureLanguage("language-chinese-landscape")

        app.terminate()
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        openSystem()
        assertSystemLabel("系统")
        let restored = app.segmentedControls["monitor.settings.language"]
        XCTAssertTrue(restored.waitForExistence(timeout: 5))
        XCTAssertTrue(restored.buttons["简体中文"].isSelected)
        restored.buttons["English"].tap()
        assertSystemLabel("System")
        captureLanguage("language-english-restored")
    }

    private func captureLanguage(_ name: String) {
        XCTContext.runActivity(named: name) { _ in
            let attachment = XCTAttachment(screenshot: app.screenshot())
            attachment.name = name
            attachment.lifetime = .keepAlways
            add(attachment)
        }
    }

    private func openSystem() {
        let tabs = app.scrollViews["monitor.settings.tabs"]
        XCTAssertTrue(tabs.waitForExistence(timeout: 10))
        let system = app.buttons["monitor.settings.tab.System"]
        for _ in 0..<6 where !system.isHittable { tabs.swipeLeft() }
        XCTAssertTrue(system.isHittable)
        system.tap()
    }

    private func assertSystemLabel(_ label: String) {
        let system = app.buttons["monitor.settings.tab.System"]
        let localized = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label CONTAINS %@", label), object: system)
        XCTAssertEqual(XCTWaiter.wait(for: [localized], timeout: 5), .completed)
        XCTAssertTrue(system.isSelected, "Changing language must preserve the current settings page")
    }
}
