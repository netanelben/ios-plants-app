import Foundation
import Supabase
import UIKit

@MainActor
final class PlantStore: ObservableObject {
    static let shared = PlantStore()

    @Published private(set) var plants: [Plant] = []
    @Published private(set) var pendingIDs: Set<UUID> = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private var inflight: [UUID: Task<Void, Never>] = [:]

    private init() {}

    var dueCount: Int {
        plants.filter { $0.wateringStatus != .upcoming }.count
    }

    func plant(id: UUID) -> Plant? {
        plants.first { $0.id == id }
    }

    func isPending(_ id: UUID) -> Bool {
        pendingIDs.contains(id)
    }

    func clearError() {
        errorMessage = nil
    }

    func reportError(_ message: String) {
        errorMessage = message
    }

    func beginLoad() {
        if plants.isEmpty {
            isLoading = true
        }
    }

    func load() async {
        guard SessionStore.shared.isAuthenticated else {
            plants = []
            return
        }
        isLoading = true
        defer { isLoading = false }
        do {
            let fetched = try await PlantRepository.fetchAll()
            plants = mergePending(into: fetched)
            await hydrateMissingPhotos()
            await WateringReminderService.shared.rescheduleAll(plants: plants)
            WateringReminderService.shared.refreshBadge(plants: plants)
            if errorMessage != nil, pendingIDs.isEmpty {
                errorMessage = nil
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func add(_ plant: Plant, photoJPEG: Data) throws {
        var saved = plant
        if saved.userId == nil {
            saved.userId = SessionStore.shared.userID
        }
        saved.photoPath = try PlantRepository.photoPath(plantID: saved.id)
        try PlantPhotoStore.save(photoJPEG, id: saved.id)

        let snapshot = plants
        plants.insert(saved, at: 0)
        pendingIDs.insert(saved.id)
        WateringReminderService.shared.refreshBadge(plants: plants)
        Task { await WateringReminderService.shared.schedule(for: saved) }

        runRemote(id: saved.id) {
            _ = try await PlantRepository.uploadPhoto(plantID: saved.id, data: photoJPEG)
            try await PlantRepository.upsert(saved)
        } rollback: { [weak self] in
            guard let self else { return }
            self.plants = snapshot
            PlantPhotoStore.delete(id: saved.id)
            WateringReminderService.shared.cancel(plantID: saved.id)
            WateringReminderService.shared.refreshBadge(plants: self.plants)
            self.reportError(PlanetText.localized("Could not save this plant. It was removed from your journal."))
        }
    }

    func delete(_ plant: Plant) async {
        inflight[plant.id]?.cancel()
        await inflight[plant.id]?.value
        inflight[plant.id] = nil

        let snapshot = plants
        plants.removeAll { $0.id == plant.id }
        pendingIDs.remove(plant.id)
        WateringReminderService.shared.cancel(plantID: plant.id)
        WateringReminderService.shared.refreshBadge(plants: plants)

        do {
            try await PlantRepository.delete(plant)
            PlantPhotoStore.delete(id: plant.id)
        } catch {
            plants = snapshot
            await WateringReminderService.shared.schedule(for: plant)
            WateringReminderService.shared.refreshBadge(plants: plants)
            reportError(PlanetText.localized("Could not remove this plant. It is back in your journal."))
        }
    }

    func markWatered(id: UUID) async {
        guard !pendingIDs.contains(id) else { return }
        guard let original = plant(id: id) else { return }
        var watered = original
        watered.markWatered()
        upsertLocal(watered)
        pendingIDs.insert(id)
        await WateringReminderService.shared.schedule(for: watered)
        WateringReminderService.shared.refreshBadge(plants: plants)

        runRemote(id: id) {
            try await PlantRepository.upsert(watered)
        } rollback: { [weak self] in
            guard let self else { return }
            self.upsertLocal(original)
            Task { await WateringReminderService.shared.schedule(for: original) }
            WateringReminderService.shared.refreshBadge(plants: self.plants)
            self.reportError(PlanetText.localized("Could not save watering. Try again."))
        }
    }

    func clear() {
        inflight.values.forEach { $0.cancel() }
        inflight.removeAll()
        plants = []
        pendingIDs = []
        errorMessage = nil
        isLoading = false
        WateringReminderService.shared.refreshBadge(plants: [])
    }

    func replaceForPreview(_ plants: [Plant]) {
        self.plants = plants
    }

    private func runRemote(
        id: UUID,
        remote: @escaping @MainActor () async throws -> Void,
        rollback: @escaping @MainActor () -> Void
    ) {
        inflight[id]?.cancel()
        pendingIDs.insert(id)
        let task = Task { @MainActor in
            do {
                try Task.checkCancellation()
                try await remote()
                try Task.checkCancellation()
                pendingIDs.remove(id)
            } catch is CancellationError {
                pendingIDs.remove(id)
            } catch {
                rollback()
                pendingIDs.remove(id)
            }
            inflight[id] = nil
        }
        inflight[id] = task
    }

    private func mergePending(into fetched: [Plant]) -> [Plant] {
        var merged = fetched
        for local in plants where pendingIDs.contains(local.id) {
            if let index = merged.firstIndex(where: { $0.id == local.id }) {
                merged[index] = local
            } else {
                merged.insert(local, at: 0)
            }
        }
        return merged
    }

    private func upsertLocal(_ plant: Plant) {
        if let index = plants.firstIndex(where: { $0.id == plant.id }) {
            plants[index] = plant
        } else {
            plants.insert(plant, at: 0)
        }
    }

    private func hydrateMissingPhotos() async {
        var changed = false
        for plant in plants {
            if PlantPhotoStore.load(id: plant.id) != nil { continue }
            guard let path = plant.photoPath, !path.isEmpty else { continue }
            do {
                let data = try await PlantRepository.downloadPhoto(path: path)
                try PlantPhotoStore.save(data, id: plant.id)
                changed = true
            } catch {
                continue
            }
        }
        if changed {
            objectWillChange.send()
        }
    }
}

@MainActor
enum PlantRepository {
    static func photoPath(plantID: UUID) throws -> String {
        guard let userID = SessionStore.shared.userID else {
            throw PlanetCloudError.notSignedIn
        }
        return "\(userID.uuidString.lowercased())/\(plantID.uuidString.lowercased()).jpg"
    }

    static func fetchAll() async throws -> [Plant] {
        let client = try SupabaseManager.requireClient()
        return try await client
            .from("plants")
            .select()
            .order("created_at", ascending: false)
            .execute()
            .value
    }

    static func upsert(_ plant: Plant) async throws {
        let client = try SupabaseManager.requireClient()
        var row = plant
        if row.userId == nil {
            row.userId = SessionStore.shared.userID
        }
        guard row.userId != nil else { throw PlanetCloudError.notSignedIn }
        try await client
            .from("plants")
            .upsert(row)
            .execute()
    }

    static func delete(_ plant: Plant) async throws {
        let client = try SupabaseManager.requireClient()
        if let path = plant.photoPath, !path.isEmpty {
            _ = try? await client.storage.from("plant-photos").remove(paths: [path])
        }
        try await client
            .from("plants")
            .delete()
            .eq("id", value: plant.id)
            .execute()
    }

    static func uploadPhoto(plantID: UUID, data: Data) async throws -> String {
        let client = try SupabaseManager.requireClient()
        let path = try photoPath(plantID: plantID)
        try await client.storage
            .from("plant-photos")
            .upload(
                path,
                data: data,
                options: FileOptions(contentType: "image/jpeg", upsert: true)
            )
        return path
    }

    static func downloadPhoto(path: String) async throws -> Data {
        let client = try SupabaseManager.requireClient()
        return try await client.storage.from("plant-photos").download(path: path)
    }
}
