import Foundation
import MonitorPresentation
import MonitorUI
import OpenCineHostedAccessibility
import OpenPocketViewCore
import SwiftUI
import UIKit
import XCTest
@testable import OpenPocketCine

@MainActor
final class AppLanguageIntegrationTests: XCTestCase {
    func testRealSettingsSwitchPersistsWithoutReplacingSessionOrPage() async throws {
        let runtime = await HostedAccessibility.awaitRuntime()
        XCTAssertTrue(runtime, "The real app-host accessibility runtime must be available")
        let suite = "opc.language-integration.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let model = AppModel(connects: false)
        let session = model.session
        model.operatorSession.settingsTab = .system
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let originalKeyWindow = scene.windows.first(where: \.isKeyWindow)
        let window = UIWindow(windowScene: scene)
        var mounts = 0
        func root(_ store: UserDefaults) -> AnyView {
            AnyView(AppLanguageScope(content: SettingsRootView().environment(model).onAppear { mounts += 1 })
                .defaultAppStorage(store).observeMonitorWindowGeometry())
        }
        var host = UIHostingController(rootView: root(defaults))
        window.frame = CGRect(x: 0, y: 0, width: 390, height: 844)
        window.rootViewController = host
        window.makeKeyAndVisible()
        host.view.frame = window.bounds
        defer {
            window.isHidden = true
            window.rootViewController = nil
            originalKeyWindow?.makeKeyAndVisible()
        }

        func waitForSystem(_ expected: String) async {
            let changed = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
                MainActor.assumeIsolated {
                    host.view.layoutIfNeeded()
                    return HostedAccessibility.leaves(in: host.view).contains {
                        HostedAccessibility.identifier($0) == "monitor.settings.tab.System"
                            && $0.accessibilityLabel?.contains(expected) == true
                    }
                }
            }, object: nil)
            let result = await XCTWaiter.fulfillment(of: [changed], timeout: 10)
            XCTAssertEqual(result, .completed, "The real Settings page must use its saved language")
        }
        func selector(in view: UIView) -> UISegmentedControl? {
            if let control = view as? UISegmentedControl { return control }
            return view.subviews.lazy.compactMap { selector(in: $0) }.first
        }
        func choose(_ index: Int) throws {
            let control = try XCTUnwrap(selector(in: host.view), "The real language picker must be mounted")
            XCTAssertEqual(control.numberOfSegments, 2)
            XCTAssertEqual(control.titleForSegment(at: 0), "English")
            XCTAssertEqual(control.titleForSegment(at: 1), "简体中文")
            control.selectedSegmentIndex = index
            control.sendActions(for: .valueChanged)
        }
        func capture(_ name: String) {
            host.view.layoutIfNeeded()
            let format = UIGraphicsImageRendererFormat()
            format.scale = 2
            let image = UIGraphicsImageRenderer(bounds: host.view.bounds, format: format).image { _ in
                XCTAssertTrue(host.view.drawHierarchy(in: host.view.bounds, afterScreenUpdates: true))
            }
            let attachment = XCTAttachment(image: image)
            attachment.name = name
            attachment.lifetime = .keepAlways
            add(attachment)
        }

        await waitForSystem("System")
        let initialMounts = mounts
        XCTAssertGreaterThan(initialMounts, 0)
        XCTAssertEqual(AppLanguage.saved(defaults.string(forKey: AppLanguage.preferenceKey)), .english)
        capture("hosted-language-english-portrait")
        try choose(1)
        await waitForSystem("系统")
        XCTAssertEqual(defaults.string(forKey: AppLanguage.preferenceKey), "zh-Hans")
        XCTAssertEqual(model.operatorSession.settingsTab, .system)
        XCTAssertTrue(model.session === session)
        XCTAssertEqual(mounts, initialMounts, "Locale changes must not remount the existing settings root")
        capture("hosted-language-chinese-portrait")

        window.frame = CGRect(x: 0, y: 0, width: 844, height: 390)
        host.view.frame = window.bounds
        host.view.setNeedsLayout()
        await waitForSystem("系统")
        capture("hosted-language-chinese-landscape")

        window.rootViewController = nil
        let reader = try XCTUnwrap(UserDefaults(suiteName: suite))
        host = UIHostingController(rootView: root(reader))
        window.frame = CGRect(x: 0, y: 0, width: 390, height: 844)
        window.rootViewController = host
        window.makeKeyAndVisible()
        host.view.frame = window.bounds
        await waitForSystem("系统")
        XCTAssertEqual(selector(in: host.view)?.selectedSegmentIndex, 1)
        try choose(0)
        await waitForSystem("System")
        XCTAssertEqual(reader.string(forKey: AppLanguage.preferenceKey), "en")
        capture("hosted-language-english-restored")
    }
}
