import CoreSpotlight
import Foundation

/// Indexes saved restaurants in iOS Spotlight so users can find them from the home screen search.
enum SpotlightIndexer {
    private static let domainIdentifier = "com.paladar.restaurants"

    @MainActor
    static func index(_ restaurant: Restaurant) {
        let attributeSet = CSSearchableItemAttributeSet(contentType: .content)
        attributeSet.title = restaurant.name
        attributeSet.contentDescription = [
            restaurant.verdict.title,
            restaurant.cuisine,
            restaurant.priceRange.rawValue,
            restaurant.neighborhood.isEmpty ? restaurant.address : restaurant.neighborhood,
            restaurant.favoriteDishes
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
}
