import BulkBuddyCore
import SwiftUI

/// Alles zu einer Übung: Bestwerte, Diagramme, Vergleich, Beschreibung.
struct ExerciseDetail: View {
    let id: String
    let name: String
    let kind: ExerciseKind
    @Environment(TrainingStore.self) private var training
    @Environment(\.dismiss) private var dismiss
    @State private var editing: Exercise?
    @State private var asksDelete = false

    var body: some View {
        let info = training.exercise(id)
        let sessions = training.log.sessions(of: id)
        ScrollView {
            VStack(spacing: 14) {
                if let best = training.log.bestSets.first(where: { $0.exerciseID == id }) {
                    BestCard(best: best, sessions: sessions)
                    ProgressCard(sessions: sessions)
                    if sessions.count >= 2 { CompareCard(sessions: sessions) }
                } else {
                    Text("Noch nicht trainiert. Nach dem ersten Training siehst du hier deinen Verlauf.").foregroundStyle(Color.muted).card()
                }
                if let info { about(info) }
                if !sessions.isEmpty { SessionList(sessions: sessions) }
            }
            .padding(16)
        }
        .foregroundStyle(Color.ink)
        .background(Color.background)
        .navigationTitle(info?.name ?? name).navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let info, info.isOwn {
                ToolbarItem(placement: .primaryAction) {
                    Menu("Optionen", systemImage: "ellipsis.circle") {
                        Button("Bearbeiten", systemImage: "pencil") { editing = info }
                        Button("Löschen", systemImage: "trash", role: .destructive) { asksDelete = true }
                    }
                }
            }
        }
        .sheet(item: $editing) { OwnExerciseForm(exercise: $0) }
        .confirmationDialog("Übung löschen?", isPresented: $asksDelete, titleVisibility: .visible) {
            Button("Löschen", role: .destructive) {
                dismiss()
                if let info { training.delete(info) }
            }
        } message: { Text("Deine vergangenen Trainings bleiben erhalten.") }
    }

    private func about(_ e: Exercise) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Ausführung").font(.headline)
            if let text = e.info { Text(text) }
            Text(["Trainiert \(e.muscle.rawValue)", e.secondary.isEmpty ? nil : "dazu \(e.secondary.map(\.rawValue).joined(separator: ", "))"].compactMap(\.self).joined(separator: ", ")).font(.subheadline).foregroundStyle(Color.muted)
            if let equipment = e.equipment { Text("Gerät: \(equipment)").font(.subheadline).foregroundStyle(Color.muted) }
            if let other = e.alternative.flatMap({ training.exercise($0) }) {
                Divider()
                NavigationLink { ExerciseDetail(id: other.id, name: other.name, kind: other.kind) } label: {
                    HStack {
                        Text("Alternative: \(other.name)").fontWeight(.medium).foregroundStyle(Color.brand).multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                    }
                    .frame(minHeight: 44).contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
        .card()
    }
}

private struct BestCard: View {
    let best: RecordEntry
    let sessions: [ExerciseSession]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                Stat(title: "Bester Satz", value: best.set.text(best.kind))
                if let max = sessions.compactMap(\.estimatedMax).max() { Stat(title: "1RM geschätzt", value: "\(Format.whole(max)) kg") }
            }
            Text("Aufgestellt: \(Format.day(best.date)) · \(Format.count(sessions.count, "Training", "Trainings"))").font(.subheadline).foregroundStyle(Color.muted)
        }
        .card()
    }
}

/// Was sich im Diagramm zeigen lässt, je nach Art der Übung.
private enum Metric: String, CaseIterable {
    case kg = "Gewicht", reps = "Wdh.", volume = "Volumen", max = "1RM", time = "Zeit", distance = "Strecke"

    static func available(_ sessions: [ExerciseSession]) -> [Metric] {
        allCases.filter { m in sessions.contains { (m.value($0) ?? 0) > 0 } }
    }

    func value(_ s: ExerciseSession) -> Double? {
        switch self {
        case .kg: s.kind == .cardio ? nil : s.topKg
        case .reps: s.kind == .weight || s.kind == .body ? s.totalAmount : nil
        case .volume: s.kind == .weight ? s.volume : nil
        case .max: s.estimatedMax
        case .time: s.kind == .time || s.kind == .cardio ? s.totalAmount : nil
        case .distance: s.kind == .cardio ? s.totalKm : nil
        }
    }

    func caption(_ kind: ExerciseKind) -> String {
        switch self {
        case .kg: "Gewicht im besten Satz in kg"
        case .reps: "Wiederholungen aller Sätze"
        case .volume: "Volumen aller Sätze in kg"
        case .max: "Geschätztes Maximum für 1 Wdh. in kg"
        case .time: kind == .cardio ? "Minuten" : "Sekunden aller Sätze"
        case .distance: "Kilometer"
        }
    }

    func text(_ v: Double, _ kind: ExerciseKind) -> String {
        switch self {
        case .kg, .max: "\(Format.decimal(v)) kg"
        case .reps: "\(Format.whole(v)) Wdh."
        case .volume: "\(Format.whole(v)) kg"
        case .time: "\(Format.decimal(v)) \(kind == .cardio ? "Min." : "Sek.")"
        case .distance: "\(Format.decimal(v)) km"
        }
    }
}

