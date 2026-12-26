import Foundation

public enum NumberInput {
    /// Versteht "70,5" und "70.5". Alles andere ist keine Zahl.
    public static func parse(_ text: String) -> Double? {
        let t = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        guard t.contains(where: { $0 != "." }), t.filter({ $0 == "." }).count <= 1, t.utf8.allSatisfy({ (48...57).contains($0) || $0 == 46 }) else { return nil }
        return Double(t.hasPrefix(".") ? "0" + t : t)
    }

    public static func text(_ value: Double) -> String {
        let rounded = (value * 100).rounded() / 100
        let s = rounded == rounded.rounded() ? String(Int(rounded)) : String(rounded)
        return s.replacingOccurrences(of: ".", with: ",")
    }
}

/// Grobe Prüfung selbst eingetippter Werte pro 100 g. `nil`, wenn alles plausibel ist.
public enum Plausibility {
    public static func warning(_ n: Nutrients) -> String? {
        let p = n.p ?? 0, f = n.f ?? 0, c = n.c ?? 0
        if n.kcal > 905 { return "Mehr als 900 kcal pro 100 g gibt es nicht. Bitte prüfe, ob kJ statt kcal eingetragen ist." }
        if p + f + c > 101 { return "Protein, Fett und Kohlenhydrate ergeben zusammen mehr als 100 g." }
        let fromMacros = 4 * p + 4 * c + 9 * f
        let complete = n.p != nil && n.f != nil && n.c != nil
        // Nach unten streng, nach oben großzügig: Alkohol und Ballaststoffe liefern zusätzliche Kalorien.
        if fromMacros - n.kcal > max(25, n.kcal * 0.2) || (complete && n.kcal - fromMacros > max(60, n.kcal * 0.35)) {
            return "Die Kalorien passen nicht zu den Makros. Bitte mit der Packung vergleichen."
        }
        return nil
    }
}
