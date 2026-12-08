import Foundation
import OpenPocketViewCore
import XCTest
@testable import OpenPocketCine

final class AppLanguageResourceTests: XCTestCase {
    func testPackagedTranslationsAndEnglishFallback() throws {
        let path = try XCTUnwrap(Bundle.main.path(forResource: "zh-Hans", ofType: "lproj"))
        let chinese = try XCTUnwrap(Bundle(path: path))
        XCTAssertEqual(chinese.localizedString(forKey: "Continue", value: nil, table: nil), "继续")
        XCTAssertEqual(chinese.localizedString(forKey: "Gimbal", value: nil, table: nil), "云台")
        let cameraTerms = ["Follow": "默认增稳", "Tilt locked": "俯仰锁定",
                           "Recenter": "云台回中", "Level gimbal": "云台调平",
                           "SHUTTER": "快门", "EXPOSURE": "曝光", "WB": "白平衡",
                           "FOCUS": "对焦", "Auto": "自动", "Manual": "手动"]
        for (key, expected) in cameraTerms {
            XCTAssertEqual(chinese.localizedString(forKey: key, value: nil, table: nil), expected)
        }
        let unknown = "An unsupported future camera condition"
        XCTAssertEqual(chinese.localizedString(forKey: unknown, value: unknown, table: nil), unknown)
        let englishPath = try XCTUnwrap(Bundle.main.path(forResource: "en", ofType: "lproj"))
        let english = try XCTUnwrap(Bundle(path: englishPath))
        XCTAssertEqual(english.localizedString(forKey: "Continue", value: nil, table: nil), "Continue")
    }

    func testStoredLanguageSurvivesNewPreferenceReader() throws {
        let suite = "opc.language-test.\(UUID().uuidString)"
        let writer = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { writer.removePersistentDomain(forName: suite) }
        XCTAssertEqual(AppLanguage.saved(writer.string(forKey: AppLanguage.preferenceKey)), .english)
        writer.set(AppLanguage.simplifiedChinese.rawValue, forKey: AppLanguage.preferenceKey)
        let reader = try XCTUnwrap(UserDefaults(suiteName: suite))
        XCTAssertEqual(AppLanguage.saved(reader.string(forKey: AppLanguage.preferenceKey)), .simplifiedChinese)
        reader.set(AppLanguage.english.rawValue, forKey: AppLanguage.preferenceKey)
        XCTAssertEqual(AppLanguage.saved(writer.string(forKey: AppLanguage.preferenceKey)), .english)
    }
}