private struct ProgressCard: View {
    let sessions: [ExerciseSession]
    @State private var metric: Metric?
    @State private var range = ChartRange.quarter

    var body: some View {
        let options = Metric.available(sessions)
        if let metric = metric.flatMap({ options.contains($0) ? $0 : nil }) ?? options.first {
            let last = sessions.last!.date
            let kind = sessions.last!.kind
            let all = sessions.compactMap { s in metric.value(s).map { ChartPoint(id: s.id, date: s.date, value: $0) } }
            let points = range == .all ? all : all.filter { $0.date.number > last.number - range.days }
            VStack(alignment: .leading, spacing: 12) {
                Text("Entwicklung").font(.headline)
                if options.count > 1 {
                    Picker("Wert", selection: Binding(get: { metric }, set: { self.metric = $0 })) { ForEach(options, id: \.self) { Text($0.rawValue) } }.pickerStyle(.segmented)
                }
                if points.count >= 2 {
                    ValueChart(points: points, format: { metric.text($0, kind) }, caption: metric.caption(kind))
                } else {
                    Text(all.count >= 2 ? "In diesem Zeitraum gibt es nur ein Training." : "Ab dem zweiten Training siehst du hier deinen Verlauf.")
                        .foregroundStyle(Color.muted).frame(maxWidth: .infinity, minHeight: 100)
                }
                Picker("Zeitraum", selection: $range) { ForEach(ChartRange.allCases, id: \.self) { Text($0.rawValue) } }.pickerStyle(.segmented)
            }
            .card()
        }
    }
}

/// Zwei Trainings derselben Übung nebeneinander.
private struct CompareCard: View {
    let sessions: [ExerciseSession]
    @State private var leftID: String?
    @State private var rightID: String?

    var body: some View {
        let right = sessions.first { $0.id == rightID } ?? sessions.last!
        let left = sessions.first { $0.id == leftID } ?? sessions.last { $0.id != right.id }!
        VStack(alignment: .leading, spacing: 10) {
            Text("Vergleich").font(.headline)
            HStack(spacing: 8) {
                picker("Früheres Training", left) { leftID = $0 }
                picker("Späteres Training", right) { rightID = $0 }
            }
            ForEach(0..<max(left.sets.count, right.sets.count), id: \.self) { i in
                HStack(spacing: 8) {
                    cell(left, i).foregroundStyle(Color.muted)
                    cell(right, i).fontWeight(.semibold)
                }
                .monospacedDigit()
                .accessibilityElement(children: .combine)
                Divider()
            }
            if left.volume > 0 || right.volume > 0 {
                HStack(spacing: 8) {
                    Text("\(Format.whole(left.volume)) kg Volumen").foregroundStyle(Color.muted).frame(maxWidth: .infinity, alignment: .leading)
                    Text("\(Format.whole(right.volume)) kg Volumen").fontWeight(.semibold).frame(maxWidth: .infinity, alignment: .leading)
                }
                .font(.subheadline)
            }
            ComparisonLine(comparison: TrainingLog.compare(right, with: left), kind: right.kind)
        }
        .card()
    }

    private func cell(_ s: ExerciseSession, _ i: Int) -> some View {
        Text(i < s.sets.count ? s.sets[i].text(s.kind) : "–").frame(maxWidth: .infinity, alignment: .leading)
    }

    private func picker(_ title: String, _ current: ExerciseSession, pick: @escaping (String) -> Void) -> some View {
        Menu {
            Picker(title, selection: Binding(get: { current.id }, set: { pick($0) })) { ForEach(sessions.reversed()) { Text(Format.day($0.date)).tag($0.id) } }
        } label: {
            HStack(spacing: 4) {
                Text(Format.day(current.date)).lineLimit(1).minimumScaleFactor(0.8)
                Image(systemName: "chevron.up.chevron.down").font(.caption2)
            }
            .font(.subheadline.weight(.medium)).foregroundStyle(Color.brandDark)
            .frame(maxWidth: .infinity, minHeight: 44).background(Color.tintSoft, in: .rect(cornerRadius: 12))
        }
        .accessibilityLabel(title).accessibilityValue(Format.day(current.date))
    }
}

private struct SessionList: View {
    let sessions: [ExerciseSession]
    @State private var showsAll = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Bisherige Trainings").font(.headline).padding(.bottom, 6)
            ForEach(sessions.reversed().prefix(showsAll ? .max : 5)) { s in
                VStack(alignment: .leading, spacing: 2) {
                    Text(Format.day(s.date)).font(.subheadline).foregroundStyle(Color.muted)
                    Text(Format.sets(s.sets, s.kind)).monospacedDigit()
                }
                .padding(.vertical, 8)
                .accessibilityElement(children: .combine)
                Divider()
            }
            if sessions.count > 5 {
                Button(showsAll ? "Weniger zeigen" : "Alle \(sessions.count) zeigen") { withAnimation { showsAll.toggle() } }.frame(maxWidth: .infinity, minHeight: 48)
            }
        }
        .card()
    }
}
