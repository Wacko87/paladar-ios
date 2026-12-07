import CoreSpotlight
import Foundation

/// Indexes saved restaurants in iOS Spotlight so users can find them from the home screen search.
enum SpotlightIndexer {
    private static let domainIdentifier = "com.paladar.restaurants"
    static let preferenceKey = "paladar.spotlightIndexingEnabled"

    static var isEnabled: Bool {
        if UserDefaults.standard.object(forKey: preferenceKey) == nil {
            return true
        }
        return UserDefaults.standard.bool(forKey: preferenceKey)
    }

    @MainActor
    static func setEnabled(_ enabled: Bool, restaurants: [Restaurant] = []) {
        UserDefaults.standard.set(enabled, forKey: preferenceKey)
        if enabled {
            for restaurant in restaurants {
                index(restaurant)
            }
        } else {
            removeAll()
        }
    }

    @MainActor
    static func index(_ restaurant: Restaurant) {
        guard isEnabled else { return }

        let attributeSet = CSSearchableItemAttributeSet(contentType: .content)
        attributeSet.title = restaurant.name
        attributeSet.contentDescription = [
            restaurant.verdict.title,
            restaurant.cuisine,
            restaurant.priceRange.rawValue,
            restaurant.neighborhood
        ]
        .filter { !$0.isEmpty }
        .joined(separator: " • ")

        let item = CSSearchableItem(
            uniqueIdentifier: restaurant.id.uuidString,
            domainIdentifier: domainIdentifier,
            attributeSet: attributeSet
        )
        CSSearchableIndex.default().indexSearchableItems([item])
    }

    static func remove(id: UUID) {
        CSSearchableIndex.default().deleteSearchableItems(withIdentifiers: [id.uuidString])
    }

    static func removeAll() {
        CSSearchableIndex.default().deleteSearchableItems(withDomainIdentifiers: [domainIdentifier])
    }
}
