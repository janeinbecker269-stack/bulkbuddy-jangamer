import BulkBuddyCore
import Foundation

/// Die App ist deutsch, deshalb feste deutsche Schreibweise für Zahlen und Tage.
enum Format {
    static let german = Locale(identifier: "de_DE")
    static let weekdays = ["Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag", "Sonntag"]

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

// MARK: Training

extension Format {
    static func time(_ d: Date) -> String { d.formatted(.dateTime.hour().minute().locale(german)) }
    static func month(_ d: Day) -> String { d.date().formatted(.dateTime.month(.wide).year().locale(german)) }
    static func shortDay(_ d: Day) -> String { d.date().formatted(.dateTime.day().month(.abbreviated).locale(german)) }
    static func count(_ n: Int, _ one: String, _ many: String) -> String { "\(n) \(n == 1 ? one : many)" }
    static func change(_ v: Double) -> String { v.formatted(.number.precision(.fractionLength(0...2)).sign(strategy: .always()).locale(german)) }

    /// "52 Min. · 14 Sätze · 8.400 kg"
    static func summary(_ w: Workout) -> String {
        [w.minutes.map { "\($0) Min." }, count(w.setCount, "Satz", "Sätze"), w.volume > 0 ? "\(whole(w.volume)) kg" : nil].compactMap(\.self).joined(separator: " · ")
    }

    static func sets(_ sets: [WorkoutSet], _ kind: ExerciseKind) -> String { sets.map { $0.text(kind) }.joined(separator: ", ") }

    /// Veränderung im besten Satz, z. B. "+2 kg, −1 Wdh."
    static func comparison(_ c: Comparison, _ kind: ExerciseKind) -> String {
        let unit = switch kind { case .weight, .body: "Wdh."; case .time: "Sek."; case .cardio: "Min." }
        let parts = [c.kgChange == 0 ? nil : "\(change(c.kgChange)) kg", c.amountChange == 0 ? nil : "\(change(c.amountChange)) \(unit)"].compactMap(\.self)
        if !parts.isEmpty { return parts.joined(separator: ", ") + " im besten Satz" }
        if c.volumeChange != 0 { return "\(change(c.volumeChange)) kg Volumen" }
        return "Wie beim letzten Mal"
    }
}

extension ExerciseKind {
    var title: String {
        switch self { case .weight: "Gewicht und Wiederholungen"; case .body: "Körpergewicht"; case .time: "Zeit halten"; case .cardio: "Ausdauer" }
    }
}

extension PersonalRecord {
    var title: String {
        switch self { case .weight: "Rekord: Gewicht"; case .reps: "Rekord: Wiederholungen"; case .duration: "Rekord: Zeit"; case .distance: "Rekord: Strecke" }
    }
}

extension Comparison.Verdict {
    var symbol: String { switch self { case .better: "arrow.up.right"; case .same: "equal"; case .worse: "arrow.down.right" } }
}
