import Foundation

public enum Barcode {
    /// Prüfziffer von EAN-8, UPC-A, EAN-13 und GTIN-14. Fängt Lesefehler der Kamera ab.
    public static func isValid(_ code: String) -> Bool {
        let digits = code.utf8.map { Int($0) - 48 }
        guard [8, 12, 13, 14].contains(digits.count), digits.allSatisfy({ (0...9).contains($0) }) else { return false }
        let total = digits.reversed().dropFirst().enumerated().reduce(0) { $0 + $1.element * ($1.offset % 2 == 0 ? 3 : 1) }
        return (10 - total % 10) % 10 == digits.last
    }
}

/// Angaben aus Open Food Facts. Fehlende Werte bleiben nil, nichts wird geraten.
public struct Product: Equatable, Sendable {
    public var name: String
    public var kcal: Double?
    public var p: Double?
    public var f: Double?
    public var c: Double?

    /// Liest die Antwort der Schnittstelle. `nil`, wenn sie kein Produkt enthält.
    public static func parse(_ data: Data) -> Product? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any], let product = root["product"] as? [String: Any] else { return nil }
        let n = product["nutriments"] as? [String: Any] ?? [:]

        func read(_ key: String, _ max: Double) -> Double? {
            let raw = n[key]
            guard let v = (raw as? NSNumber)?.doubleValue ?? (raw as? String).flatMap({ Double($0.trimmingCharacters(in: .whitespaces)) }), (0...max).contains(v) else { return nil }
            return (v * 10).rounded() / 10
        }
        func text(_ key: String) -> String { (product[key] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines) }

        let kj = read("energy-kj_100g", 4000) ?? read("energy_100g", 4000)
        let german = text("product_name_de")
        let title = german.isEmpty ? text("product_name") : german
        let brand = text("brands").split(separator: ",").first.map { $0.trimmingCharacters(in: .whitespaces) } ?? ""
        let full = brand.isEmpty || title.lowercased().contains(brand.lowercased()) ? title : "\(title) (\(brand))"
        return Product(name: title.isEmpty ? "" : String(full.prefix(120)),
                       kcal: read("energy-kcal_100g", 1000) ?? kj.map { ($0 / 4.184).rounded() },
                       p: read("proteins_100g", 100), f: read("fat_100g", 100), c: read("carbohydrates_100g", 100))
    }
}
