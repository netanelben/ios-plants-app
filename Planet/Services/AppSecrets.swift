import Foundation

enum AppSecrets {
    static var geminiAPIKey: String {
        cleaned(Bundle.main.object(forInfoDictionaryKey: "GEMINI_API_KEY") as? String) ?? ""
    }

    static var geminiModel: String {
        cleaned(Bundle.main.object(forInfoDictionaryKey: "GEMINI_MODEL") as? String) ?? "gemini-3.6-flash"
    }

    static var supabaseURL: URL? {
        guard let raw = cleaned(Bundle.main.object(forInfoDictionaryKey: "SUPABASE_URL") as? String) else {
            return nil
        }
        guard let url = URL(string: raw), let host = url.host, !host.isEmpty else {
            return nil
        }
        guard url.scheme == "https" || url.scheme == "http" else {
            return nil
        }
        return url
    }

    static var supabaseAnonKey: String? {
        cleaned(Bundle.main.object(forInfoDictionaryKey: "SUPABASE_ANON_KEY") as? String)
    }

    static var isSupabaseConfigured: Bool {
        supabaseURL != nil && supabaseAnonKey != nil
    }

    private static func cleaned(_ value: String?) -> String? {
        guard let value else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return nil }
        if trimmed.hasPrefix("$(") { return nil }
        let lower = trimmed.lowercased()
        if lower.contains("your_") || lower.contains("your-") { return nil }
        return trimmed
    }
}
