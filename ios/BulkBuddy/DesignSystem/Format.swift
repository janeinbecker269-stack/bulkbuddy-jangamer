import BulkBuddyCore
import Foundation

/// Die App ist deutsch, deshalb feste deutsche Schreibweise für Zahlen und Tage.
enum Format {
    static let german = Locale(identifier: "de_DE")

    static func whole(_ v: Double) -> String { (v.rounded() + 0).formatted(.number.precision(.fractionLength(0)).locale(german)) }
    static func decimal(_ v: Double) -> String { v.formatted(.number.precision(.fractionLength(0...1)).locale(german)) }
    static func kg(_ v: Double) -> String { v.formatted(.number.precision(.fractionLength(1)).locale(german)) }
    static func grams(_ v: Double?) -> String { v.map { "\(decimal($0)) g" } ?? "unbekannt" }
    static func signed(_ v: Double) -> String { v.formatted(.number.precision(.fractionLength(2)).sign(strategy: .always()).locale(german)) }

    static func summary(_ n: Nutrients) -> String { "\(whole(n.kcal)) kcal · \(n.p.map(whole) ?? "?") g Protein" }

    static func day(_ d: Day, today: Day = .today) -> String {
        switch d.number - today.number {
        case 0: "Heute"
        case -1: "Gestern"
        default:
            d.year == today.year
                ? d.date().formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).locale(german))
                : d.date().formatted(.dateTime.day().month(.abbreviated).year().locale(german))
        }
    }
}

extension Meal {
    var title: String {
        switch self {
        case .breakfast: "Frühstück"
        case .lunch: "Mittagessen"
        case .dinner: "Abendessen"
        case .snack: "Snacks"
        }
    }
    static var now: Meal { usual(atHour: Calendar.current.component(.hour, from: .now)) }
}

extension Sex {
    var title: String { self == .m ? "Männlich" : "Weiblich" }
}
extension Activity {
    var title: String {
        switch self { case .low: "Wenig"; case .medium: "Mittel"; case .high: "Viel"; case .veryHigh: "Sehr viel" }
    }
    var detail: String {
        switch self {
        case .low: "Meist sitzen, kaum Sport"
        case .medium: "Meist sitzen, 2 bis 3 Trainings pro Woche"
        case .high: "Meist sitzen, 4 bis 6 Trainings, oder viel auf den Beinen"
        case .veryHigh: "Körperliche Arbeit plus Training"
        }
    }
}
extension Pace {
    var title: String {
        switch self { case .calm: "Kontrolliert zunehmen"; case .fast: "Zügig zunehmen"; case .hold: "Gewicht halten" }
    }
    var detail: String {
        switch self {
        case .calm: "10 % über deinem Bedarf. Weniger Fett dabei"
        case .fast: "15 % über deinem Bedarf. Eher für Einsteiger"
        case .hold: "Genau dein Bedarf"
        }
    }
}
extension IdeaTag {
    var title: String {
        switch self { case .shake: "Shake"; case .cold: "Ohne Kochen"; case .warm: "Warm"; case .vegetarian: "Vegetarisch"; case .vegan: "Vegan" }
    }
}
