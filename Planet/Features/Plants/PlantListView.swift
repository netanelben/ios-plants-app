import SwiftUI

struct PlantListView: View {
    @EnvironmentObject private var plantStore: PlantStore
    @EnvironmentObject private var languageStore: LanguageStore
    @EnvironmentObject private var householdStore: HouseholdStore
    @State private var showingAdd = false
    @State private var path = NavigationPath()

    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    private var plants: [Plant] {
        plantStore.plants.sorted { $0.createdAt > $1.createdAt }
    }

    var body: some View {
        NavigationStack(path: $path) {
            VStack(spacing: 0) {
                HStack(alignment: .top) {
                    ScreenHeader(title: "My Plants", subtitle: "Your indoor garden journal")
                    addButton
                }
                .padding(.horizontal, ThemeMetrics.padding)
                .padding(.top, 8)
                .padding(.bottom, 12)

                if plants.isEmpty {
                    if plantStore.isLoading {
                        JournalLoading()
                    } else {
                        EmptyJournal(
                            symbol: "leaf",
                            title: "Your windowsill is empty",
                            message: "Photograph a houseplant to start its care journal."
                        )
                    }
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 20) {
                            ForEach(plants) { plant in
                                NavigationLink(value: plant.id) {
                                    PlantCard(
                                        plant: plant,
                                        image: PlantPhotoStore.load(id: plant.id),
                                        showCatSafety: householdStore.hasHouseCat,
                                        isSyncing: plantStore.isPending(plant.id)
                                    )
                                }
                                .buttonStyle(.plain)
                                .contentShape(Rectangle())
                                .contextMenu {
                                    Button(role: .destructive) {
                                        Task { await plantStore.delete(plant) }
                                    } label: {
                                        Label("Remove", systemImage: "trash")
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, ThemeMetrics.padding)
                        .padding(.bottom, 96)
                    }
                    .scrollContentBackground(.hidden)
                    .refreshable {
                        await plantStore.load()
                    }
                }
            }
            .planetScreen()
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: UUID.self) { id in
                PlantDetailView(plantID: id)
            }
            .sheet(isPresented: $showingAdd) {
                AddPlantView()
                    .environmentObject(languageStore)
                    .environmentObject(householdStore)
                    .environmentObject(plantStore)
                    .environment(\.locale, languageStore.locale)
                    .environment(\.layoutDirection, languageStore.layoutDirection)
            }
            .onAppear {
                if ProcessInfo.processInfo.arguments.contains("-previewAdd") {
                    showingAdd = true
                }
                openPreviewDetailIfNeeded()
            }
            .onChange(of: plants.count) { _, _ in
                openPreviewDetailIfNeeded()
            }
        }
    }

    private var addButton: some View {
        Button {
            showingAdd = true
        } label: {
            Image(systemName: "plus")
                .font(.body.weight(.semibold))
                .foregroundStyle(Palette.onLeaf)
                .frame(width: 44, height: 44)
                .background(Palette.leaf, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Add a plant")
    }

    private func openPreviewDetailIfNeeded() {
        guard ProcessInfo.processInfo.arguments.contains("-previewDetail") else { return }
        guard path.isEmpty else { return }
        guard let plant = plants.first(where: { $0.nickname == "Monstera" }) ?? plants.first else { return }
        path.append(plant.id)
    }
}

#Preview {
    let _ = PlantStore.shared.replaceForPreview([
        Plant.preview("Monstera", daysUntilWater: 0),
        Plant.preview("Snake plant", daysUntilWater: 4, interval: 14)
    ])
    return PlantListView()
        .environmentObject(PlantStore.shared)
        .environmentObject(LanguageStore.shared)
        .environmentObject(HouseholdStore.shared)
}
