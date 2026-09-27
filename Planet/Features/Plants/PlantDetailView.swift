import SwiftUI

struct PlantDetailView: View {
    let plantID: UUID
    @EnvironmentObject private var plantStore: PlantStore
    @EnvironmentObject private var householdStore: HouseholdStore
    @State private var wateredPulse = false

    private var plant: Plant? {
        plantStore.plant(id: plantID)
    }

    var body: some View {
        Group {
            if let plant {
                detail(for: plant)
            } else {
                EmptyJournal(
                    symbol: "leaf",
                    title: "Plant missing",
                    message: "This plant is no longer in your journal."
                )
            }
        }
        .planetScreen()
        .navigationBarTitleDisplayMode(.inline)
        .navigationTitle("")
        .toolbar(.visible, for: .navigationBar)
    }

    private func detail(for plant: Plant) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ZStack(alignment: .topTrailing) {
                    PlantPhoto(image: PlantPhotoStore.load(id: plant.id))
                        .aspectRatio(1, contentMode: .fit)
                    PlantStatusBadges(
                        plant: plant,
                        showCat: householdStore.hasHouseCat,
                        includeLight: true
                    )
                    .padding(12)
                }
                .overlay(alignment: .topLeading) {
                    if plantStore.isPending(plant.id) {
                        SyncBadge()
                            .padding(12)
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(plant.displayName)
                        .font(Typography.display)
                    if !plant.scientificName.isEmpty {
                        Text(plant.scientificName)
                            .font(Typography.body)
                            .italic()
                            .foregroundStyle(Palette.inkMuted)
                    }
                    if plant.commonName != plant.displayName, !plant.commonName.isEmpty {
                        Text(plant.commonName)
                            .font(Typography.callout)
                            .foregroundStyle(Palette.inkMuted)
                    }
                }

                nextWaterStrip(plant)

                CareIconRow(plant: plant, showCat: householdStore.hasHouseCat)

                WaterButton(isBusy: plantStore.isPending(plant.id)) {
                    waterNow()
                }
                .opacity(wateredPulse ? 0.7 : 1)

                careGrid(plant)

                if !plant.careTips.isEmpty {
                    journalBlock(title: "How to treat it", items: plant.careTips)
                }

                if !plant.commonProblems.isEmpty {
                    journalBlock(title: "Common problems", items: plant.commonProblems)
                }
            }
            .padding(ThemeMetrics.padding)
            .padding(.bottom, 96)
        }
        .scrollContentBackground(.hidden)
    }

    private func nextWaterStrip(_ plant: Plant) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: "drop.fill")
                .foregroundStyle(plant.wateringStatus == .upcoming ? Palette.leaf : Palette.clay)
            VStack(alignment: .leading, spacing: 2) {
                Text("Next watering")
                    .careLabelStyle()
                Text(plant.wateringCaption)
                    .font(Typography.plantName)
            }
            Spacer()
        }
        .padding(16)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: ThemeMetrics.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: ThemeMetrics.cardRadius, style: .continuous)
                .stroke(Palette.hairline, lineWidth: 1)
        )
    }

    private func careGrid(_ plant: Plant) -> some View {
        VStack(spacing: 12) {
            CareCard(
                symbol: "drop",
                label: "Water",
                value: PlanetText.localized("Every \(plant.wateringIntervalDays) days")
            )
            CareCard(symbol: "sun.max", label: "Light", value: plant.light)
            CareCard(symbol: "humidity", label: "Humidity", value: plant.humidity)
            CareCard(symbol: "thermometer", label: "Temperature", value: plant.temperatureRangeC)
            CareCard(symbol: "leaf.arrow.triangle.circlepath", label: "Fertilizer", value: plant.fertilizer)
            CareCard(
                symbol: plant.toxicToPets ? "exclamationmark.triangle" : "pawprint",
                label: "Pets",
                value: plant.toxicToPets
                    ? PlanetText.localized("Toxic to pets if chewed")
                    : PlanetText.localized("Generally considered non-toxic to pets")
            )
        }
    }

    private func journalBlock(title: LocalizedStringKey, items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .careLabelStyle()
            VStack(alignment: .leading, spacing: 8) {
                ForEach(items, id: \.self) { item in
                    HStack(alignment: .top, spacing: 8) {
                        Text("·")
                            .foregroundStyle(Palette.leaf)
                        Text(item)
                            .font(Typography.body)
                            .fixedSize(horizontal: false, vertical: true)
                    }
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
    }

    private func waterNow() {
        wateredPulse = true
        Task {
            await plantStore.markWatered(id: plantID)
            try? await Task.sleep(for: .milliseconds(220))
            wateredPulse = false
        }
    }
}
