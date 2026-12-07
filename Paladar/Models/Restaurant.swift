import Foundation
import CoreLocation
import SwiftData
import SwiftUI

/// Overall dining verdict indicating whether the user wants to return.
enum Verdict: String, Codable, CaseIterable, Sendable, Identifiable {
    case repeatVisit = "repeat"
    case wantToTry = "want_to_try"
    case liked = "liked"
    case disliked = "disliked"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .repeatVisit: "Repetiría"
        case .wantToTry: "Por probar"
        case .liked: "Me gustó"
        case .disliked: "No me gustó"
        }
    }

    var systemImage: String {
        switch self {
        case .repeatVisit: "heart.fill"
        case .wantToTry: "bookmark.fill"
        case .liked: "hand.thumbsup.fill"
        case .disliked: "hand.thumbsdown.fill"
        }
    }

    var tintColor: Color {
        switch self {
        case .repeatVisit: .green
        case .wantToTry: Color(red: 0.898, green: 0.663, blue: 0.235)
        case .liked: .blue
        case .disliked: .red
        }
    }

    var walletGradientColors: [Color] {
        switch self {
        case .repeatVisit:
            [Color(red: 0.082, green: 0.502, blue: 0.239), Color(red: 0.086, green: 0.396, blue: 0.204)]
        case .wantToTry:
            [Color(red: 0.706, green: 0.325, blue: 0.035), Color(red: 0.573, green: 0.251, blue: 0.055)]
        case .liked:
            [Color(red: 0.114, green: 0.306, blue: 0.847), Color(red: 0.118, green: 0.251, blue: 0.686)]
        case .disliked:
            [Color(red: 0.247, green: 0.247, blue: 0.275), Color(red: 0.153, green: 0.153, blue: 0.165)]
        }
    }

    var sortPriority: Int {
        switch self {
        case .repeatVisit: 0
        case .wantToTry: 1
        case .liked: 2
        case .disliked: 3
        }
    }
}

/// Approximate price tier for a restaurant.
enum PriceRange: String, Codable, CaseIterable, Sendable, Identifiable {
    case budget = "€"
    case moderate = "€€"
    case upscale = "€€€"
    case fineDining = "€€€€"

    var id: String { rawValue }

    var description: String {
        switch self {
        case .budget: "Económico"
        case .moderate: "Moderado"
        case .upscale: "Alto"
        case .fineDining: "Alta cocina"
        }
    }
}

/// Common cuisine presets to speed up tagging.
enum CuisinePreset: String, CaseIterable, Identifiable {
    case spanish = "Española"
    case tapas = "Tapas"
    case italian = "Italiana"
    case japanese = "Japonesa"
    case mexican = "Mexicana"
    case burgers = "Hamburguesas"
    case seafood = "Marisco"
    case asian = "Asiática"
    case brunch = "Brunch"
    case bakery = "Cafetería"
    case other = "Otra"

    var id: String { rawValue }
}

/// Persistent restaurant record compatible with SwiftData + CloudKit.
@Model
final class Restaurant {
    var id: UUID = UUID()
    var name: String = ""
    var address: String = ""
    var neighborhood: String = ""
    var latitude: Double?
    var longitude: Double?
    var cuisine: String = CuisinePreset.spanish.rawValue
    var verdictRaw: String = Verdict.liked.rawValue
    var priceRangeRaw: String = PriceRange.moderate.rawValue
    var favoriteDishes: String = ""
    var notes: String = ""
    var phoneNumber: String = ""
    var websiteURL: String = ""
    var createdAt: Date = Date.now
    var lastVisitedAt: Date = Date.now

    @Attribute(.externalStorage)
    var photoData: Data?

    @Relationship(deleteRule: .cascade, inverse: \VisitLog.restaurant)
    var visits: [VisitLog]? = []

    var verdict: Verdict {
        get { Verdict(rawValue: verdictRaw) ?? .liked }
        set { verdictRaw = newValue.rawValue }
    }

    var priceRange: PriceRange {
        get { PriceRange(rawValue: priceRangeRaw) ?? .moderate }
        set { priceRangeRaw = newValue.rawValue }
    }

    var coordinate: CLLocationCoordinate2D? {
        guard let latitude, let longitude else { return nil }
        return CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    /// Returns a validated HTTPS URL (upgrading HTTP to HTTPS) and rejects unsafe schemes, empty hosts, or embedded credentials.
    var safeWebsiteURL: URL? {
        let trimmed = websiteURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard var components = URLComponents(string: trimmed),
              let scheme = components.scheme?.lowercased(),
              scheme == "https" || scheme == "http",
              let host = components.host,
              !host.isEmpty,
              host.contains("."),
              components.user == nil,
              components.password == nil else {
            return nil
        }
        if scheme == "http" {
            components.scheme = "https"
        }
        return components.url
    }

    /// Returns a validated E.164-like `tel:` URL for placing a phone call, or nil if invalid.
    var safePhoneURL: URL? {
        let trimmed = phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        let hasLeadingPlus = trimmed.hasPrefix("+")
        let digits = String(trimmed.unicodeScalars.filter { $0.value >= 48 && $0.value <= 57 }.map(Character.init))
        guard (6...15).contains(digits.count) else { return nil }
        return URL(string: "tel:\(hasLeadingPlus ? "+" : "")\(digits)")
    }

    var visitCount: Int {
        visits?.count ?? 0
    }

    init(
        name: String,
        address: String = "",
        neighborhood: String = "",
        latitude: Double? = nil,
        longitude: Double? = nil,
        cuisine: String = CuisinePreset.spanish.rawValue,
        verdict: Verdict = .liked,
        priceRange: PriceRange = .moderate,
        favoriteDishes: String = "",
        notes: String = "",
        phoneNumber: String = "",
        websiteURL: String = "",
        photoData: Data? = nil,
        lastVisitedAt: Date = .now
    ) {
        self.id = UUID()
        self.name = name
        self.address = address
        self.neighborhood = neighborhood
        self.latitude = latitude
        self.longitude = longitude
        self.cuisine = cuisine
        self.verdictRaw = verdict.rawValue
        self.priceRangeRaw = priceRange.rawValue
        self.favoriteDishes = favoriteDishes
        self.notes = notes
        self.phoneNumber = phoneNumber
        self.websiteURL = websiteURL
        self.photoData = photoData
        self.createdAt = .now
        self.lastVisitedAt = lastVisitedAt
    }
}
