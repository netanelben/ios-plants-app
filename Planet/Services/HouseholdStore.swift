import Foundation

@MainActor
final class HouseholdStore: ObservableObject {
    static let shared = HouseholdStore()
    static let catKey = "hasHouseCat"

    @Published var hasHouseCat: Bool {
        didSet {
            UserDefaults.standard.set(hasHouseCat, forKey: Self.catKey)
            ProfileService.shared.schedulePush()
        }
    }

    private init() {
        hasHouseCat = UserDefaults.standard.bool(forKey: Self.catKey)
    }
}
