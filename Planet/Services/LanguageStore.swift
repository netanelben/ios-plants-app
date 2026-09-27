import Foundation
import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case english = "en"
    case hebrew = "he"

    var id: String { rawValue }

    var locale: Locale {
        Locale(identifier: rawValue)
    }

    var layoutDirection: LayoutDirection {
        self == .hebrew ? .rightToLeft : .leftToRight
    }

    var nativeName: String {
        switch self {
        case .english: return "English"
        case .hebrew: return "עברית"
        }
    }

    static var systemDefault: AppLanguage {
        let preferred = Locale.preferredLanguages.first ?? ""
        if preferred.hasPrefix("he") { return .hebrew }
        return .english
    }
}

@MainActor
final class LanguageStore: ObservableObject {
    static let shared = LanguageStore()
    static let defaultsKey = "appLanguage"

    @Published var language: AppLanguage {
        didSet {
            Self.persist(language)
            ProfileService.shared.schedulePush()
        }
    }

    var locale: Locale { language.locale }
    var layoutDirection: LayoutDirection { language.layoutDirection }

    nonisolated static var storedLanguage: AppLanguage {
        let raw = UserDefaults.standard.string(forKey: defaultsKey) ?? ""
        return AppLanguage(rawValue: raw) ?? AppLanguage.systemDefault
    }

    nonisolated static var storedLocale: Locale {
        storedLanguage.locale
    }

    private init() {
        language = Self.storedLanguage
    }

    private static func persist(_ language: AppLanguage) {
        UserDefaults.standard.set(language.rawValue, forKey: defaultsKey)
    }
}

enum PlanetText {
    static func localized(_ key: String.LocalizationValue) -> String {
        String(localized: key, bundle: localizationBundle, locale: LanguageStore.storedLocale)
    }

    static var localizationBundle: Bundle {
        let code = LanguageStore.storedLanguage.rawValue
        if let path = Bundle.main.path(forResource: code, ofType: "lproj"),
           let bundle = Bundle(path: path) {
            return bundle
        }
        return .main
    }
}
