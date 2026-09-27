import Foundation

struct PlantIdentification: Codable, Equatable {
    var identified: Bool
    var commonName: String
    var scientificName: String
    var confidence: Double
    var isHouseplant: Bool
    var wateringIntervalDays: Int
    var light: String
    var humidity: String
    var temperatureRangeC: String
    var fertilizer: String
    var toxicToPets: Bool
    var lightLevel: LightLevel
    var humidityLevel: HumidityLevel
    var careTips: [String]
    var commonProblems: [String]

    enum CodingKeys: String, CodingKey {
        case identified, commonName, scientificName, confidence, isHouseplant
        case wateringIntervalDays, light, humidity, temperatureRangeC, fertilizer, toxicToPets
        case lightLevel, humidityLevel, careTips, commonProblems
    }

    init(
        identified: Bool,
        commonName: String,
        scientificName: String,
        confidence: Double,
        isHouseplant: Bool,
        wateringIntervalDays: Int,
        light: String,
        humidity: String,
        temperatureRangeC: String,
        fertilizer: String,
        toxicToPets: Bool,
        lightLevel: LightLevel = .brightIndirect,
        humidityLevel: HumidityLevel = .medium,
        careTips: [String],
        commonProblems: [String]
    ) {
        self.identified = identified
        self.commonName = commonName
        self.scientificName = scientificName
        self.confidence = confidence
        self.isHouseplant = isHouseplant
        self.wateringIntervalDays = wateringIntervalDays
        self.light = light
        self.humidity = humidity
        self.temperatureRangeC = temperatureRangeC
        self.fertilizer = fertilizer
        self.toxicToPets = toxicToPets
        self.lightLevel = lightLevel
        self.humidityLevel = humidityLevel
        self.careTips = careTips
        self.commonProblems = commonProblems
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        identified = try container.decodeIfPresent(Bool.self, forKey: .identified) ?? false
        commonName = try container.decodeIfPresent(String.self, forKey: .commonName) ?? ""
        scientificName = try container.decodeIfPresent(String.self, forKey: .scientificName) ?? ""
        confidence = try container.decodeIfPresent(Double.self, forKey: .confidence) ?? 0
        isHouseplant = try container.decodeIfPresent(Bool.self, forKey: .isHouseplant) ?? true
        wateringIntervalDays = try container.decodeIfPresent(Int.self, forKey: .wateringIntervalDays) ?? 7
        light = try container.decodeIfPresent(String.self, forKey: .light) ?? ""
        humidity = try container.decodeIfPresent(String.self, forKey: .humidity) ?? ""
        temperatureRangeC = try container.decodeIfPresent(String.self, forKey: .temperatureRangeC) ?? ""
        fertilizer = try container.decodeIfPresent(String.self, forKey: .fertilizer) ?? ""
        toxicToPets = try container.decodeIfPresent(Bool.self, forKey: .toxicToPets) ?? false
        let lightLevelRaw = try container.decodeIfPresent(String.self, forKey: .lightLevel)
        let humidityLevelRaw = try container.decodeIfPresent(String.self, forKey: .humidityLevel)
        lightLevel = LightLevel.parse(lightLevelRaw) ?? LightLevel.inferred(from: light)
        humidityLevel = HumidityLevel.parse(humidityLevelRaw) ?? HumidityLevel.inferred(from: humidity)
        careTips = try container.decodeIfPresent([String].self, forKey: .careTips) ?? []
        commonProblems = try container.decodeIfPresent([String].self, forKey: .commonProblems) ?? []
    }

    static let unidentified = PlantIdentification(
        identified: false,
        commonName: "",
        scientificName: "",
        confidence: 0,
        isHouseplant: true,
        wateringIntervalDays: 7,
        light: "Bright indirect light",
        humidity: "Average indoor humidity",
        temperatureRangeC: "18–24 °C",
        fertilizer: "Monthly in the growing season",
        toxicToPets: false,
        lightLevel: .brightIndirect,
        humidityLevel: .medium,
        careTips: [],
        commonProblems: []
    )
}

enum GeminiError: LocalizedError {
    case missingAPIKey
    case invalidResponse
    case httpStatus(Int)
    case decoding

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return PlanetText.localized("Add your Gemini API key in Config/Secrets.xcconfig, then rebuild.")
        case .invalidResponse:
            return PlanetText.localized("Gemini sent something we could not read. Try another photo.")
        case .httpStatus(let code):
            return PlanetText.localized("Gemini request failed (\(code)). Check your API key and try again.")
        case .decoding:
            return PlanetText.localized("The care sheet came back in an unexpected shape. Try another photo.")
        }
    }
}

struct GeminiPlantService: Sendable {
    var apiKey: String
    var model: String
    var session: URLSession

    init(
        apiKey: String = GeminiPlantService.configuredAPIKey(),
        model: String = GeminiPlantService.configuredModel(),
        session: URLSession = .shared
    ) {
        self.apiKey = apiKey
        self.model = model
        self.session = session
    }

