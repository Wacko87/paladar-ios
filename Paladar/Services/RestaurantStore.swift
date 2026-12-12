import Foundation
import OSLog
import SwiftData

private let storeLogger = Logger(subsystem: "es.wacko87.paladar", category: "RestaurantStore")

/// Maximum stored lengths for the free-text restaurant fields.
private enum FieldLimit {
    static let name = 120
    static let address = 250
    static let neighborhood = 100
    static let favoriteDishes = 1000
    static let notes = 3000
    static let phoneNumber = 40
    static let websiteURL = 300
}

/// Abstraction over Spotlight indexing so the store can be exercised in tests.
@MainActor
protocol RestaurantSpotlightSyncing {
    func index(_ restaurant: Restaurant)
    func remove(id: UUID)
}

/// Production Spotlight synchronization backed by `SpotlightIndexer`.
@MainActor
struct LiveSpotlightSync: RestaurantSpotlightSyncing {
    func index(_ restaurant: Restaurant) {
        SpotlightIndexer.index(restaurant)
    }

    func remove(id: UUID) {
        SpotlightIndexer.remove(id: id)
    }
}

/// Validated, trimmed input for creating or updating a restaurant.
struct RestaurantDraft: Sendable {
    var name: String
    var address: String = ""
    var neighborhood: String = ""
    var latitude: Double?
    var longitude: Double?
    var cuisine: String = CuisinePreset.spanish.rawValue
    var verdict: Verdict = .liked
    var priceRange: PriceRange = .moderate
    var favoriteDishes: String = ""
    var notes: String = ""
    var phoneNumber: String = ""
    var websiteURL: String = ""
    var photoData: Data?
    var lastVisitedAt: Date = .now
}

/// UI-friendly errors surfaced by `RestaurantStore`.
enum RestaurantStoreError: LocalizedError, Sendable {
    case emptyName
    case saveFailed(String)

    var errorDescription: String? {
        switch self {
        case .emptyName:
            "El nombre del restaurante no puede estar vacío."
        case let .saveFailed(message):
            message
        }
    }
}

/// Deep module that owns every SwiftData mutation for restaurants and visits, plus the
/// post-commit Spotlight synchronization that must never run before persistence succeeds.
@MainActor
final class RestaurantStore {
    private let modelContext: ModelContext
    private let spotlight: any RestaurantSpotlightSyncing

    init(modelContext: ModelContext, spotlight: any RestaurantSpotlightSyncing = LiveSpotlightSync()) {
        self.modelContext = modelContext
        self.spotlight = spotlight
    }

    @discardableResult
    func saveRestaurant(_ draft: RestaurantDraft, updating existing: Restaurant? = nil) throws -> Restaurant {
        let name = trimmed(draft.name, limit: FieldLimit.name)
        guard !name.isEmpty else {
            throw RestaurantStoreError.emptyName
        }

        let address = trimmed(draft.address, limit: FieldLimit.address)
        let neighborhood = trimmed(draft.neighborhood, limit: FieldLimit.neighborhood)
        let favoriteDishes = trimmed(draft.favoriteDishes, limit: FieldLimit.favoriteDishes)
        let notes = trimmed(draft.notes, limit: FieldLimit.notes)
        let phoneNumber = trimmed(draft.phoneNumber, limit: FieldLimit.phoneNumber)
        let websiteURL = trimmed(draft.websiteURL, limit: FieldLimit.websiteURL)

        let restaurant: Restaurant
        if let existing {
            existing.name = name
            existing.address = address
            existing.neighborhood = neighborhood
            existing.latitude = draft.latitude
            existing.longitude = draft.longitude
            existing.cuisine = draft.cuisine
            existing.verdict = draft.verdict
            existing.priceRange = draft.priceRange
            existing.favoriteDishes = favoriteDishes
            existing.notes = notes
            existing.phoneNumber = phoneNumber
            existing.websiteURL = websiteURL
            existing.photoData = draft.photoData
            existing.lastVisitedAt = draft.lastVisitedAt
            restaurant = existing
        } else {
            let created = Restaurant(
                name: name,
                address: address,
                neighborhood: neighborhood,
                latitude: draft.latitude,
                longitude: draft.longitude,
                cuisine: draft.cuisine,
                verdict: draft.verdict,
                priceRange: draft.priceRange,
                favoriteDishes: favoriteDishes,
                notes: notes,
                phoneNumber: phoneNumber,
                websiteURL: websiteURL,
                photoData: draft.photoData,
                lastVisitedAt: draft.lastVisitedAt
            )
            modelContext.insert(created)

            let initialVisit = VisitLog(
                date: draft.lastVisitedAt,
                verdict: draft.verdict,
                dishesOrdered: favoriteDishes,
                notes: notes,
                restaurant: created
            )
            modelContext.insert(initialVisit)

            restaurant = created
        }

        try commit("No se pudo guardar el restaurante.")
        spotlight.index(restaurant)
        return restaurant
    }

    func toggleRepeatVerdict(for restaurant: Restaurant) throws {
        restaurant.verdict = restaurant.verdict == .repeatVisit ? .liked : .repeatVisit
        try commit("No se pudo guardar el cambio de valoración.")
        spotlight.index(restaurant)
    }

    func deleteRestaurant(_ restaurant: Restaurant) throws {
        let id = restaurant.id
        modelContext.delete(restaurant)
        try commit("No se pudo eliminar el restaurante.")
        spotlight.remove(id: id)
    }

    @discardableResult
    func logVisit(
        for restaurant: Restaurant,
        date: Date,
        verdict: Verdict,
        dishesOrdered: String,
        notes: String
    ) throws -> VisitLog {
        let visit = VisitLog(
            date: date,
            verdict: verdict,
            dishesOrdered: dishesOrdered.trimmingCharacters(in: .whitespacesAndNewlines),
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            restaurant: restaurant
        )
        modelContext.insert(visit)

        restaurant.verdict = verdict
        if date > restaurant.lastVisitedAt {
            restaurant.lastVisitedAt = date
        }

        try commit("No se pudo guardar la visita.")
        spotlight.index(restaurant)
        return visit
    }

    func deleteVisit(_ visit: VisitLog, from restaurant: Restaurant) throws {
        let visitID = visit.id
        modelContext.delete(visit)

        let remaining = (restaurant.visits ?? []).filter { $0.id != visitID }
        if let latest = remaining.map(\.date).max() {
            restaurant.lastVisitedAt = latest
        }

        try commit("No se pudo eliminar la visita.")
        spotlight.index(restaurant)
    }

    // MARK: - Helpers

    private func trimmed(_ value: String, limit: Int) -> String {
        String(value.trimmingCharacters(in: .whitespacesAndNewlines).prefix(limit))
    }

    /// Persists pending changes before any Spotlight side effect runs.
    private func commit(_ failureMessage: String) throws {
        do {
            try modelContext.save()
        } catch {
            storeLogger.error("SwiftData save failed: \(error.localizedDescription, privacy: .public)")
            throw RestaurantStoreError.saveFailed(failureMessage)
        }
    }
}
