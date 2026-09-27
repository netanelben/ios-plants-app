import SwiftUI

enum PlanetShape {
    static var card: RoundedRectangle {
        RoundedRectangle(cornerRadius: ThemeMetrics.cardRadius, style: .continuous)
    }

    static var chip: RoundedRectangle {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
    }
}

struct PlanetPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Typography.body.weight(.semibold))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .foregroundStyle(Palette.onLeaf)
            .background(Palette.leaf, in: PlanetShape.card)
            .contentShape(PlanetShape.card)
            .opacity(opacity(pressed: configuration.isPressed))
    }

    private func opacity(pressed: Bool) -> Double {
        if !isEnabled { return 0.7 }
        return pressed ? 0.88 : 1
    }
}

struct PlanetSecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    var foreground: Color = Palette.leaf

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Typography.body.weight(.semibold))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .foregroundStyle(foreground)
            .background(Palette.surface, in: PlanetShape.card)
            .overlay(PlanetShape.card.stroke(Palette.hairline, lineWidth: 1))
            .contentShape(PlanetShape.card)
            .opacity(isEnabled ? (configuration.isPressed ? 0.88 : 1) : 0.7)
    }
}

struct PlanetQuietButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Typography.callout)
            .foregroundStyle(Palette.inkMuted)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

struct PlantCard: View {
    let plant: Plant
    let image: UIImage?
    var showCatSafety: Bool = false
    var isSyncing: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack(alignment: .topTrailing) {
                PlantPhoto(image: image, cornerRadius: ThemeMetrics.photoRadius)
                    .aspectRatio(1, contentMode: .fit)
                PlantStatusBadges(plant: plant, showCat: showCatSafety, includeLight: true)
                    .padding(8)
            }
            .overlay(alignment: .topLeading) {
                if isSyncing {
                    SyncBadge()
                        .padding(8)
                }
            }

            Text(plant.displayName)
                .font(Typography.plantName)
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
        }
        .contentShape(Rectangle())
    }
}

struct PlantPhoto: View {
    let image: UIImage?
    var cornerRadius: CGFloat = ThemeMetrics.photoRadius

    var body: some View {
        ZStack {
            Palette.surface
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "leaf.fill")
                    .font(.system(size: 28))
                    .foregroundStyle(Palette.leaf.opacity(0.55))
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .stroke(Palette.hairline, lineWidth: 1)
        )
    }
}

struct IndicatorBadge: View {
    let symbol: String
    var urgent: Bool = false
    var caption: String? = nil
    let accessibility: String
    var size: CGFloat = 30

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Image(systemName: symbol)
                .font(.system(size: size * 0.43, weight: .semibold))
                .foregroundStyle(urgent ? Palette.onClay : Palette.onLeaf)
                .frame(width: size, height: size)
                .background(urgent ? Palette.clay : Palette.leaf, in: Circle())
                .overlay(
                    Circle().stroke(Palette.surface.opacity(0.9), lineWidth: 1.5)
                )

            if let caption {
                Text(caption)
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundStyle(urgent ? Palette.onClay : Palette.onLeaf)
                    .padding(.horizontal, 3)
                    .padding(.vertical, 1)
                    .background(urgent ? Palette.clay : Palette.leaf, in: Capsule())
                    .overlay(Capsule().stroke(Palette.surface, lineWidth: 1))
                    .offset(x: 4, y: 4)
            }
        }
        .accessibilityLabel(accessibility)
    }
}

struct CatSafetyBadge: View {
    let isSafe: Bool
    var size: CGFloat = 30

    var body: some View {
        IndicatorBadge(
            symbol: "cat.fill",
            urgent: !isSafe,
            accessibility: isSafe ? PlanetText.localized("Cat friendly") : PlanetText.localized("Not safe for cats"),
            size: size
        )
    }
}

struct WateringBadge: View {
    let status: WateringStatus
    let daysUntil: Int
    var size: CGFloat = 30

    var body: some View {
        IndicatorBadge(
            symbol: status == .dueToday ? "drop" : "drop.fill",
            urgent: status != .upcoming,
            caption: status == .upcoming && daysUntil > 1 ? "\(min(daysUntil, 9))" : nil,
            accessibility: PlanetText.localized(accessibilityKey),
            size: size
        )
    }

    private var accessibilityKey: String.LocalizationValue {
        switch status {
        case .overdue: return "Overdue"
        case .dueToday: return "Due today"
        case .upcoming:
            if daysUntil <= 1 { return "Tomorrow" }
            return "In \(daysUntil) days"
        }
    }
}

struct LightBadge: View {
    let level: LightLevel
    var size: CGFloat = 30

    var body: some View {
        IndicatorBadge(
            symbol: level.symbol,
            accessibility: PlanetText.localized(level.accessibilityKey),
            size: size
        )
    }
}

struct HumidityBadge: View {
    let level: HumidityLevel
    var size: CGFloat = 30

    var body: some View {
        IndicatorBadge(
            symbol: level.symbol,
            accessibility: PlanetText.localized(level.accessibilityKey),
            size: size
        )
    }
}

struct PlantStatusBadges: View {
    let plant: Plant
    var showCat: Bool
    var includeLight: Bool = true
    var size: CGFloat = 30

    var body: some View {
        VStack(spacing: 6) {
            WateringBadge(status: plant.wateringStatus, daysUntil: plant.daysUntilWatering, size: size)
            if includeLight {
                LightBadge(level: plant.lightLevel, size: size)
            }
            if showCat {
                CatSafetyBadge(isSafe: !plant.toxicToPets, size: size)
            }
        }
    }
}

