import SwiftUI

struct TodayView: View {
    @EnvironmentObject private var plantStore: PlantStore
    @EnvironmentObject private var householdStore: HouseholdStore

    private var plants: [Plant] {
        plantStore.plants.sorted { $0.nextWateringAt < $1.nextWateringAt }
    }

    private var duePlants: [Plant] {
        plants.filter { $0.wateringStatus != .upcoming }
    }

    var body: some View {
        NavigationStack {
            Group {
                if plants.isEmpty {
                    if plantStore.isLoading {
                        JournalLoading()
                    } else {
                        EmptyJournal(
                            symbol: "drop",
                            title: "Nothing to water yet",
                            message: "Add a plant and watering days will appear here."
                        )
                    }
                } else if duePlants.isEmpty {
                    EmptyJournal(
                        symbol: "leaf.fill",
                        title: "All caught up",
                        message: "Nobody is thirsty today. Enjoy the quiet windowsill."
                    )
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            ScreenHeader(title: "Today", subtitle: "Who needs a drink")
                                .padding(.horizontal, ThemeMetrics.padding)
                                .padding(.top, 8)

                            ForEach(duePlants) { plant in
                                TodayRow(plant: plant, showCatSafety: householdStore.hasHouseCat)
                                    .padding(.horizontal, ThemeMetrics.padding)
                            }
                        }
                        .padding(.bottom, 96)
                    }
                    .scrollContentBackground(.hidden)
                }
            }
            .planetScreen()
            .navigationTitle("Today")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}

private struct TodayRow: View {
    let plant: Plant
    var showCatSafety: Bool = false
    @EnvironmentObject private var plantStore: PlantStore

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            NavigationLink {
                PlantDetailView(plantID: plant.id)
            } label: {
                HStack(spacing: 14) {
                    ZStack(alignment: .topTrailing) {
                        PlantPhoto(image: PlantPhotoStore.load(id: plant.id), cornerRadius: 12)
                            .frame(width: 72, height: 72)
                        PlantStatusBadges(
                            plant: plant,
                            showCat: showCatSafety,
                            includeLight: false,
                            size: 22
                        )
                        .padding(4)
                    }
                    .overlay(alignment: .topLeading) {
                        if plantStore.isPending(plant.id) {
                            SyncBadge(size: 22)
                                .padding(4)
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text(plant.displayName)
                            .font(Typography.plantName)
                            .foregroundStyle(Palette.ink)
                    }
                    Spacer(minLength: 0)
                }
            }
            .buttonStyle(.plain)
            .contentShape(Rectangle())

            Button {
                Task { await plantStore.markWatered(id: plant.id) }
            } label: {
                Group {
                    if plantStore.isPending(plant.id) {
                        ProgressView()
                            .tint(Palette.onLeaf)
                    } else {
                        Image(systemName: "drop.fill")
                            .font(.body.weight(.semibold))
                    }
                }
                .foregroundStyle(Palette.onLeaf)
                .frame(width: 44, height: 44)
                .background(Palette.leaf, in: Circle())
                .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .disabled(plantStore.isPending(plant.id))
            .accessibilityLabel(PlanetText.localized("Water \(plant.displayName)"))
            .accessibilityValue(plantStore.isPending(plant.id) ? PlanetText.localized("Saving…") : "")
        }
        .padding(12)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: ThemeMetrics.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: ThemeMetrics.cardRadius, style: .continuous)
                .stroke(Palette.hairline, lineWidth: 1)
        )
    }
}

#Preview {
    let _ = PlantStore.shared.replaceForPreview([
        Plant.preview("Pothos", daysUntilWater: -1)
    ])
    return TodayView()
        .environmentObject(PlantStore.shared)
        .environmentObject(HouseholdStore.shared)
}
