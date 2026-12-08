import Foundation

/// Stored identities stay independent of translated display text.
public enum AppLanguage: String, CaseIterable, Sendable {
    case english = "en"
    case simplifiedChinese = "zh-Hans"

    public static let preferenceKey = "OpenPocketCine.language"

    public static func saved(_ value: String?) -> Self {
        value.flatMap(Self.init(rawValue:)) ?? .english
    }

    public var locale: Locale { Locale(identifier: rawValue) }

    public var nativeName: String {
        switch self {
        case .english: "English"
        case .simplifiedChinese: "简体中文"
        }
    }
}
