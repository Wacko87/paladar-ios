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
}
