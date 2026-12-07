import Foundation
import SwiftData
import Testing
@testable import Paladar

@Suite("Paladar Domain & Persistence Tests")
struct PaladarTests {
    @Test("Restaurant exposes typed verdict, price range, and coordinate")
    func restaurantComputedProperties() {
        let restaurant = Restaurant(
            name: "Casa Lucio",
            address: "Cava Baja 35, Madrid",
            neighborhood: "La Latina",
            latitude: 40.4126,
            longitude: -3.7095,
            cuisine: "Española",
            verdict: .repeatVisit,
            priceRange: .upscale,
            favoriteDishes: "Huevos rotos"
        )

        #expect(restaurant.verdict == .repeatVisit)
        #expect(restaurant.priceRange == .upscale)
        #expect(restaurant.coordinate?.latitude == 40.4126)
        #expect(restaurant.coordinate?.longitude == -3.7095)
    }

    @Test("RestaurantFilter filters by verdict, cuisine, price, and search text")
    func filterCombinations() {
        let r1 = Restaurant(
            name: "Ramen Kagura",
            neighborhood: "Malasaña",
            cuisine: "Japonesa",
            verdict: .repeatVisit,
            priceRange: .budget,
            favoriteDishes: "Tonkotsu ramen"
        )
        let r2 = Restaurant(
            name: "Osteria Bella",
            neighborhood: "Chamberí",
            cuisine: "Italiana",
            verdict: .liked,
            priceRange: .moderate,
            favoriteDishes: "Carbonara"
        )
        let r3 = Restaurant(
            name: "Burger Lab",
            neighborhood: "Centro",
            cuisine: "Hamburguesas",
            verdict: .disliked,
            priceRange: .budget,
            favoriteDishes: "Smash burger"
        )

        let all = [r1, r2, r3]

        var verdictFilter = RestaurantFilter(selectedVerdict: .repeatVisit)
        #expect(verdictFilter.apply(to: all).map(\.name) == ["Ramen Kagura"])

        verdictFilter.selectedVerdict = nil
        verdictFilter.searchText = "tonkotsu"
        #expect(verdictFilter.apply(to: all).map(\.name) == ["Ramen Kagura"])

        let priceFilter = RestaurantFilter(selectedPriceRange: .budget, sortOrder: .alphabetical)
        #expect(priceFilter.apply(to: all).map(\.name) == ["Burger Lab", "Ramen Kagura"])
    }

    @Test("RestaurantFilter sorts by best verdict priority")
    func sortByVerdict() {
        let now = Date.now
        let disliked = Restaurant(name: "Sitio C", verdict: .disliked, lastVisitedAt: now)
        let liked = Restaurant(name: "Sitio B", verdict: .liked, lastVisitedAt: now.addingTimeInterval(-100))
        let repeatPlace = Restaurant(name: "Sitio A", verdict: .repeatVisit, lastVisitedAt: now.addingTimeInterval(-200))

        let filter = RestaurantFilter(sortOrder: .bestVerdict)
        let sorted = filter.apply(to: [disliked, liked, repeatPlace])

        #expect(sorted.map(\.name) == ["Sitio A", "Sitio B", "Sitio C"])
    }

    @Test("SwiftData in-memory container persists restaurant and visit logs")
    @MainActor
    func swiftDataPersistenceAndCascadeDelete() throws {
        let schema = Schema([Restaurant.self, VisitLog.self])
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [config])
        let context = container.mainContext

        let restaurant = Restaurant(name: "La Taberna", verdict: .repeatVisit)
        let visit = VisitLog(verdict: .repeatVisit, dishesOrdered: "Croquetas", restaurant: restaurant)

        context.insert(restaurant)
        context.insert(visit)
        try context.save()

        let fetchedRestaurants = try context.fetch(FetchDescriptor<Restaurant>())
        #expect(fetchedRestaurants.count == 1)
        let saved = try #require(fetchedRestaurants.first)
        #expect(saved.visits?.count == 1)

        context.delete(saved)
        try context.save()

