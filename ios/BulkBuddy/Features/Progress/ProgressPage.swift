import BulkBuddyCore
import SwiftData
import SwiftUI

struct ProgressPage: View {
    @Environment(\.modelContext) private var context
    @Environment(AppModel.self) private var app
    @Query(sort: \WeightRecord.day) private var weights: [WeightRecord]
    @State private var kg: Double?
    @State private var date = Date.now
    @State private var showsAll = false
    @State private var showsTraining = false

    var body: some View {
        let values = weights.map(\.value)
        let points = WeightTrend.points(values)
        NavigationStack {
            ScrollView {
                VStack(spacing: Space.cards) {
                    Picker("Bereich", selection: $showsTraining) { Text("Gewicht").tag(false); Text("Training").tag(true) }.pickerStyle(.segmented)
                    if showsTraining {
                        TrainingStats(weights: points)
                    } else {
                        entry(last: points.last)
                        if let last = points.last {
                            trend(points, last: last, rate: WeightTrend.weeklyRate(values))
                            history(points)
                        }
                    }
                }
                .padding(Space.page)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.background)
            .navigationTitle("Fortschritt")
            .solidBar(largeTitle: true)
            .keyboardDone()
        }
        .foregroundStyle(Color.ink)
    }

    private func entry(last: TrendPoint?) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            AdaptiveRow(alignment: .center) {
                Text("Neue Messung").font(.headline).frame(maxWidth: .infinity, alignment: .leading)
                DatePicker("Datum der Messung", selection: $date, in: ...Date.now, displayedComponents: .date).labelsHidden()
            }
            AdaptiveRow(alignment: .bottom) {
                NumberField(title: "Gewicht", unit: "kg", value: $kg, range: 35...250)
                Button("Speichern") {
                    guard let kg else { return }
                    if app.write(context, { try context.setWeight(kg, on: Day(date)) }) {
                        app.show("\(Format.kg(kg)) kg gespeichert")
                        self.kg = nil
                        date = .now
                    }
                }
                .buttonStyle(.big).disabled(kg == nil)
            }
        }
        .card()
    }

    private func trend(_ points: [TrendPoint], last: TrendPoint, rate: Double?) -> some View {
        let gain = WeightTrend.sensibleGain(kg: last.average)
        return VStack(alignment: .leading, spacing: 14) {
            AdaptiveRow {
                Stat(title: "7-Tage-Schnitt", value: "\(Format.kg(last.average)) kg")
                Stat(title: "Tempo pro Woche", value: rate.map { "\(Format.signed($0)) kg" } ?? "–")
            }
            if points.count >= 2 {
                WeightChart(points: points)
            } else {
                Text("Ab der zweiten Messung siehst du hier deinen Verlauf.").foregroundStyle(Color.muted).frame(maxWidth: .infinity).padding(.vertical, 20)
            }
            Text(rate == nil
                ? "Das Tempo erscheint nach 5 Messungen über mindestens 10 Tage. Am besten morgens nüchtern wiegen."
                : "Beim Muskelaufbau gelten etwa \(Format.signed(gain.lowerBound)) bis \(Format.signed(gain.upperBound)) kg pro Woche als sinnvoll.")
                .font(.footnote).foregroundStyle(Color.muted)
        }
        .card()
    }

    private func history(_ points: [TrendPoint]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Einträge").font(.headline).padding(.bottom, 6)
            ForEach(points.reversed().prefix(showsAll ? .max : 7)) { p in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(Format.kg(p.kg)) kg").fontWeight(.semibold).monospacedDigit()
                        Text(Format.day(p.date)).font(.subheadline).foregroundStyle(Color.muted)
                    }
                    Spacer()
                    Button { remove(p) } label: { Image(systemName: "trash").foregroundStyle(Color.muted).frame(width: 44, height: 44) }
                        .buttonStyle(.row)
                        .accessibilityLabel("Eintrag vom \(Format.day(p.date)) löschen")
                }
                .padding(.vertical, 4)
                Divider()
            }
            if points.count > 7 {
                Button(showsAll ? "Weniger zeigen" : "Alle \(points.count) zeigen") { withAnimation { showsAll.toggle() } }
                    .buttonStyle(.textLink)
            }
        }
        .card()
    }

    private func remove(_ p: TrendPoint) {
        guard let record = weights.first(where: { $0.day == p.date.number }), app.write(context, { context.delete(record) }) else { return }
        app.show("Messung gelöscht") { app.write(context) { try context.setWeight(p.kg, on: p.date) } }
    }
}
