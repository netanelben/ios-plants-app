import Foundation

enum LightLevel: String, Codable, CaseIterable {
    case fullSun
    case brightIndirect
    case low

    var symbol: String {
        switch self {
        case .fullSun: return "sun.max.fill"
        case .brightIndirect: return "cloud.sun.fill"
        case .low: return "moon.fill"
        }
    }

    var accessibilityKey: String.LocalizationValue {
        switch self {
        case .fullSun: return "Full sun"
        case .brightIndirect: return "Bright indirect light"
        case .low: return "Low light"
        }
    }

    static func parse(_ raw: String?) -> LightLevel? {
        let value = normalized(raw)
        guard !value.isEmpty else { return nil }
        if ["fullsun", "full", "direct", "high"].contains(value) { return .fullSun }
        if ["brightindirect", "indirect", "medium", "bright"].contains(value) { return .brightIndirect }
        if ["low", "shade", "dim"].contains(value) { return .low }
        return inferred(from: raw ?? "")
    }

    static func inferred(from text: String) -> LightLevel {
        let value = text.lowercased()
        if value.contains("low") || value.contains("shade") || value.contains("dim") || value.contains("north") {
            return .low
        }
        if value.contains("full") || value.contains("direct") {
            return .fullSun
        }
        return .brightIndirect
    }

    private static func normalized(_ raw: String?) -> String {
        (raw ?? "")
            .lowercased()
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: "_", with: "")
    }
}

enum HumidityLevel: String, Codable, CaseIterable {
    case low
    case medium
    case high

    var symbol: String {
        switch self {
        case .low: return "drop"
        case .medium: return "drop.fill"
        case .high: return "humidity"
        }
    }

    var accessibilityKey: String.LocalizationValue {
        switch self {
        case .low: return "Low humidity"
        case .medium: return "Medium humidity"
        case .high: return "High humidity"
        }
    }

    static func parse(_ raw: String?) -> HumidityLevel? {
        let value = (raw ?? "").lowercased()
        guard !value.isEmpty else { return nil }
        if value.contains("high") || value.contains("humid") || value.contains("moist") { return .high }
        if value.contains("low") || value.contains("dry") || value.contains("arid") { return .low }
        if value.contains("medium") || value.contains("average") || value.contains("moderate") { return .medium }
        return inferred(from: raw ?? "")
    }

    static func inferred(from text: String) -> HumidityLevel {
        parse(text) ?? .medium
    }
}