        let remainingVisits = try context.fetch(FetchDescriptor<VisitLog>())
        #expect(remainingVisits.isEmpty)
    }

    @Test("ImageProcessor handles nil, invalid, and oversized data safely")
    @MainActor
    func imageProcessorHandlesInvalidData() {
        #expect(ImageProcessor.swiftUIImage(from: nil) == nil)
        #expect(ImageProcessor.thumbnailImage(from: nil) == nil)
        #expect(ImageProcessor.compressJPEG(Data()) == nil)

        let invalidData = Data("not-an-image".utf8)
        #expect(ImageProcessor.swiftUIImage(from: invalidData) == nil)
        #expect(ImageProcessor.thumbnailImage(from: invalidData) == nil)
        #expect(ImageProcessor.compressJPEG(invalidData) == nil)

        let oversizedData = Data(count: ImageProcessor.maxInputByteSize + 1)
        #expect(ImageProcessor.compressJPEG(oversizedData) == nil)
    }

    @Test("Restaurant.safeWebsiteURL enforces HTTPS and rejects unsafe schemes")
    func safeWebsiteURLValidation() {
        let httpsPlace = Restaurant(name: "A", websiteURL: "https://paladar.app")
        #expect(httpsPlace.safeWebsiteURL?.absoluteString == "https://paladar.app")

        let httpPlace = Restaurant(name: "B", websiteURL: "http://example.com")
        #expect(httpPlace.safeWebsiteURL?.absoluteString == "https://example.com")

        let jsPlace = Restaurant(name: "C", websiteURL: "javascript:alert(1)")
        #expect(jsPlace.safeWebsiteURL == nil)

        let filePlace = Restaurant(name: "D", websiteURL: "file:///etc/passwd")
        #expect(filePlace.safeWebsiteURL == nil)

        let noHost = Restaurant(name: "E", websiteURL: "https:///path")
        #expect(noHost.safeWebsiteURL == nil)

        let embeddedCreds = Restaurant(name: "F", websiteURL: "https://user:pass@paladar.app")
        #expect(embeddedCreds.safeWebsiteURL == nil)

        let noDotHost = Restaurant(name: "G", websiteURL: "https://intranet")
        #expect(noDotHost.safeWebsiteURL == nil)
    }

    @Test("Restaurant.safePhoneURL validates E.164 bounds and rejects malformed inputs")
    func safePhoneURLValidation() {
        let valid = Restaurant(name: "A", phoneNumber: "+34 913 65 42 52")
        #expect(valid.safePhoneURL?.absoluteString == "tel:+34913654252")

        let midPlus = Restaurant(name: "B", phoneNumber: "123+456+789")
        #expect(midPlus.safePhoneURL?.absoluteString == "tel:123456789")

        let tooLong = Restaurant(name: "C", phoneNumber: "+123456789012345678")
        #expect(tooLong.safePhoneURL == nil)

        let tooShort = Restaurant(name: "D", phoneNumber: "123")
        #expect(tooShort.safePhoneURL == nil)

        let empty = Restaurant(name: "E", phoneNumber: "")
        #expect(empty.safePhoneURL == nil)
    }

    @Test("RestaurantExporter writes protected backup and cleans up tmp file")
    @MainActor
    func exporterGeneratesValidJSON() throws {
        let sample = Restaurant(name: "La Tasca", cuisine: "Española", verdict: .repeatVisit, phoneNumber: "+34 600 111 222")
        let visit = VisitLog(verdict: .repeatVisit, dishesOrdered: "Tortilla", restaurant: sample)
        sample.visits = [visit]

        let url = try #require(RestaurantExporter.exportJSON(from: [sample]))
        #expect(FileManager.default.fileExists(atPath: url.path))
        let data = try Data(contentsOf: url)
        #expect(!data.isEmpty)
        let text = String(data: data, encoding: .utf8) ?? ""
        #expect(text.contains("La Tasca"))
        #expect(text.contains("+34 600 111 222"))
        #expect(text.contains("Tortilla"))

        RestaurantExporter.cleanupBackupFile()
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test("SpotlightIndexer respects user privacy preference toggle")
    @MainActor
    func spotlightPrivacyToggle() {
        let original = SpotlightIndexer.isEnabled
        defer { SpotlightIndexer.setEnabled(original) }

        SpotlightIndexer.setEnabled(false)
        #expect(SpotlightIndexer.isEnabled == false)

        SpotlightIndexer.setEnabled(true)
        #expect(SpotlightIndexer.isEnabled == true)
    }
}
