import Foundation
import Testing
@testable import OpenPocketViewCore

@Suite struct AppLanguageTests {
    @Test func missingOrUnknownPreferenceKeepsEnglish() {
        #expect(AppLanguage.saved(nil) == .english)
        #expect(AppLanguage.saved("") == .english)
        #expect(AppLanguage.saved("future-language") == .english)
    }

    @Test func languageSelectionHasStableIdentityAndNativeNames() {
        #expect(AppLanguage.saved("zh-Hans") == .simplifiedChinese)
        #expect(AppLanguage.simplifiedChinese.locale.identifier == "zh-Hans")
        #expect(AppLanguage.english.rawValue == "en")
        #expect(AppLanguage.english.nativeName == "English")
        #expect(AppLanguage.simplifiedChinese.nativeName == "简体中文")
        #expect(AppLanguage.allCases.count == 2)
    }
}
