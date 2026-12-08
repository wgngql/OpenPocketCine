import Foundation
import MonitorPresentation
import MonitorUI
import OpenCineCameraControls
import OpenCineHostedAccessibility
import OpenCineHostedTestSupport
import OpenPocketViewCore
import SwiftUI
import UIKit
import XCTest
@testable import OpenPocketCine

@MainActor
final class AppLanguageIntegrationTests: XCTestCase {
    func testGimbalSheetLanguageSwitchPreservesModeAndSession() async throws {
        #if !targetEnvironment(simulator)
            throw XCTSkip("Hosted language verification does not change physical-device accessibility settings")
        #endif
        let animationsWereEnabled = UIView.areAnimationsEnabled
        UIView.setAnimationsEnabled(false)
        defer { UIView.setAnimationsEnabled(animationsWereEnabled) }
        let runtime = await HostedAccessibility.awaitRuntime()
        XCTAssertTrue(runtime, "The real app-host accessibility runtime must be available")
        let suite = "opc.gimbal-language-integration.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defaults.set("en", forKey: AppLanguage.preferenceKey)
        defer { defaults.removePersistentDomain(forName: suite) }
        let model = AppModel(connects: false)
        let session = model.session
        defer {
            model.shell.close()
            session.disconnect()
        }
        model.liveGimbalPanel = .sheet
        let initialMode = model.gimbalMode
        XCTAssertEqual(initialMode, .follow)
        let size = CGSize(width: 844, height: 390)
        let layout = LiveMonitorLayout.fieldMonitor(
            size: size, safeArea: EdgeInsets(), sourceAspect: 16 / 9,
            fill: false, showsValues: false, showsBottomBars: false)
        let content = AppLanguageScope(content:
            OpenCineCameraControls.LiveGimbalSheetHost<AppModel>(
                layout: layout, cluster: layout.gimbalCluster())
                .environment(model)
                .environment(\.scenePhase, .active)
                .frame(width: size.width, height: size.height))
            .defaultAppStorage(defaults)
        let host = UIHostingController(rootView: content)
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let originalKeyWindow = scene.windows.first(where: \.isKeyWindow)
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(origin: .zero, size: size)
        window.rootViewController = host
        window.makeKeyAndVisible()
        host.view.frame = window.bounds
        defer {
            window.isHidden = true
            window.rootViewController = nil
            originalKeyWindow?.makeKeyAndVisible()
        }

        let languages = [
            ("en", "Follow", ["Gimbal", "Motion Control", "Experimental"]),
            ("zh-Hans", "默认增稳", ["云台", "运动控制", "实验性功能"]),
            ("en", "Follow", ["Gimbal", "Motion Control", "Experimental"]),
        ]
        for (language, expectedMode, expectedLabels) in languages {
            defaults.set(language, forKey: AppLanguage.preferenceKey)
            let rendered = await HostedCondition.wait {
                host.view.layoutIfNeeded()
                let elements = HostedAccessibility.leaves(in: host.view)
                let labels = elements.compactMap(\.accessibilityLabel)
                return elements.contains { $0.accessibilityValue == expectedMode }
                    && expectedLabels.allSatisfy { expected in
                        labels.contains { $0.contains(expected) }
                    }
            }
            XCTAssertTrue(rendered, "The real gimbal sheet must render its selected mode and labels in \(language)")
            XCTAssertEqual(model.gimbalMode, initialMode, "Language updates must preserve the camera mode")
            XCTAssertTrue(model.session === session, "Language updates must retain the camera session")
            XCTAssertEqual(model.liveGimbalPanel, .sheet)
        }
    }

    func testCaptureVocabularyLocalizesWithoutChangingUnknownValues() async throws {
        #if !targetEnvironment(simulator)
            throw XCTSkip("Hosted language verification does not change physical-device accessibility settings")
        #endif
        let runtime = await HostedAccessibility.awaitRuntime()
        XCTAssertTrue(runtime)
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let originalKeyWindow = scene.windows.first(where: \.isKeyWindow)
        let content = VStack {
            CaptureBarReadout(label: "WB", value: "Auto", widest: "10000K")
            CaptureBarReadout(label: "FOCUS", value: "Continue", widest: "Continue")
        }.environment(\.locale, Locale(identifier: "zh-Hans"))
        let host = UIHostingController(rootView: content)
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 390, height: 844)
        window.rootViewController = host
        window.makeKeyAndVisible()
        host.view.frame = window.bounds
        defer {
            window.isHidden = true
            window.rootViewController = nil
            originalKeyWindow?.makeKeyAndVisible()
        }
        let rendered = await HostedCondition.wait {
            host.view.layoutIfNeeded()
            let labels = HostedAccessibility.leaves(in: host.view).compactMap(\.accessibilityLabel)
            return ["自动", "白平衡", "对焦", "Continue"].allSatisfy { expected in
                labels.contains { $0.contains(expected) }
            }
        }
        XCTAssertTrue(rendered, "Capture vocabulary must translate while unknown camera values remain verbatim")
        let labels = HostedAccessibility.leaves(in: host.view).compactMap(\.accessibilityLabel)
        XCTAssertFalse(labels.contains { $0.contains("继续") })
    }

    func testRealSettingsSwitchPersistsWithoutReplacingSessionOrPage() async throws {
        #if !targetEnvironment(simulator)
            throw XCTSkip("Hosted language verification does not change physical-device accessibility settings")
        #endif
        let animationsWereEnabled = UIView.areAnimationsEnabled
        UIView.setAnimationsEnabled(false)
        defer { UIView.setAnimationsEnabled(animationsWereEnabled) }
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
            let changed = await HostedCondition.wait {
                host.view.layoutIfNeeded()
                return HostedAccessibility.leaves(in: host.view).contains {
                    !$0.accessibilityTraits.contains(.button)
                        && $0.accessibilityLabel?.contains(expected) == true
                }
            }
            XCTAssertTrue(changed, "The real Settings page must use its saved language")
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
