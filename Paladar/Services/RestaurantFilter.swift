import Foundation

/// Sorting options for the restaurant list.
enum RestaurantSortOrder: String, CaseIterable, Identifiable, Sendable {
    case recentVisit = "recent"
    case bestVerdict = "verdict"
    case alphabetical = "alphabetical"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .recentVisit: "Última visita"
        case .bestVerdict: "Valoración"
        case .alphabetical: "Nombre (A-Z)"
        }
    }
}

/// Pure, testable filter & sort criteria for restaurants.
struct RestaurantFilter: Sendable, Equatable {
    var searchText: String = ""
    var selectedVerdict: Verdict?
    var selectedCuisine: String?
    var selectedPriceRange: PriceRange?
    var sortOrder: RestaurantSortOrder = .recentVisit

    var hasActiveFilters: Bool {
        selectedVerdict != nil || selectedCuisine != nil || selectedPriceRange != nil
    }

    mutating func resetFilters() {
        selectedVerdict = nil
        selectedCuisine = nil
        selectedPriceRange = nil
    }

    func apply(to restaurants: [Restaurant]) -> [Restaurant] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)

        let filtered = restaurants.filter { restaurant in
            if let selectedVerdict, restaurant.verdict != selectedVerdict {
                return false
            }
            if let selectedCuisine, restaurant.cuisine != selectedCuisine {
                return false
            }
            if let selectedPriceRange, restaurant.priceRange != selectedPriceRange {
                return false
            }
            if !query.isEmpty {
                let matchesName = restaurant.name.localizedStandardContains(query)
                let matchesAddress = restaurant.address.localizedStandardContains(query)
                let matchesNeighborhood = restaurant.neighborhood.localizedStandardContains(query)
                let matchesCuisine = restaurant.cuisine.localizedStandardContains(query)
                let matchesDishes = restaurant.favoriteDishes.localizedStandardContains(query)
                let matchesNotes = restaurant.notes.localizedStandardContains(query)
                return matchesName || matchesAddress || matchesNeighborhood || matchesCuisine || matchesDishes || matchesNotes
            }
            return true
        }

        return filtered.sorted { lhs, rhs in
            switch sortOrder {
            case .recentVisit:
                return lhs.lastVisitedAt > rhs.lastVisitedAt
            case .bestVerdict:
                if lhs.verdict.sortPriority != rhs.verdict.sortPriority {
                    return lhs.verdict.sortPriority < rhs.verdict.sortPriority
                }
                return lhs.lastVisitedAt > rhs.lastVisitedAt
            case .alphabetical:
                return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
            }
        }
    }

    /// Returns filtered restaurants that have valid map coordinates.
    func mappable(from restaurants: [Restaurant]) -> [Restaurant] {
        apply(to: restaurants).filter { $0.coordinate != nil }
    }

    /// Returns sorted distinct cuisine names present in the given restaurants.
    static func availableCuisines(from restaurants: [Restaurant]) -> [String] {
        Array(Set(restaurants.map(\.cuisine))).sorted()
    }
}

/// Shared observable catalog that unifies List & Map filtering and memoizes derived results.
@MainActor
@Observable
final class RestaurantCatalog {
    var filter = RestaurantFilter()

    private struct RestaurantSignature: Equatable {
        let id: UUID
        let name: String
        let address: String
        let neighborhood: String
        let cuisine: String
        let verdict: Verdict
        let priceRange: PriceRange
        let favoriteDishes: String
        let notes: String
        let latitude: Double?
        let longitude: Double?
        let lastVisitedAt: Date

        init(_ restaurant: Restaurant) {
            self.id = restaurant.id
            self.name = restaurant.name
            self.address = restaurant.address
            self.neighborhood = restaurant.neighborhood
            self.cuisine = restaurant.cuisine
            self.verdict = restaurant.verdict
            self.priceRange = restaurant.priceRange
            self.favoriteDishes = restaurant.favoriteDishes
            self.notes = restaurant.notes
            self.latitude = restaurant.latitude
            self.longitude = restaurant.longitude
            self.lastVisitedAt = restaurant.lastVisitedAt
        }
    }

    @ObservationIgnored private var cachedSignatures: [RestaurantSignature] = []
    @ObservationIgnored private var cachedFilter: RestaurantFilter?
    @ObservationIgnored private var cachedFiltered: [Restaurant] = []
    @ObservationIgnored private var cachedMappable: [Restaurant] = []
    @ObservationIgnored private var cachedCuisines: [String] = []
    @ObservationIgnored private var hasCache = false

    func filtered(from restaurants: [Restaurant]) -> [Restaurant] {
        refreshCacheIfNeeded(for: restaurants)
        return cachedFiltered
    }

    func mappable(from restaurants: [Restaurant]) -> [Restaurant] {
        refreshCacheIfNeeded(for: restaurants)
        return cachedMappable
    }

    func availableCuisines(from restaurants: [Restaurant]) -> [String] {
        refreshCacheIfNeeded(for: restaurants)
        return cachedCuisines
    }

    private func refreshCacheIfNeeded(for restaurants: [Restaurant]) {
        let signatures = restaurants.map(RestaurantSignature.init)
        if hasCache, cachedFilter == filter, cachedSignatures == signatures {
            return
        }

        let filteredList = filter.apply(to: restaurants)
        cachedSignatures = signatures
        cachedFilter = filter
        cachedFiltered = filteredList
        cachedMappable = filteredList.filter { $0.coordinate != nil }
        cachedCuisines = RestaurantFilter.availableCuisines(from: restaurants)
        hasCache = true
    }
}