    func identify(imageJPEG: Data, languageCode: String = LanguageStore.storedLanguage.rawValue) async throws -> PlantIdentification {
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty, trimmedKey != "your_google_ai_studio_key_here" else {
            throw GeminiError.missingAPIKey
        }

        var components = URLComponents(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent")
        components?.queryItems = [URLQueryItem(name: "key", value: trimmedKey)]
        guard let url = components?.url else { throw GeminiError.invalidResponse }

        let body = GeminiRequest(
            contents: [
                GeminiContent(parts: [
                    GeminiPart(text: Self.prompt(languageCode: languageCode), inlineData: nil),
                    GeminiPart(
                        text: nil,
                        inlineData: GeminiInlineData(mimeType: "image/jpeg", data: imageJPEG.base64EncodedString())
                    )
                ])
            ],
            generationConfig: GeminiGenerationConfig(temperature: 0.2, responseMimeType: "application/json")
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(trimmedKey, forHTTPHeaderField: "x-goog-api-key")
        request.httpBody = try JSONEncoder().encode(body)
        request.timeoutInterval = 60

        let (data, response) = try await session.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else {
            throw GeminiError.httpStatus(status)
        }

        let decoded = try JSONDecoder().decode(GeminiAPIResponse.self, from: data)
        guard let text = decoded.text else { throw GeminiError.invalidResponse }
        return try Self.parseIdentification(from: text)
    }

    static func parseIdentification(from raw: String) throws -> PlantIdentification {
        let json = extractJSON(raw)
        guard let data = json.data(using: .utf8) else { throw GeminiError.decoding }
        do {
            var result = try JSONDecoder().decode(PlantIdentification.self, from: data)
            if result.wateringIntervalDays < 1 { result.wateringIntervalDays = 7 }
            result.confidence = min(max(result.confidence, 0), 1)
            return result
        } catch {
            throw GeminiError.decoding
        }
    }

    static func configuredAPIKey() -> String {
        Bundle.main.object(forInfoDictionaryKey: "GEMINI_API_KEY") as? String ?? ""
    }

    static func configuredModel() -> String {
        let value = Bundle.main.object(forInfoDictionaryKey: "GEMINI_MODEL") as? String ?? ""
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "gemini-3.6-flash" : trimmed
    }

    private static func extractJSON(_ text: String) -> String {
        var trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix("```") {
            trimmed = trimmed.replacingOccurrences(of: "```json", with: "```")
            if let firstNewline = trimmed.firstIndex(of: "\n") {
                trimmed.removeSubrange(trimmed.startIndex...firstNewline)
            }
            if let fence = trimmed.range(of: "```", options: .backwards) {
                trimmed.removeSubrange(fence.lowerBound..<trimmed.endIndex)
            }
            trimmed = trimmed.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return trimmed
    }

    private static func prompt(languageCode: String) -> String {
        let languageName = languageCode.hasPrefix("he") ? "Hebrew" : "English"
        return """
        You are a houseplant specialist. Identify the plant in this photo and return care advice for keeping it indoors.

        Write commonName, light, humidity, fertilizer, careTips, and commonProblems in \(languageName).
        Keep JSON keys in English. Keep scientificName in Latin.

        Return JSON only, with this exact shape:
        {
          "identified": boolean,
          "commonName": string,
          "scientificName": string,
          "confidence": number,
          "isHouseplant": boolean,
          "wateringIntervalDays": integer,
          "light": string,
          "humidity": string,
          "temperatureRangeC": string,
          "fertilizer": string,
          "toxicToPets": boolean,
          "lightLevel": "fullSun" | "brightIndirect" | "low",
          "humidityLevel": "low" | "medium" | "high",
          "careTips": [string],
          "commonProblems": [string]
        }

        confidence is between 0 and 1. wateringIntervalDays is a typical indoor watering interval in days (usually 5 to 14).
        lightLevel: fullSun = several hours of direct sun; brightIndirect = bright room without harsh midday sun; low = north window or far from windows.
        humidityLevel: typical indoor need for this species.
        If you cannot identify the plant, set identified to false, use empty strings for names, 0 for confidence, 7 for wateringIntervalDays, false for booleans, brightIndirect/medium for levels, and empty arrays. Do not invent a species if you are unsure.
        """
    }
}

private struct GeminiRequest: Encodable {
    let contents: [GeminiContent]
    let generationConfig: GeminiGenerationConfig
}

private struct GeminiContent: Encodable {
    let parts: [GeminiPart]
}

private struct GeminiPart: Encodable {
    let text: String?
    let inlineData: GeminiInlineData?

    enum CodingKeys: String, CodingKey {
        case text
        case inlineData = "inline_data"
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        if let text {
            try container.encode(text, forKey: .text)
        }
        if let inlineData {
            try container.encode(inlineData, forKey: .inlineData)
        }
    }
}

private struct GeminiInlineData: Encodable {
    let mimeType: String
    let data: String

    enum CodingKeys: String, CodingKey {
        case mimeType = "mime_type"
        case data
    }
}

private struct GeminiGenerationConfig: Encodable {
    let temperature: Double
    let responseMimeType: String
}

private struct GeminiAPIResponse: Decodable {
    let candidates: [GeminiCandidate]?

    var text: String? {
        candidates?.first?.content.parts.compactMap(\.text).first
    }
}

private struct GeminiCandidate: Decodable {
    let content: GeminiResponseContent
}

private struct GeminiResponseContent: Decodable {
    let parts: [GeminiResponsePart]
}

private struct GeminiResponsePart: Decodable {
    let text: String?
}
