import Foundation

public enum Sex: String, CaseIterable, Sendable, Codable { case m, f }
public enum Activity: String, CaseIterable, Sendable, Codable {
    case low, medium, high, veryHigh
    /// Tagesbedarf = Grundumsatz × Faktor (PAL).
    public var factor: Double {
        switch self { case .low: 1.4; case .medium: 1.55; case .high: 1.7; case .veryHigh: 1.9 }
    }
}
public enum Pace: String, CaseIterable, Sendable, Codable {
    case hold, calm, fast
    public var surplus: Double {
        switch self { case .hold: 0; case .calm: 0.1; case .fast: 0.15 }
    }
}

public struct Profile: Hashable, Sendable, Codable {
    public var sex: Sex
    public var birthYear: Int
    public var heightCm: Double
    public var activity: Activity
    public var pace: Pace

    public init(sex: Sex, birthYear: Int, heightCm: Double, activity: Activity, pace: Pace) {
        (self.sex, self.birthYear, self.heightCm, self.activity, self.pace) = (sex, birthYear, heightCm, activity, pace)
    }
}

public struct Targets: Hashable, Sendable, Codable {
    public var kcal: Double
    public var p: Double
    public var f: Double
    public var c: Double

    public init(kcal: Double, p: Double, f: Double, c: Double) { (self.kcal, self.p, self.f, self.c) = (kcal, p, f, c) }

    public static let zero = Targets(kcal: 0, p: 0, f: 0, c: 0)

    /// Summe ohne Zwischenrundung. Unbekannte Werte zählen als 0.
    public static func sum(_ items: some Sequence<Nutrients>) -> Targets {
        items.reduce(into: .zero) { t, n in
            t.kcal += n.kcal
            t.p += n.p ?? 0
            t.f += n.f ?? 0
            t.c += n.c ?? 0
        }
    }

    /// Kalorien, die sich aus den Makros ergeben.
    public var kcalFromMacros: Double { 4 * p + 4 * c + 9 * f }
}

/// Alle Ergebnisse sind Schätzwerte für gesunde Erwachsene.
public enum GoalCalculator {
    /// Die Formel wurde an Erwachsenen entwickelt.
    public static let minimumAge = 18
    public static let proteinPerKg = 1.8
    public static let fatPerKg = 0.9

    /// Grundumsatz nach Mifflin-St Jeor (1990), kcal pro Tag.
    public static func basalRate(sex: Sex, kg: Double, cm: Double, age: Int) -> Double {
        10 * kg + 6.25 * cm - 5 * Double(age) + (sex == .m ? 5 : -161)
    }

    public static func maintenance(_ profile: Profile, kg: Double, year: Int) -> Double {
        basalRate(sex: profile.sex, kg: kg, cm: profile.heightCm, age: year - profile.birthYear) * profile.activity.factor
    }

    public static func targets(_ profile: Profile, kg: Double, year: Int) -> Targets {
        func round(_ x: Double, to step: Double) -> Double { (x / step).rounded() * step }
        let kcal = round(maintenance(profile, kg: kg, year: year) * (1 + profile.pace.surplus), to: 10)
        let p = round(kg * proteinPerKg, to: 5)
        let f = round(kg * fatPerKg, to: 5)
        return Targets(kcal: kcal, p: p, f: f, c: max(0, ((kcal - 4 * p - 9 * f) / 4).rounded()))
    }
}

/// Tagesziel, gültig ab `from`. So behalten alte Tage ihr damaliges Ziel.
public struct Goal: Hashable, Sendable, Codable {
    public var from: Day
    public var targets: Targets

    public init(from: Day, targets: Targets) { (self.from, self.targets) = (from, targets) }

    public static func valid(on day: Day, in goals: [Goal]) -> Goal? {
        let sorted = goals.sorted { $0.from < $1.from }
        return sorted.last { $0.from <= day } ?? sorted.first
    }

    enum CodingKeys: String, CodingKey { case from }
    public init(from decoder: Decoder) throws {
        from = try decoder.container(keyedBy: CodingKeys.self).decode(Day.self, forKey: .from)
        targets = try Targets(from: decoder)
    }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(from, forKey: .from)
        try targets.encode(to: encoder)
    }
}
