import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var languageStore: LanguageStore
    @EnvironmentObject private var householdStore: HouseholdStore
    @EnvironmentObject private var sessionStore: SessionStore

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    ScreenHeader(
                        title: "Settings",
                        subtitle: "Language and home"
                    )

                    languageCard
                    catCard
                    accountCard

                    Text("Care notes already saved stay in the language Gemini wrote them.")
                        .font(Typography.callout)
                        .foregroundStyle(Palette.inkMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(ThemeMetrics.padding)
                .padding(.bottom, 96)
            }
            .scrollContentBackground(.hidden)
            .planetScreen()
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var languageCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Language")
                .careLabelStyle()

            Text("Choose English or Hebrew for menus and reminders.")
                .font(Typography.body)
                .foregroundStyle(Palette.inkMuted)
                .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: 10) {
                ForEach(AppLanguage.allCases) { language in
                    languageRow(language)
                }
            }
            .padding(.top, 4)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: ThemeMetrics.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: ThemeMetrics.cardRadius, style: .continuous)
                .stroke(Palette.hairline, lineWidth: 1)
        )
    }

    private var catCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Home")
                .careLabelStyle()

            Toggle(isOn: $householdStore.hasHouseCat) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Has a house cat")
                        .font(Typography.plantName)
                        .foregroundStyle(Palette.ink)
                    Text("Show which plants are safe for cats.")
                        .font(Typography.callout)
                        .foregroundStyle(Palette.inkMuted)
                }
            }
            .tint(Palette.leaf)

            if householdStore.hasHouseCat {
                HStack(spacing: 16) {
                    legend(isSafe: true, label: "Cat friendly")
                    legend(isSafe: false, label: "Not safe for cats")
                }
                .padding(.top, 4)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: ThemeMetrics.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: ThemeMetrics.cardRadius, style: .continuous)
                .stroke(Palette.hairline, lineWidth: 1)
        )
    }

    private var accountCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Account")
                .careLabelStyle()

            Text("Your plants sync to this account.")
                .font(Typography.body)
                .foregroundStyle(Palette.inkMuted)
                .fixedSize(horizontal: false, vertical: true)

            if let email = sessionStore.session?.user.email, !email.isEmpty {
                Text(email)
                    .font(Typography.callout)
                    .foregroundStyle(Palette.ink)
            }

            Button {
                Task { await sessionStore.signOut() }
            } label: {
                HStack(spacing: 8) {
                    if sessionStore.isSigningOut {
                        ProgressView()
                            .tint(Palette.clay)
                    }
                    Text("Sign out")
                }
            }
            .buttonStyle(PlanetSecondaryButtonStyle(foreground: Palette.clay))
            .disabled(sessionStore.isSigningOut)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: ThemeMetrics.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: ThemeMetrics.cardRadius, style: .continuous)
                .stroke(Palette.hairline, lineWidth: 1)
        )
    }

    private func legend(isSafe: Bool, label: LocalizedStringKey) -> some View {
        HStack(spacing: 8) {
            CatSafetyBadge(isSafe: isSafe)
            Text(label)
                .font(Typography.callout)
                .foregroundStyle(Palette.inkMuted)
        }
    }

    private func languageRow(_ language: AppLanguage) -> some View {
        let selected = languageStore.language == language
        return Button {
            languageStore.language = language
        } label: {
            HStack(spacing: 12) {
                Text(language.nativeName)
                    .font(Typography.plantName)
                    .foregroundStyle(Palette.ink)
                Spacer(minLength: 0)
                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Palette.leaf)
                } else {
                    Image(systemName: "circle")
                        .foregroundStyle(Palette.hairline)
                }
            }
            .padding(14)
            .background(
                (selected ? Palette.leaf.opacity(0.12) : Palette.background),
                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(selected ? Palette.leaf.opacity(0.45) : Palette.hairline, lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(language.nativeName)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

#Preview {
    SettingsView()
        .environmentObject(LanguageStore.shared)
        .environmentObject(HouseholdStore.shared)
        .environmentObject(SessionStore.shared)
}