struct CareIconRow: View {
    let plant: Plant
    var showCat: Bool

    var body: some View {
        HStack(spacing: 0) {
            iconColumn {
                WateringBadge(status: plant.wateringStatus, daysUntil: plant.daysUntilWatering)
            } caption: {
                Text("Water")
            }

            iconColumn {
                LightBadge(level: plant.lightLevel)
            } caption: {
                Text("Light")
            }

            iconColumn {
                HumidityBadge(level: plant.humidityLevel)
            } caption: {
                Text("Humidity")
            }

            if showCat {
                iconColumn {
                    CatSafetyBadge(isSafe: !plant.toxicToPets)
                } caption: {
                    Text("Pets")
                }
            }

            if !plant.isHouseplant {
                iconColumn {
                    IndicatorBadge(
                        symbol: "leaf",
                        urgent: true,
                        accessibility: PlanetText.localized("Not a typical houseplant")
                    )
                } caption: {
                    Text("Houseplant")
                }
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: ThemeMetrics.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: ThemeMetrics.cardRadius, style: .continuous)
                .stroke(Palette.hairline, lineWidth: 1)
        )
    }

    private func iconColumn<Icon: View, Caption: View>(
        @ViewBuilder icon: () -> Icon,
        @ViewBuilder caption: () -> Caption
    ) -> some View {
        VStack(spacing: 8) {
            icon()
            caption()
                .careLabelStyle()
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }
}

struct CareCard: View {
    let symbol: String
    let label: LocalizedStringKey
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(label, systemImage: symbol)
                .careLabelStyle()
                .labelStyle(.titleAndIcon)
            Text(value.isEmpty ? "—" : value)
                .font(Typography.body)
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: ThemeMetrics.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: ThemeMetrics.cardRadius, style: .continuous)
                .stroke(Palette.hairline, lineWidth: 1)
        )
    }
}

struct WaterButton: View {
    var title: LocalizedStringKey = "I watered"
    var isBusy: Bool = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if isBusy {
                    ProgressView()
                        .tint(Palette.onLeaf)
                } else {
                    Image(systemName: "drop.fill")
                }
                Text(title)
            }
        }
        .buttonStyle(PlanetPrimaryButtonStyle())
        .disabled(isBusy)
        .accessibilityLabel(title)
        .accessibilityValue(isBusy ? "Saving…" : "")
    }
}

struct DueChip: View {
    let status: WateringStatus
    let caption: String

    var body: some View {
        Text(caption)
            .font(Typography.caption)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .foregroundStyle(foreground)
            .background(background, in: Capsule())
            .overlay(
                Capsule()
                    .stroke(stroke, lineWidth: status == .upcoming ? 1 : 0)
            )
    }

    private var foreground: Color {
        switch status {
        case .overdue, .dueToday: return Palette.onClay
        case .upcoming: return Palette.leaf
        }
    }

    private var background: Color {
        switch status {
        case .overdue, .dueToday: return Palette.clay
        case .upcoming: return Palette.leaf.opacity(0.12)
        }
    }

    private var stroke: Color {
        status == .upcoming ? Palette.hairline : .clear
    }
}

struct EmptyJournal: View {
    let symbol: String
    let title: LocalizedStringKey
    let message: LocalizedStringKey

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 44))
                .foregroundStyle(Palette.leaf)
            Text(title)
                .font(Typography.title)
                .multilineTextAlignment(.center)
            Text(message)
                .font(Typography.body)
                .foregroundStyle(Palette.inkMuted)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct JournalLoading: View {
    var body: some View {
        VStack(spacing: 14) {
            ProgressView()
                .tint(Palette.leaf)
                .scaleEffect(1.15)
            Text("Loading your plants…")
                .font(Typography.body)
                .foregroundStyle(Palette.inkMuted)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Loading your plants…")
    }
}

struct SyncBadge: View {
    var size: CGFloat = 28

    var body: some View {
        ProgressView()
            .controlSize(.small)
            .tint(Palette.onLeaf)
            .frame(width: size, height: size)
            .background(Palette.leaf.opacity(0.92), in: Circle())
            .overlay(Circle().stroke(Palette.surface.opacity(0.9), lineWidth: 1.5))
            .accessibilityLabel("Saving…")
    }
}

struct AnalyzingPulse: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulsing = false

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "leaf.fill")
                .font(.system(size: 48))
                .foregroundStyle(Palette.leaf)
                .scaleEffect(reduceMotion ? 1 : (pulsing ? 1.08 : 0.92))
                .opacity(reduceMotion ? 1 : (pulsing ? 1 : 0.55))
            Text("Reading the leaves…")
                .font(Typography.title)
            Text("Finding the plant and writing a care sheet.")
                .font(Typography.body)
                .foregroundStyle(Palette.inkMuted)
                .multilineTextAlignment(.center)
        }
        .padding(32)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) {
                pulsing = true
            }
        }
    }
}

struct ScreenHeader: View {
    let title: LocalizedStringKey
    var subtitle: LocalizedStringKey? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(Typography.display)
                .foregroundStyle(Palette.ink)
            if let subtitle {
                Text(subtitle)
                    .font(Typography.body)
                    .foregroundStyle(Palette.inkMuted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct ErrorBanner: View {
    let message: String

    var body: some View {
        Text(message)
            .font(Typography.callout)
            .foregroundStyle(Palette.danger)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(Palette.danger.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

