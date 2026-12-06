import Foundation

/// Codable representation of a visit log entry for JSON backup export.
struct ExportedVisitLog: Codable, Sendable {
    let id: UUID
    let date: Date
    let verdict: String
    let dishesOrdered: String
    let notes: String
}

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
    let phoneNumber: String
    let websiteURL: String
    let lastVisitedAt: Date
    let visits: [ExportedVisitLog]
}

/// Generates a JSON backup file in the temporary directory for sharing/exporting.
enum RestaurantExporter {
    @MainActor
    static func exportJSON(from restaurants: [Restaurant]) -> URL? {
        let payload = restaurants.map { restaurant in
            let exportedVisits = (restaurant.visits ?? [])
                .sorted { $0.date > $1.date }
                .map {
                    ExportedVisitLog(
                        id: $0.id,
                        date: $0.date,
                        verdict: $0.verdict.title,
                        dishesOrdered: $0.dishesOrdered,
                        notes: $0.notes
                    )
                }

            return ExportedRestaurant(
                id: restaurant.id,
                name: restaurant.name,
                address: restaurant.address,
                neighborhood: restaurant.neighborhood,
                latitude: restaurant.latitude,
                longitude: restaurant.longitude,
                cuisine: restaurant.cuisine,
                verdict: restaurant.verdict.title,
                priceRange: restaurant.priceRange.rawValue,
                favoriteDishes: restaurant.favoriteDishes,
                notes: restaurant.notes,
                phoneNumber: restaurant.phoneNumber,
                websiteURL: restaurant.websiteURL,
                lastVisitedAt: restaurant.lastVisitedAt,
                visits: exportedVisits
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
