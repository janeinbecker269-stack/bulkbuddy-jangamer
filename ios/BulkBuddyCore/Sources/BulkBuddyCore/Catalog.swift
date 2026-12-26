import Foundation

/// Mitgelieferter Lebensmittelkatalog.
/// Quelle: Max Rubner-Institut (2025), Bundeslebensmittelschlüssel 4.0, CC BY 4.0.
public struct Catalog: Sendable {
    public let foods: [Food]
    public let foodByID: [String: Food]
    public let ideas: [MealIdea]
    public let search: FoodSearch
    public let training: ExerciseCatalog

    /// Lädt und indiziert den Katalog. Dauert einen Moment, deshalb nicht auf dem Haupt-Thread aufrufen.
    public static func load() throws -> Catalog {
        let everyday = Dictionary(uniqueKeysWithValues: try decode([Everyday].self, "everyday").map { ($0.code, $0) })
        let foods = try decode([Row].self, "catalog").map { row in
            guard let e = everyday[row.id] else { return Food(id: row.id, name: row.name, per100: row.per100) }
            return Food(id: row.id, name: e.name, detail: row.name, aliases: e.aliases, portions: e.portions, per100: row.per100)
        }
        return Catalog(foods: foods, foodByID: Dictionary(uniqueKeysWithValues: foods.map { ($0.id, $0) }),
                       ideas: try decode([MealIdea].self, "ideas"), search: FoodSearch(foods),
                       training: try ExerciseCatalog.load())
    }

    private struct Everyday: Decodable {
        let code: String
        let name: String
        let aliases: [String]
        let portions: [Portion]
    }

    /// Kompakte Zeile: [Code, Name, kcal, Protein, Fett, Kohlenhydrate]
    private struct Row: Decodable {
        let id: String
        let name: String
        let per100: Nutrients
        init(from decoder: Decoder) throws {
            var c = try decoder.unkeyedContainer()
            id = try c.decode(String.self)
            name = try c.decode(String.self)
            per100 = Nutrients(kcal: try c.decode(Double.self), p: try c.decode(Double?.self), f: try c.decode(Double?.self), c: try c.decode(Double?.self))
        }
    }

    static func decode<T: Decodable>(_ type: T.Type, _ name: String) throws -> T {
        guard let url = Bundle.module.url(forResource: name, withExtension: "json") else { throw CocoaError(.fileNoSuchFile) }
        return try JSONDecoder().decode(type, from: Data(contentsOf: url))
    }
}
