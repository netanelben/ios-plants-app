import Foundation
import Combine
import Supabase

@MainActor
final class SessionStore: ObservableObject {
    static let shared = SessionStore()

    @Published private(set) var session: Session?
    @Published private(set) var isBootstrapping = true
    @Published private(set) var isSigningOut = false
    @Published var errorMessage: String?

    var isAuthenticated: Bool { session != nil }
    var userID: UUID? { session?.user.id }

    private var didStart = false

    private init() {}

    func start() {
        guard !didStart else { return }
        didStart = true

        guard let client = SupabaseManager.client else {
            isBootstrapping = false
            return
        }

        Task {
            for await (event, session) in client.auth.authStateChanges {
                self.session = session

                switch event {
                case .initialSession, .signedIn:
                    if session != nil {
                        PlantStore.shared.beginLoad()
                    }
                    if isBootstrapping {
                        isBootstrapping = false
                    }
                    if session != nil {
                        await ProfileService.shared.pull()
                        await PlantStore.shared.load()
                    }
                case .signedOut:
                    if isBootstrapping {
                        isBootstrapping = false
                    }
                    PlantStore.shared.clear()
                default:
                    if isBootstrapping {
                        isBootstrapping = false
                    }
                }
            }
        }
    }

    func signIn(email: String, password: String) async throws {
        let client = try SupabaseManager.requireClient()
        _ = try await client.auth.signIn(email: email, password: password)
    }

    func signUp(email: String, password: String) async throws -> Bool {
        let client = try SupabaseManager.requireClient()
        let response = try await client.auth.signUp(email: email, password: password)
        return response.session != nil
    }

    func signOut() async {
        isSigningOut = true
        defer { isSigningOut = false }
        do {
            let client = try SupabaseManager.requireClient()
            try await client.auth.signOut()
        } catch {
            errorMessage = error.localizedDescription
        }
        session = nil
        PlantStore.shared.clear()
    }
}
