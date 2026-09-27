import SwiftUI

struct RootView: View {
    @EnvironmentObject private var plantStore: PlantStore
    @State private var didSchedule = false
    @State private var selectedTab = ProcessInfo.processInfo.arguments.contains("-previewToday") ? 1
        : ProcessInfo.processInfo.arguments.contains("-previewSettings") ? 2
        : 0

    var body: some View {
        ZStack(alignment: .top) {
            TabView(selection: $selectedTab) {
                PlantListView()
                    .tabItem {
                        Label("My Plants", systemImage: "leaf")
                    }
                    .tag(0)

                TodayView()
                    .tabItem {
                        Label("Today", systemImage: "drop")
                    }
                    .badge(plantStore.dueCount == 0 ? 0 : plantStore.dueCount)
                    .tag(1)

                SettingsView()
                    .tabItem {
                        Label("Settings", systemImage: "gearshape")
                    }
                    .tag(2)
            }
            .tint(Palette.leaf)

            if let errorMessage = plantStore.errorMessage {
                ErrorBanner(message: errorMessage)
                    .padding(.horizontal, ThemeMetrics.padding)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.25), value: plantStore.errorMessage)
        .onAppear {
            seedPreviewPlantsIfNeeded()
            WateringReminderService.shared.refreshBadge(plants: plantStore.plants)
        }
        .task {
            seedPreviewPlantsIfNeeded()
            guard !didSchedule else { return }
            didSchedule = true
            await WateringReminderService.shared.rescheduleAll(plants: plantStore.plants)
        }
        .onChange(of: plantStore.dueCount) { _, _ in
            WateringReminderService.shared.refreshBadge(plants: plantStore.plants)
        }
        .onChange(of: plantStore.errorMessage) { _, newValue in
            guard let newValue else { return }
            Task {
                try? await Task.sleep(for: .seconds(4))
                if plantStore.errorMessage == newValue {
                    plantStore.clearError()
                }
            }
        }
    }

    private func seedPreviewPlantsIfNeeded() {
        guard ProcessInfo.processInfo.arguments.contains("-previewPlants") else { return }
        guard plantStore.plants.isEmpty else { return }
        plantStore.replaceForPreview([
            Plant.preview("Monstera", daysUntilWater: 0),
            Plant.preview("Snake plant", daysUntilWater: 5, interval: 14, toxicToPets: false),
            Plant.preview("Pothos", daysUntilWater: -2)
        ])
    }
}
