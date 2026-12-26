import BulkBuddyCore
import Charts
import SwiftUI

/// Auswertung aller Trainings. Alles wird aus den gespeicherten Sätzen berechnet.
struct TrainingStats: View {
    let weights: [TrendPoint]
    @Environment(TrainingStore.self) private var training
    @Environment(AppModel.self) private var app

    var body: some View {
        let log = training.log
        if log.workouts.isEmpty {
            VStack(spacing: 14) {
                ContentUnavailableView("Noch keine Trainings", systemImage: "dumbbell", description: Text("Nach deinem ersten Training siehst du hier Volumen, Trainingstage und Rekorde."))
                Button("Zum Training") { app.tab = .training }.buttonStyle(.big)
            }
            .card()
        } else {
            VStack(spacing: 14) {
                HStack(alignment: .top) {
                    Stat(title: "Pro Woche", value: log.daysPerWeek(until: .today).map { "\(Format.decimal($0)) Tage" } ?? "–")
                    Stat(title: "Dieser Monat", value: Format.count(log.months(1, until: .today).last?.days ?? 0, "Tag", "Tage"))
                    Stat(title: "Gesamt", value: "\(log.workouts.count)")
                }
                .card()
                WeekVolume(log: log)
                MonthDays(log: log)
                if weights.count >= 2 { TrainingAndWeight(log: log, weights: weights) }
                Records(log: log)
            }
        }
    }
}

private struct WeekVolume: View {
    let log: TrainingLog
    @State private var count = 12
    @State private var selected: Date?

    var body: some View {
        let weeks = log.weeks(count, until: .today)
        let picked = selected.flatMap { s in weeks.first { $0.start == Day(s).weekStart } }
        VStack(alignment: .leading, spacing: 10) {
            Text("Volumen pro Woche").font(.headline)
            Text(picked.map { "Woche ab \(Format.shortDay($0.start)): \(Format.whole($0.volume)) kg · \(Format.count($0.days, "Trainingstag", "Trainingstage"))" } ?? "Gewicht mal Wiederholungen in kg")
                .font(.footnote).foregroundStyle(Color.muted).lineLimit(1).minimumScaleFactor(0.8).frame(height: 18)
            BarChart(bars: weeks.map { .init(start: $0.start, value: $0.volume) }, unit: .weekOfYear, label: "Volumen", selected: $selected)
            Picker("Zeitraum", selection: $count) { Text("12 Wochen").tag(12); Text("6 Monate").tag(26); Text("1 Jahr").tag(52) }.pickerStyle(.segmented)
        }
        .card()
    }
}

private struct MonthDays: View {
    let log: TrainingLog
    @State private var selected: Date?

    var body: some View {
        let months = log.months(12, until: .today)
        let picked = selected.flatMap { s in months.first { $0.start == Day(s).monthStart } }
        VStack(alignment: .leading, spacing: 10) {
            Text("Trainingstage pro Monat").font(.headline)
            Text(picked.map { "\(Format.month($0.start)): \(Format.count($0.days, "Tag", "Tage"))" } ?? "Letzte 12 Monate").font(.footnote).foregroundStyle(Color.muted).frame(height: 18)
            BarChart(bars: months.map { .init(start: $0.start, value: Double($0.days)) }, unit: .month, label: "Tage", height: 150, selected: $selected)
        }
        .card()
    }
}

/// Zwei Diagramme mit derselben Zeitachse. Eine gemeinsame Skala für beide wäre irreführend.
private struct TrainingAndWeight: View {
    let log: TrainingLog
    let weights: [TrendPoint]
    @State private var selected: Date?

    var body: some View {
        let weeks = log.weeks(12, until: .today)
        if let first = weeks.first?.start {
            let shown = weights.filter { $0.date >= first }
            let start = Format.calendar.startOfDay(for: first.date())
            let domain = start...Format.calendar.startOfDay(for: Day.today.weekStart.adding(7).date())
            let week = selected.map { Day($0).weekStart }
            let pickedWeek = week.flatMap { w in weeks.first { $0.start == w } }
            let pickedWeight = week.flatMap { w in shown.last { $0.date.weekStart == w } }
            VStack(alignment: .leading, spacing: 10) {
                Text("Training und Körpergewicht").font(.headline)
                Text(week.map { "Woche ab \(Format.shortDay($0)): \(Format.whole(pickedWeek?.volume ?? 0)) kg Volumen\(pickedWeight.map { ", Gewicht \(Format.kg($0.average)) kg" } ?? "")" } ?? "Letzte 12 Wochen")
                    .font(.footnote).foregroundStyle(Color.muted).lineLimit(1).minimumScaleFactor(0.7).frame(height: 18)
                Text("Volumen pro Woche in kg").font(.subheadline.weight(.medium))
                BarChart(bars: weeks.map { .init(start: $0.start, value: $0.volume) }, unit: .weekOfYear, label: "Volumen", height: 110, domain: domain, selected: $selected)
                Text("Körpergewicht in kg, 7-Tage-Schnitt").font(.subheadline.weight(.medium)).padding(.top, 6)
                if shown.count >= 2 { weightChart(shown, domain: domain) } else {
                    Text("In diesem Zeitraum fehlen Messungen.").font(.subheadline).foregroundStyle(Color.muted)
                }
            }
            .card()
        }
    }

    private func weightChart(_ shown: [TrendPoint], domain: ClosedRange<Date>) -> some View {
        let values = shown.map(\.average)
        let low = (values.min()! - 0.3).rounded(.down), high = (values.max()! + 0.3).rounded(.up)
        return Chart {
            ForEach(shown) { p in
                LineMark(x: .value("Tag", p.date.date()), y: .value("Gewicht", p.average)).foregroundStyle(Color.brand).lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            }
            if let selected, domain.contains(selected) { RuleMark(x: .value("Tag", selected)).foregroundStyle(Color.dot).lineStyle(StrokeStyle(lineWidth: 1)) }
        }
        .chartYScale(domain: low...high)
        .chartXScale(domain: domain)
        .chartXSelection(value: $selected)
        .chartXAxis { AxisMarks(values: .automatic(desiredCount: 4)) { AxisValueLabel(format: .dateTime.day().month(.abbreviated).locale(Format.german)) } }
        .chartYAxis { valueAxis() }
        .frame(height: 110)
    }
}

private struct Records: View {
    let log: TrainingLog
    @State private var showsAll = false

    var body: some View {
        let all = log.bestSets
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("Persönliche Rekorde")
            ForEach(all.prefix(showsAll ? .max : 5)) { r in
                NavigationLink { ExerciseDetail(id: r.exerciseID, name: r.name, kind: r.kind) } label: { LinkRow(title: r.name, detail: "\(r.set.text(r.kind)) · \(Format.day(r.date))", symbol: "trophy") }.buttonStyle(.plain)
                Divider()
            }
            if all.count > 5 { Button(showsAll ? "Weniger zeigen" : "Alle \(all.count) zeigen") { withAnimation { showsAll.toggle() } }.frame(maxWidth: .infinity, minHeight: 48) }
        }
        .card(padding: 10)
    }
}
