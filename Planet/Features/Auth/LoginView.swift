import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var sessionStore: SessionStore

    @State private var email = ""
    @State private var password = ""
    @State private var isSignUp = false
    @State private var isWorking = false
    @State private var notice: String?
    @State private var errorMessage: String?
    @FocusState private var focusedField: Field?

    private enum Field {
        case email, password
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    ScreenHeader(
                        title: "Planet",
                        subtitle: "Your indoor garden, wherever you are."
                    )
                    .padding(.top, 24)

                    if !AppSecrets.isSupabaseConfigured {
                        ErrorBanner(
                            message: PlanetText.localized("Could not reach Supabase. Add SUPABASE_URL and SUPABASE_ANON_KEY in Config/Secrets.xcconfig.")
                        )
                    }

                    if let errorMessage {
                        ErrorBanner(message: errorMessage)
                    }

                    if let notice {
                        Text(notice)
                            .font(Typography.body)
                            .foregroundStyle(Palette.leaf)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    fieldBlock(title: "Email") {
                        TextField("you@garden.com", text: $email)
                            .textContentType(.username)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .focused($focusedField, equals: .email)
                    }

                    fieldBlock(title: "Password") {
                        SecureField("At least 6 characters", text: $password)
                            .textContentType(isSignUp ? .newPassword : .password)
                            .focused($focusedField, equals: .password)
                    }

                    Button {
                        Task { await submit() }
                    } label: {
                        HStack {
                            if isWorking {
                                ProgressView()
                                    .tint(Palette.onLeaf)
                            }
                            Text(isSignUp ? "Create account" : "Sign in")
                        }
                    }
                    .buttonStyle(PlanetPrimaryButtonStyle())
                    .disabled(isWorking || !AppSecrets.isSupabaseConfigured)

                    Button {
                        isSignUp.toggle()
                        notice = nil
                        errorMessage = nil
                    } label: {
                        Text(isSignUp ? "Already have an account? Sign in" : "Need an account? Create one")
                    }
                    .buttonStyle(PlanetQuietButtonStyle())
                    .disabled(isWorking)
                }
                .padding(ThemeMetrics.padding)
                .padding(.bottom, 48)
            }
            .scrollDismissesKeyboard(.interactively)
            .scrollContentBackground(.hidden)
            .planetScreen()
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private func fieldBlock<Content: View>(title: LocalizedStringKey, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .careLabelStyle()
            content()
                .font(Typography.body)
                .padding(14)
                .background(Palette.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Palette.hairline, lineWidth: 1)
                )
        }
    }

    private func submit() async {
        errorMessage = nil
        notice = nil
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard trimmedEmail.contains("@"), password.count >= 6 else {
            errorMessage = PlanetText.localized("Enter a valid email and a password of at least 6 characters.")
            return
        }

        isWorking = true
        defer { isWorking = false }

        do {
            if isSignUp {
                let signedIn = try await sessionStore.signUp(email: trimmedEmail, password: password)
                if !signedIn {
                    notice = PlanetText.localized("Check your email to confirm the account, then sign in.")
                    isSignUp = false
                }
            } else {
                try await sessionStore.signIn(email: trimmedEmail, password: password)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    LoginView()
        .environmentObject(SessionStore.shared)
        .environmentObject(LanguageStore.shared)
}
