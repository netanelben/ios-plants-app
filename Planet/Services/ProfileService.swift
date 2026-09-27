import Foundation
import Supabase

struct ProfileRecord: Codable, Equatable {
    var id: UUID
    var language: String
    var hasHouseCat: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case language
        case hasHouseCat = "has_house_cat"
    }
}

@MainActor
final class ProfileService {
    static let shared = ProfileService()

    private var applyingRemote = false
    private var pushTask: Task<Void, Never>?

    private init() {}

    func pull() async {
        guard SessionStore.shared.isAuthenticated else { return }
        do {
            let client = try SupabaseManager.requireClient()
            let profile: ProfileRecord = try await client
                .from("profiles")
                .select()
                .single()
                .execute()
                .value

            applyingRemote = true
            if let language = AppLanguage(rawValue: profile.language) {
                LanguageStore.shared.language = language
            }
            HouseholdStore.shared.hasHouseCat = profile.hasHouseCat
            applyingRemote = false
        } catch {
            applyingRemote = false
            await push()
        }
    }

    func schedulePush() {
        guard !applyingRemote else { return }
        guard SessionStore.shared.isAuthenticated else { return }
        pushTask?.cancel()
        pushTask = Task {
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            await push()
        }
    }

    func push() async {
        guard !applyingRemote else { return }
        guard let userID = SessionStore.shared.userID else { return }
        do {
            let client = try SupabaseManager.requireClient()
            let record = ProfileRecord(
                id: userID,
                language: LanguageStore.shared.language.rawValue,
                hasHouseCat: HouseholdStore.shared.hasHouseCat
            )
            try await client
                .from("profiles")
                .upsert(record)
                .execute()
        } catch {
            applyingRemote = false
            PlantStore.shared.reportError(PlanetText.localized("Could not save settings."))
        }
    }
}
