import Foundation

/// Nährwerte. `nil` heißt: In der Quelle steht kein Wert. Das ist nicht dasselbe wie 0.
public struct Nutrients: Hashable, Sendable, Codable {
    public var kcal: Double
    public var p: Double?
    public var f: Double?
    public var c: Double?

    public init(kcal: Double, p: Double?, f: Double?, c: Double?) {
        (self.kcal, self.p, self.f, self.c) = (kcal, p, f, c)
    }

    /// Werte sind pro 100 g angegeben, Ergebnis für die gegessene Menge. Nie runden, das macht nur die Anzeige.
    public func scaled(toGrams grams: Double) -> Nutrients {
        let k = grams / 100
        return Nutrients(kcal: kcal * k, p: p.map { $0 * k }, f: f.map { $0 * k }, c: c.map { $0 * k })
    }

    enum CodingKeys: String, CodingKey { case kcal, p, f, c }

    /// Schreibt unbekannte Werte ausdrücklich als null, so wie es das Backup-Format verlangt.
    public func encode(to encoder: Encoder) throws {
        var x = encoder.container(keyedBy: CodingKeys.self)
        try x.encode(kcal, forKey: .kcal)
        try x.encode(p, forKey: .p)
        try x.encode(f, forKey: .f)
        try x.encode(c, forKey: .c)
    }
}

public struct Portion: Hashable, Sendable, Codable {
    public let label: String
    public let grams: Double
}

/// Ein Lebensmittel, Nährwerte immer pro 100 g.
public struct Food: Hashable, Sendable, Identifiable {
    public let id: String
    public var name: String
    /// Genaue Bezeichnung aus dem Bundeslebensmittelschlüssel, falls `name` ein Alltagsname ist.
    public var detail: String?
    public var aliases: [String]
    public var portions: [Portion]
    public var per100: Nutrients
    public var isOwn: Bool

    public init(id: String, name: String, detail: String? = nil, aliases: [String] = [], portions: [Portion] = [], per100: Nutrients, isOwn: Bool = false) {
        (self.id, self.name, self.detail, self.aliases, self.portions, self.per100, self.isOwn) = (id, name, detail, aliases, portions, per100, isOwn)
    }

    /// Vorauswahl: die erste „richtige" Portion, nicht der einzelne Esslöffel Haferflocken.
    public var usualGrams: Double { (portions.first { $0.grams >= 40 } ?? portions.last)?.grams ?? 100 }
}

public enum Meal: String, CaseIterable, Sendable, Codable, Identifiable {
    case breakfast, lunch, dinner, snack
    public var id: Self { self }

    /// Vorauswahl nach Uhrzeit.
    public static func usual(atHour hour: Int) -> Meal {
        switch hour {
        case 4..<11: .breakfast
        case 11..<15: .lunch
        case 17..<22: .dinner
        default: .snack
        }
    }
}
