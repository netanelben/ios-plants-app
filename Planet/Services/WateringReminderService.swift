import Combine
import Foundation
import UserNotifications
import UIKit

@MainActor
final class WateringReminderService: ObservableObject {
    static let shared = WateringReminderService()

    private let center = UNUserNotificationCenter.current()
    private let delegate = ForegroundNotificationDelegate()

    private init() {
        center.delegate = delegate
    }

    func requestPermissionIfNeeded() async {
        if ProcessInfo.processInfo.arguments.contains("-previewPlants") { return }
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .notDetermined else { return }
        _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
    }

    func schedule(for plant: Plant) async {
        await requestPermissionIfNeeded()
        cancel(plantID: plant.id)

        guard plant.nextWateringAt > Date().addingTimeInterval(60) else { return }

        let content = UNMutableNotificationContent()
        content.title = PlanetText.localized("Time to water \(plant.displayName)")
        content.body = wateringBody(for: plant)
        content.sound = .default
        content.userInfo = ["plantID": plant.id.uuidString]

        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: plant.nextWateringAt
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(
            identifier: Self.identifier(for: plant.id),
            content: content,
            trigger: trigger
        )
        try? await center.add(request)
    }

    func cancel(plantID: UUID) {
        center.removePendingNotificationRequests(withIdentifiers: [Self.identifier(for: plantID)])
    }

    func rescheduleAll(plants: [Plant]) async {
        for plant in plants {
            await schedule(for: plant)
        }
        refreshBadge(plants: plants)
    }

    func refreshBadge(plants: [Plant]) {
        let overdue = plants.filter { $0.wateringStatus == .overdue || $0.wateringStatus == .dueToday }.count
        UNUserNotificationCenter.current().setBadgeCount(overdue)
    }

    private func wateringBody(for plant: Plant) -> String {
        if plant.wateringIntervalDays == 1 {
            return PlanetText.localized("A small drink today keeps \(plant.displayName) happy.")
        }
        return PlanetText.localized("About every \(plant.wateringIntervalDays) days. Check the soil first.")
    }

    private static func identifier(for id: UUID) -> String {
        "water.\(id.uuidString)"
    }
}

private final class ForegroundNotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .badge]
    }
}
