import Foundation

/// Suche im Lebensmittelkatalog, komplett auf dem Gerät. Text wird einmal vorbereitet
/// und als Bytes verglichen, damit 7.000 Einträge beim Tippen schnell bleiben.
public struct FoodSearch: Sendable {
    typealias Bytes = [UInt8]
    private static let space = UInt8(ascii: " ")

    private struct Label: Sendable {
        let text: Bytes
        let words: [Bytes]
        let compact: Bytes
        /// Teil vor dem ersten Komma: "Reis poliert, roh" → "reispoliert"
        let head: Bytes

        init(_ raw: String) {
            text = FoodSearch.normalizedBytes(raw)
            words = text.split(separator: FoodSearch.space).map(Bytes.init)
            compact = text.filter { $0 != FoodSearch.space }
            let first = raw.split(separator: ",", maxSplits: 1, omittingEmptySubsequences: false).first.map(String.init) ?? ""
            head = first.count == raw.count ? compact : FoodSearch.normalizedBytes(first).filter { $0 != FoodSearch.space }
        }
    }

    private struct Item: Sendable {
        let food: Food
        let labels: [Label]
        let bonus: Double
    }

    private var items: [Item]

    public init(_ foods: [Food]) {
        items = foods.map { food in
            Item(food: food,
                 labels: ([food.name] + (food.detail.map { [$0] } ?? []) + food.aliases).map(Label.init),
                 bonus: (food.isOwn ? 30 : food.detail != nil || !food.portions.isEmpty ? 20 : 0) - Double(min(food.name.utf16.count, 60)) / 6)
        }
    }

    /// Dieselbe Suche mit zusätzlichen eigenen Lebensmitteln.
    public func adding(_ own: [Food]) -> FoodSearch {
        var copy = FoodSearch(own)
        copy.items += items
        return copy
    }

    /// Beste Treffer zuerst. Alltagslebensmittel und eigene stehen vor exotischen Einträgen.
    public func find(_ input: String, limit: Int = 40) -> [Food] {
        let query = Self.normalizedBytes(input)
        guard !query.isEmpty else { return [] }
        let compact = query.filter { $0 != Self.space }
        let tokens = query.split(separator: Self.space).map(Bytes.init)
        var hits: [(item: Item, score: Double)] = []
        for item in items {
            var best = 0.0
            for l in item.labels { best = max(best, Self.score(l, query, compact, tokens)) }
            // Suchwörter dürfen sich auf Name und Zusatzwörter verteilen: "käse gouda"
            if best < 50, tokens.allSatisfy({ t in item.labels.contains { $0.words.contains { $0.starts(with: t) } } }) { best = 50 }
            if best > 0 { hits.append((item, best + item.bonus)) }
        }
        return hits
            .sorted { a, b in
                a.score != b.score ? a.score > b.score : a.item.labels[0].text.lexicographicallyPrecedes(b.item.labels[0].text)
            }
            .prefix(limit).map(\.item.food)
    }

    private static func score(_ l: Label, _ query: Bytes, _ compact: Bytes, _ tokens: [Bytes]) -> Double {
        if l.compact == compact || l.head == compact { return 100 }
        if l.text.count > query.count, l.text[query.count] == space, l.text.starts(with: query) { return 85 }
        if l.compact.starts(with: compact) { return 70 }
        if tokens.allSatisfy({ t in l.words.contains { $0.starts(with: t) } }) { return 55 }
        if tokens.allSatisfy({ contains(l.text, $0) }) { return 30 }
        return 0
    }

    private static func contains(_ text: Bytes, _ part: Bytes) -> Bool {
        guard let first = part.first, text.count >= part.count else { return part.isEmpty }
        for i in 0...(text.count - part.count) where text[i] == first {
            if text[i..<(i + part.count)].elementsEqual(part) { return true }
        }
        return false
    }

    /// Vereinheitlicht Schreibweisen: "Hähnchen", "Haehnchen" und "hahnchen" werden gleich.
    public static func normalize(_ s: String) -> String { String(decoding: normalizedBytes(s), as: UTF8.self) }

    static func normalizedBytes(_ s: String) -> Bytes {
        var out = Bytes()
        out.reserveCapacity(s.utf8.count)
        /// Letztes Zeichen war a, o oder u: Ein folgendes e gehört dann zum Umlaut (ae, oe, ue).
        var openVowel = false
        func gap() { if let last = out.last, last != space { out.append(space) } }
        func ascii(_ b: UInt8) {
            switch b {
            case UInt8(ascii: "A")...UInt8(ascii: "Z"): return ascii(b + 32)
            case UInt8(ascii: "e") where openVowel: openVowel = false
            case UInt8(ascii: "a")...UInt8(ascii: "z"), UInt8(ascii: "0")...UInt8(ascii: "9"):
                out.append(b)
                openVowel = b == UInt8(ascii: "a") || b == UInt8(ascii: "o") || b == UInt8(ascii: "u")
            default:
                gap()
                openVowel = false
            }
        }
        for u in s.precomposedStringWithCanonicalMapping.unicodeScalars {
            if u.isASCII { ascii(UInt8(u.value)); continue }
            openVowel = false
            switch u {
            case "ä", "Ä": out.append(UInt8(ascii: "a"))
            case "ö", "Ö": out.append(UInt8(ascii: "o"))
            case "ü", "Ü": out.append(UInt8(ascii: "u"))
            case "ß", "ẞ": out += [UInt8(ascii: "s"), UInt8(ascii: "s")]
            default:
                if let base = String(u).decomposedStringWithCanonicalMapping.unicodeScalars.first, base.isASCII {
                    ascii(UInt8(base.value))
                    openVowel = false
                } else { gap() }
            }
        }
        if out.last == space { out.removeLast() }
        return out
    }
}
