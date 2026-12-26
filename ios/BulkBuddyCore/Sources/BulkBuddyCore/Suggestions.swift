import Foundation

public enum IdeaTag: String, CaseIterable, Sendable, Codable { case shake, cold, warm, vegetarian, vegan }

public struct MealIdea: Hashable, Sendable, Codable, Identifiable {
    public struct Ingredient: Hashable, Sendable, Codable {
        public let code: String
        /// Sinnvoller Mengenbereich in Gramm und Schrittweite.
        public let min: Double
        public let max: Double
        public let step: Double
    }
    public let id: String
    public let name: String
    public let hint: String
    public let tags: [IdeaTag]
    public let items: [Ingredient]
}

public struct Suggestion: Sendable, Identifiable {
    public struct Item: Sendable, Identifiable {
        public let food: Food
        public let grams: Double
        public var nutrients: Nutrients { food.per100.scaled(toGrams: grams) }
        public var id: String { food.id }
    }
    public let idea: MealIdea
    public let items: [Item]
    public let total: Targets
    let cost: Double
    public var id: String { idea.id }
}

/// „Was fehlt mir noch?": rechnet ohne KI und ohne Internet.
public enum RestPlan: Equatable, Sendable {
    case done
    case open(kcal: Double, protein: Double, meals: Int, proteinOnly: Bool)

    /// Zerlegt den offenen Rest in essbare Portionen: 2.400 kcal isst niemand auf einmal.
    public init(goal: Targets, eaten: Targets) {
        let kcal = goal.kcal - eaten.kcal
        let p = max(0, goal.p - eaten.p)
        if kcal < 75 && p < 8 {
            self = .done
        } else if kcal < p * 6 {
            // Kalorien (fast) voll, Protein fehlt: magere Proteinquellen mit etwa 6 kcal pro Gramm Protein.
            self = .open(kcal: min(p, 60) * 6, protein: min(p, 60), meals: 1, proteinOnly: true)
        } else {
            let meals = (kcal / 1000).rounded(.up)
            self = .open(kcal: kcal / meals, protein: p / meals, meals: Int(meals), proteinOnly: false)
        }
    }
}

public enum Suggester {
    /// Die besten Vorschläge, nur solche, die das Ziel wirklich ungefähr treffen.
    public static func suggest(_ ideas: [MealIdea], foods: [String: Food], kcal: Double, protein: Double, tag: IdeaTag? = nil, limit: Int = 6) -> [Suggestion] {
        ideas
            .filter { tag == nil || $0.tags.contains(tag!) }
            .compactMap { fit($0, foods: foods, kcal: kcal, protein: protein) }
            .filter { abs($0.total.kcal - kcal) <= max(60, kcal * 0.15) }
            .sorted { $0.cost < $1.cost }
            .prefix(limit).map { $0 }
    }

    /// Sucht die Grammzahlen, die Kalorien und Protein am besten treffen.
    /// `nil`, wenn eine Zutat nicht im Katalog steht.
    static func fit(_ idea: MealIdea, foods: [String: Food], kcal target: Double, protein: Double) -> Suggestion? {
        let found = idea.items.compactMap { foods[$0.code] }
        guard found.count == idea.items.count, target > 0 else { return nil }
        let parts = zip(idea.items, found).map { (range: $0, kcal: $1.per100.kcal / 100, p: ($1.per100.p ?? 0) / 100) }

        func cost(_ g: [Double]) -> Double {
            var kcal = 0.0, p = 0.0, taste = 0.0
            for (i, x) in parts.enumerated() {
                kcal += x.kcal * g[i]
                p += x.p * g[i]
                if x.range.max > x.range.min {
                    let off = (g[i] - (x.range.min + x.range.max) / 2) / (x.range.max - x.range.min)
                    taste += off * off
                }
            }
            let kcalMiss = (kcal - target) / target
            let proteinMiss = max(0, protein - p) / max(protein, 15)
            // Weit mehr Protein als nötig macht vor allem satt. Leicht benachteiligen.
            let excess = min(max(0, p - 1.5 * protein) / max(protein, 15), 2)
            // Geschmack zählt nur wenig: Er verhindert absurde Mischungen, wenn mehrere Lösungen passen.
            return kcalMiss * kcalMiss + 0.6 * proteinMiss * proteinMiss + 0.01 * excess * excess + 0.003 * taste
        }

        var best: [Double] = []
        var bestCost = Double.infinity
        for share in [0, 0.5, 1] {
            var g = parts.map { x in
                min(x.range.max, x.range.min + ((x.range.max - x.range.min) * share / x.range.step).rounded() * x.range.step)
            }
            var current = cost(g)
            var improved = true
            while improved {
                improved = false
                for (i, x) in parts.enumerated() {
                    for v in stride(from: x.range.min, through: x.range.max, by: x.range.step) {
                        let old = g[i]
                        g[i] = v
                        let c = cost(g)
                        if c < current - 1e-9 {
                            current = c
                            improved = true
                        } else {
                            g[i] = old
                        }
                    }
                }
            }
            if current < bestCost { (bestCost, best) = (current, g) }
        }
        let items = zip(found, best).map { Suggestion.Item(food: $0, grams: $1) }.filter { $0.grams > 0 }
        return Suggestion(idea: idea, items: items, total: .sum(items.map(\.nutrients)), cost: bestCost)
    }
}
