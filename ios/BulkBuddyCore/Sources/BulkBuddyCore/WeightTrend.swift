import Foundation

public struct WeightPoint: Hashable, Sendable, Codable {
    public var date: Day
    public var kg: Double
    public init(date: Day, kg: Double) { (self.date, self.kg) = (date, kg) }
}

public struct TrendPoint: Hashable, Sendable, Identifiable {
    public let date: Day
    public let kg: Double
    /// Mittelwert aller Messungen der letzten 7 Tage bis einschließlich diesem Tag.
    public let average: Double
    public var id: Day { date }
}

public enum WeightTrend {
    public static func points(_ weights: [WeightPoint]) -> [TrendPoint] {
        let sorted = weights.sorted { $0.date < $1.date }
        var start = 0
        return sorted.indices.map { i in
            while sorted[start].date.number <= sorted[i].date.number - 7 { start += 1 }
            let window = sorted[start...i]
            return TrendPoint(date: sorted[i].date, kg: sorted[i].kg, average: window.reduce(0) { $0 + $1.kg } / Double(window.count))
        }
    }

    /// Zunahme in kg pro Woche als Ausgleichsgerade über die letzten 28 Tage.
    /// Erst ab 5 Messungen über mindestens 10 Tage, sonst wäre es nur Wasserschwankung.
    public static func weeklyRate(_ weights: [WeightPoint]) -> Double? {
        guard let last = weights.map(\.date.number).max() else { return nil }
        let pts = weights.filter { $0.date.number > last - 28 }.map { (x: Double($0.date.number), y: $0.kg) }
        guard pts.count >= 5, let first = pts.map(\.x).min(), Double(last) - first >= 10 else { return nil }
        let mx = pts.reduce(0) { $0 + $1.x } / Double(pts.count)
        let my = pts.reduce(0) { $0 + $1.y } / Double(pts.count)
        let slope = pts.reduce(0) { $0 + ($1.x - mx) * ($1.y - my) } / pts.reduce(0) { $0 + ($1.x - mx) * ($1.x - mx) }
        return slope * 7
    }

    /// Üblicher Richtwert beim Muskelaufbau: 0,25 bis 0,5 % des Körpergewichts pro Woche.
    public static func sensibleGain(kg: Double) -> ClosedRange<Double> { kg * 0.0025...kg * 0.005 }
}
