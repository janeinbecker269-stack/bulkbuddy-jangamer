import BulkBuddyCore
import Charts
import SwiftUI

enum ChartRange: String, CaseIterable {
    case month = "30 Tage", quarter = "90 Tage", all = "Alles"
    var days: Int { switch self { case .month: 30; case .quarter: 90; case .all: .max } }
}

struct ChartPoint: Identifiable, Equatable {
    let id: String
    let date: Day
    let value: Double
}

/// Zarter Verlauf unter der Linie
var areaFill: LinearGradient { LinearGradient(colors: [Color.brand.opacity(0.22), Color.brand.opacity(0.02)], startPoint: .top, endPoint: .bottom) }

/// Verlauf einer einzelnen Messgröße. Tippen oder Wischen zeigt den genauen Wert.
struct ValueChart: View {
    let points: [ChartPoint]
    let format: (Double) -> String
    /// Beschriftung über dem Diagramm, solange nichts ausgewählt ist
    let caption: String
    @State private var selected: Date?

    var body: some View {
        let picked = selected.flatMap { s in points.min { abs($0.date.date().timeIntervalSince(s)) < abs($1.date.date().timeIntervalSince(s)) } }
        let values = points.map(\.value)
        let (low, high) = (values.min() ?? 0, values.max() ?? 1)
        let space = max((high - low) * 0.15, high * 0.02, 0.5)
        VStack(alignment: .leading, spacing: 10) {
            // Feste Höhe, damit das Diagramm beim Antippen nicht springt.
            HStack(spacing: 14) {
                if let picked {
                    Text(Format.day(picked.date)).fontWeight(.semibold)
                    Text(format(picked.value))
                } else { Text(caption) }
            }
            .font(.footnote).foregroundStyle(Color.muted).lineLimit(1).minimumScaleFactor(0.7).frame(minHeight: 18)
            let bottom = max(0, low - space)
            Chart {
                ForEach(points) { p in
                    AreaMark(x: .value("Tag", p.date.date()), yStart: .value("Unten", bottom), yEnd: .value(caption, p.value)).foregroundStyle(areaFill)
                }
                ForEach(points) { p in
                    LineMark(x: .value("Tag", p.date.date()), y: .value(caption, p.value)).foregroundStyle(Color.brand).lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                }
                if points.count <= 30 {
                    ForEach(points) { p in PointMark(x: .value("Tag", p.date.date()), y: .value(caption, p.value)).foregroundStyle(Color.brand).symbolSize(40) }
                }
                if let picked { RuleMark(x: .value("Tag", picked.date.date())).foregroundStyle(Color.dot).lineStyle(StrokeStyle(lineWidth: 1)) }
                if let end = picked ?? points.last { PointMark(x: .value("Tag", end.date.date()), y: .value(caption, end.value)).foregroundStyle(Color.brand).symbolSize(90) }
            }
            .chartYScale(domain: bottom...(high + space))
            .chartXScale(range: .plotDimension(startPadding: 8, endPadding: 20))
            .chartXSelection(value: $selected)
            .chartXAxis { dayAxis(from: points.first?.date, to: points.last?.date) }
            .chartYAxis { valueAxis() }
            .frame(height: 200)
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        }
    }
}

/// Säulen je Woche oder Monat. Leere Zeiträume bleiben sichtbar leer.
struct BarChart: View {
    struct Bar: Identifiable {
        let start: Day
        let value: Double
        var id: Day { start }
    }
    let bars: [Bar]
    let unit: Calendar.Component
    let label: String
    var height: CGFloat = 180
    var domain: ClosedRange<Date>?
    @Binding var selected: Date?

    var body: some View {
        let picked = selected.map { unit == .month ? Day($0).monthStart : Day($0).weekStart }
        let top = max(1, bars.map(\.value).max() ?? 1)
        Chart {
            ForEach(bars) { b in
                // Wenige Säulen würden sonst unförmig breit.
                BarMark(x: .value("Zeit", b.start.date(), unit: unit, calendar: Format.calendar), y: .value(label, b.value), width: bars.count < 6 ? .fixed(28) : .ratio(0.7))
                    .foregroundStyle(Color.brand.opacity(picked == nil || picked == b.start ? 1 : 0.35))
                    .cornerRadius(5)
            }
        }
        .chartYScale(domain: 0...(top * 1.08))
        .chartXScale(domain: domain ?? automaticDomain)
        .chartXSelection(value: $selected)
        .chartXAxis {
            AxisMarks(values: ticks) {
                AxisValueLabel(format: unit == .month ? .dateTime.month(.abbreviated).locale(Format.german) : .dateTime.day().month(.abbreviated).locale(Format.german), centered: bars.count < 6)
            }
        }
        .chartYAxis { valueAxis() }
        .frame(height: height)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }

    /// Nur Säulen beschriften, neben denen genug Platz für den Text ist.
    private var ticks: [Date] {
        let step = max(1, Int((Double(bars.count) / (unit == .month ? 6 : 4)).rounded(.up)))
        return stride(from: 0, to: bars.count, by: step).filter { Double(bars.count - $0) >= Double(bars.count) * 0.15 }.map { bars[$0].start.date() }
    }

    private var automaticDomain: ClosedRange<Date> {
        guard let first = bars.first?.start, let last = bars.last?.start else { return Date.now...Date.now.addingTimeInterval(1) }
        let c = Format.calendar
        let start = c.startOfDay(for: first.date())
        return start...c.date(byAdding: unit == .month ? .month : .weekOfYear, value: 1, to: c.startOfDay(for: last.date()))!
    }
}

/// Bis zu vier Tage, gleichmäßig verteilt. Die Mitte jedes Abschnitts, damit am Rand nichts abgeschnitten wird.
func dayAxis(from first: Day?, to last: Day?) -> some AxisContent {
    var days: [Day] = []
    if let first, let last {
        let span = last.number - first.number
        days = span < 4 ? (0...max(0, span)).map(first.adding) : (0..<4).map { first.adding(span * (2 * $0 + 1) / 8) }
    }
    return AxisMarks(values: days.map { $0.date() }) {
        AxisValueLabel(format: .dateTime.day().month(.abbreviated).locale(Format.german), anchor: .top)
    }
}

/// Feste Breite, damit untereinander stehende Diagramme dieselbe Zeitachse haben.
func valueAxis() -> some AxisContent {
    AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { v in
        AxisGridLine().foregroundStyle(Color.hairline)
        AxisValueLabel { if let n = v.as(Double.self) { Text(Format.axis(n)).frame(width: 40, alignment: .trailing) } }
    }
}

extension Format {
    static let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.locale = german
        c.firstWeekday = 2
        c.minimumDaysInFirstWeek = 4
        return c
    }()

    static func axis(_ v: Double) -> String { v >= 10_000 ? "\(decimal(v / 1000)) Tsd." : decimal(v) }
}
