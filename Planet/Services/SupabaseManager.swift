import Foundation
import Supabase

enum SupabaseManager {
    static let client: SupabaseClient? = {
        guard let url = AppSecrets.supabaseURL, let key = AppSecrets.supabaseAnonKey else {
            return nil
        }
        return SupabaseClient(
            supabaseURL: url,
            supabaseKey: key,
            options: SupabaseClientOptions(
                db: .init(encoder: JSONCoding.encoder, decoder: JSONCoding.decoder)
            )
        )
    }()

    static func requireClient() throws -> SupabaseClient {
        guard let client else {
            throw PlanetCloudError.notConfigured
        }
        return client
    }
}

enum PlanetCloudError: LocalizedError {
    case notConfigured
    case notSignedIn

    var errorDescription: String? {
        switch self {
        case .notConfigured:
            return PlanetText.localized("Could not reach Supabase. Add SUPABASE_URL and SUPABASE_ANON_KEY in Config/Secrets.xcconfig.")
        case .notSignedIn:
            return PlanetText.localized("Sign in to save plants to your journal.")
        }
    }
}
