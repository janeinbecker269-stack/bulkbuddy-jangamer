import BulkBuddyCore
import Charts
import SwiftUI

struct WeightChart: View {
    let points: [TrendPoint]
    @State private var range = ChartRange.quarter
    @State private var selected: Date?

    private var shown: [TrendPoint] {
        guard let last = points.last, range != .all else { return points }
        let inRange = points.filter { $0.date.number > last.date.number - range.days }
        return inRange.count >= 2 ? inRange : Array(points.suffix(2))
    }

    var body: some View {
        let shown = shown
        let values = shown.flatMap { [$0.kg, $0.average] }
        let low = (values.min() ?? 0).rounded(.down), high = (values.max() ?? 1).rounded(.up)
        let picked = selected.flatMap { s in shown.min { abs($0.date.date().timeIntervalSince(s)) < abs($1.date.date().timeIntervalSince(s)) } }

        VStack(alignment: .leading, spacing: 10) {
            Picker("Zeitraum", selection: $range) { ForEach(ChartRange.allCases, id: \.self) { Text($0.rawValue) } }.pickerStyle(.segmented)
            // Feste Höhe, damit das Diagramm beim Antippen nicht springt.
            HStack(spacing: 14) {
                if let picked {
                    Text(Format.day(picked.date)).fontWeight(.semibold)
                    Text("Schnitt \(Format.kg(picked.average))")
                    Text("Messung \(Format.kg(picked.kg)) kg")
                } else {
                    Label { Text("7-Tage-Schnitt") } icon: { Capsule().fill(Color.brand).frame(width: 14, height: 2) }
                    Label { Text("Messung") } icon: { Circle().fill(Color.dot).frame(width: 7, height: 7) }
                }
            }
            .font(.footnote).foregroundStyle(Color.muted).lineLimit(1).minimumScaleFactor(0.6).frame(minHeight: 18)

            Chart {
                ForEach(shown) { p in
                    AreaMark(x: .value("Tag", p.date.date()), yStart: .value("Unten", low), yEnd: .value("7-Tage-Schnitt", p.average)).foregroundStyle(areaFill)
                }
                ForEach(shown) { p in
                    PointMark(x: .value("Tag", p.date.date()), y: .value("Messung", p.kg)).foregroundStyle(Color.dot).symbolSize(28)
                }
                ForEach(shown) { p in
                    LineMark(x: .value("Tag", p.date.date()), y: .value("7-Tage-Schnitt", p.average)).foregroundStyle(Color.brand).lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                }
                if let picked { RuleMark(x: .value("Tag", picked.date.date())).foregroundStyle(Color.dot).lineStyle(StrokeStyle(lineWidth: 1)) }
                if let end = picked ?? shown.last {
                    PointMark(x: .value("Tag", end.date.date()), y: .value("7-Tage-Schnitt", end.average)).foregroundStyle(Color.brand).symbolSize(80)
                }
            }
            .chartYScale(domain: low...max(high, low + 1))
            .chartXScale(range: .plotDimension(startPadding: 4, endPadding: 20))
            .chartXSelection(value: $selected)
            .chartXAxis { dayAxis(from: shown.first?.date, to: shown.last?.date) }
            .chartYAxis { AxisMarks(position: .leading, values: .automatic(desiredCount: 5)) { AxisGridLine().foregroundStyle(Color.hairline); AxisValueLabel() } }
            .frame(height: 200)
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        }
    }
}
