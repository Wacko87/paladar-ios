import Foundation

/// Codable representation of a restaurant for JSON backup export.
struct ExportedRestaurant: Codable, Sendable {
    let id: UUID
    let name: String
    let address: String
    let neighborhood: String
    let latitude: Double?
    let longitude: Double?
    let cuisine: String
    let verdict: String
    let priceRange: String
    let favoriteDishes: String
    let notes: String
    let websiteURL: String
    let lastVisitedAt: Date
}

/// Generates a JSON backup file in the temporary directory for sharing/exporting.
enum RestaurantExporter {
    @MainActor
    static func exportJSON(from restaurants: [Restaurant]) -> URL? {
        let payload = restaurants.map {
            ExportedRestaurant(
                id: $0.id,
                name: $0.name,
                address: $0.address,
                neighborhood: $0.neighborhood,
                latitude: $0.latitude,
                longitude: $0.longitude,
                cuisine: $0.cuisine,
                verdict: $0.verdict.title,
                priceRange: $0.priceRange.rawValue,
                favoriteDishes: $0.favoriteDishes,
                notes: $0.notes,
                websiteURL: $0.websiteURL,
                lastVisitedAt: $0.lastVisitedAt
            )
        }

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601

        guard let data = try? encoder.encode(payload) else { return nil }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("paladar-backup.json")
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }
}
