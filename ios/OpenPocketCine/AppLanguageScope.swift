import OpenPocketViewCore
import SwiftUI

/// Only this wrapper observes language changes; its existing camera-root value is retained.
struct AppLanguageScope<Content: View>: View {
    @AppStorage(AppLanguage.preferenceKey) private var language = AppLanguage.english.rawValue
    let content: Content

    var body: some View {
        content.environment(\.locale, AppLanguage.saved(language).locale)
    }
}
