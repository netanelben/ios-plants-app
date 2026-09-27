import SwiftUI

@main
struct PlanetApp: App {
    @ObservedObject private var languageStore = LanguageStore.shared
    @ObservedObject private var householdStore = HouseholdStore.shared
    @ObservedObject private var sessionStore = SessionStore.shared
    @ObservedObject private var plantStore = PlantStore.shared

    init() {
        _ = WateringReminderService.shared
        applyChrome()
    }

    var body: some Scene {
        WindowGroup {
            SessionGate()
                .environmentObject(languageStore)
                .environmentObject(householdStore)
                .environmentObject(sessionStore)
                .environmentObject(plantStore)
                .environment(\.locale, languageStore.locale)
                .environment(\.layoutDirection, languageStore.layoutDirection)
                .task {
                    sessionStore.start()
                }
        }
    }

    private func applyChrome() {
        let nav = UINavigationBarAppearance()
        nav.configureWithTransparentBackground()
        nav.backgroundColor = .clear
        nav.shadowColor = .clear
        UINavigationBar.appearance().standardAppearance = nav
        UINavigationBar.appearance().scrollEdgeAppearance = nav
        UINavigationBar.appearance().compactAppearance = nav
        UINavigationBar.appearance().tintColor = UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(hex: 0x8FAF8C) : UIColor(hex: 0x5E7A62)
        }

        let tab = UITabBarAppearance()
        tab.configureWithTransparentBackground()
        tab.backgroundColor = .clear
        tab.shadowColor = .clear
        UITabBar.appearance().standardAppearance = tab
        UITabBar.appearance().scrollEdgeAppearance = tab
    }
}
