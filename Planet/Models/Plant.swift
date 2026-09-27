import Foundation

enum WateringStatus: Equatable {
    case overdue
    case dueToday
    case upcoming
}

struct Plant: Identifiable, Hashable, Codable {
    var id: UUID
    var userId: UUID?
    var nickname: String
    var commonName: String
    var scientificName: String
    var wateringIntervalDays: Int
    var lastWateredAt: Date?
    var nextWateringAt: Date
    var light: String
    var humidity: String
    var temperatureRangeC: String
    var fertilizer: String
    var toxicToPets: Bool
    var careTips: [String]
    var commonProblems: [String]
    var createdAt: Date
    var confidence: Double
    var isHouseplant: Bool
    var lightLevelRaw: String?
    var humidityLevelRaw: String?
    var photoPath: String?

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case nickname
        case commonName = "common_name"
        case scientificName = "scientific_name"
        case wateringIntervalDays = "watering_interval_days"
        case lastWateredAt = "last_watered_at"
        case nextWateringAt = "next_watering_at"
        case light
        case humidity
        case temperatureRangeC = "temperature_range_c"
        case fertilizer
        case toxicToPets = "toxic_to_pets"
        case careTips = "care_tips"
        case commonProblems = "common_problems"
        case createdAt = "created_at"
        case confidence
        case isHouseplant = "is_houseplant"
        case lightLevelRaw = "light_level"
        case humidityLevelRaw = "humidity_level"
        case photoPath = "photo_path"
    }

    init(
        id: UUID = UUID(),
        userId: UUID? = nil,
        nickname: String,
        identification: PlantIdentification,
        lastWateredAt: Date = Date(),
        createdAt: Date = Date(),
        photoPath: String? = nil
    ) {
        self.id = id
        self.userId = userId
        self.nickname = nickname
        self.commonName = identification.commonName
        self.scientificName = identification.scientificName
        self.wateringIntervalDays = max(1, identification.wateringIntervalDays)
        self.lastWateredAt = lastWateredAt
        self.nextWateringAt = Plant.nextWateringDate(from: lastWateredAt, intervalDays: max(1, identification.wateringIntervalDays))
        self.light = identification.light
        self.humidity = identification.humidity
        self.temperatureRangeC = identification.temperatureRangeC
        self.fertilizer = identification.fertilizer
        self.toxicToPets = identification.toxicToPets
        self.careTips = identification.careTips
        self.commonProblems = identification.commonProblems
        self.createdAt = createdAt
        self.confidence = identification.confidence
        self.isHouseplant = identification.isHouseplant
        self.lightLevelRaw = identification.lightLevel.rawValue
        self.humidityLevelRaw = identification.humidityLevel.rawValue
        self.photoPath = photoPath
    }

    var displayName: String {
        let nick = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        if !nick.isEmpty { return nick }
        let common = commonName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !common.isEmpty { return common }
        return PlanetText.localized("Unnamed plant")
    }

    var wateringStatus: WateringStatus {
        let calendar = Calendar.current
        let startToday = calendar.startOfDay(for: Date())
        let startDue = calendar.startOfDay(for: nextWateringAt)
        if startDue < startToday { return .overdue }
        if startDue == startToday { return .dueToday }
        return .upcoming
    }

    var daysUntilWatering: Int {
        let calendar = Calendar.current
        return calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: Date()),
            to: calendar.startOfDay(for: nextWateringAt)
        ).day ?? 0
    }

    var lightLevel: LightLevel {
        LightLevel.parse(lightLevelRaw) ?? LightLevel.inferred(from: light)
    }

    var humidityLevel: HumidityLevel {
        HumidityLevel.parse(humidityLevelRaw) ?? HumidityLevel.inferred(from: humidity)
    }

    var wateringAccessibility: String.LocalizationValue {
        switch wateringStatus {
        case .overdue: return "Overdue"
        case .dueToday: return "Due today"
        case .upcoming:
            if daysUntilWatering <= 1 { return "Tomorrow" }
            return "In \(daysUntilWatering) days"
        }
    }

    var wateringCaption: String {
        PlanetText.localized(wateringAccessibility)
    }

    mutating func markWatered(now: Date = Date()) {
        lastWateredAt = now
        nextWateringAt = Plant.nextWateringDate(from: now, intervalDays: wateringIntervalDays)
    }

    static func nextWateringDate(from date: Date, intervalDays: Int) -> Date {
        let calendar = Calendar.current
        let future = calendar.date(byAdding: .day, value: max(1, intervalDays), to: date) ?? date
        return calendar.date(bySettingHour: 9, minute: 0, second: 0, of: future) ?? future
    }
}

extension Plant {
    static func preview(_ nickname: String, daysUntilWater: Int, interval: Int = 7, toxicToPets: Bool = true) -> Plant {
        var info = PlantIdentification.unidentified
        info.identified = true
        info.commonName = nickname
        info.scientificName = "Monstera deliciosa"
        info.confidence = 0.92
        info.isHouseplant = true
        info.wateringIntervalDays = interval
        info.light = "Bright indirect light"
        info.humidity = "Medium to high"
        info.temperatureRangeC = "18–27 °C"
        info.fertilizer = "Monthly in spring and summer"
        info.toxicToPets = toxicToPets
        info.lightLevel = nickname == "Snake plant" ? .fullSun : .brightIndirect
        info.humidityLevel = nickname == "Snake plant" ? .low : .high
        info.careTips = ["Let the top inch of soil dry before watering.", "Wipe dust from the leaves."]
        info.commonProblems = ["Yellow leaves often mean overwatering."]
        var plant = Plant(nickname: nickname, identification: info)
        plant.nextWateringAt = Calendar.current.date(byAdding: .day, value: daysUntilWater, to: Date()) ?? Date()
        return plant
    }
}
