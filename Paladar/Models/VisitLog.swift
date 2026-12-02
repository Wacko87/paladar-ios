import Foundation
import SwiftData

/// Individual visit entry linked to a restaurant so users can track experiences over time.
@Model
final class VisitLog {
    var id: UUID = UUID()
    var date: Date = Date.now
    var verdictRaw: String = Verdict.liked.rawValue
    var dishesOrdered: String = ""
    var notes: String = ""

    var restaurant: Restaurant?

    var verdict: Verdict {
        get { Verdict(rawValue: verdictRaw) ?? .liked }
        set { verdictRaw = newValue.rawValue }
    }

    init(
        date: Date = .now,
        verdict: Verdict = .liked,
        dishesOrdered: String = "",
        notes: String = "",
        restaurant: Restaurant? = nil
    ) {
        self.id = UUID()
        self.date = date
        self.verdictRaw = verdict.rawValue
        self.dishesOrdered = dishesOrdered
        self.notes = notes
        self.restaurant = restaurant
    }
}
