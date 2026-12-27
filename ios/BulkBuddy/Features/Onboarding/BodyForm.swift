import BulkBuddyCore
import SwiftUI

/// Körperdaten und Ziel, genutzt beim ersten Start und beim späteren Neuberechnen.
struct BodyForm: View {
    let submit: String
    let onSubmit: (Profile, Double) -> Void

    @State private var sex: Sex
    @State private var birthYear: Double?
    @State private var height: Double?
    @State private var kg: Double?
    @State private var activity: Activity
    @State private var pace: Pace
    private let year = Day.today.year

    init(profile: Profile?, kg: Double?, submit: String, onSubmit: @escaping (Profile, Double) -> Void) {
        self.submit = submit
        self.onSubmit = onSubmit
        _sex = State(initialValue: profile?.sex ?? .m)
        _birthYear = State(initialValue: profile.map { Double($0.birthYear) })
        _height = State(initialValue: profile?.heightCm)
        _kg = State(initialValue: kg)
        _activity = State(initialValue: profile?.activity ?? .medium)
        _pace = State(initialValue: profile?.pace ?? .calm)
    }

    private var result: (Profile, Double)? {
        guard let birthYear, birthYear == birthYear.rounded(), let height, let kg else { return nil }
        return (Profile(sex: sex, birthYear: Int(birthYear), heightCm: height, activity: activity, pace: pace), kg)
    }

    var body: some View {
        VStack(spacing: Space.cards) {
            VStack(alignment: .leading, spacing: 16) {
                ChoiceCards(title: "Geschlecht (für die Formel)", options: Sex.allCases, selection: $sex, isSideBySide: true) { ($0.title, nil) }
                AdaptiveRow(spacing: 10) {
                    NumberField(title: "Geburtsjahr", value: $birthYear, range: Double(year - 90)...Double(year - GoalCalculator.minimumAge))
                    NumberField(title: "Größe", unit: "cm", value: $height, range: 120...230)
                    NumberField(title: "Gewicht", unit: "kg", value: $kg, range: 35...250)
                }
            }
            .card()
            ChoiceCards(title: "Wie aktiv bist du?", options: Activity.allCases, selection: $activity) { ($0.title, $0.detail) }.card()
            ChoiceCards(title: "Was ist dein Ziel?", options: [Pace.calm, .fast, .hold], selection: $pace) { ($0.title, $0.detail) }.card()
            Button(submit) { if let result { onSubmit(result.0, result.1) } }
                .buttonStyle(.big)
                .disabled(result == nil)
            if result == nil {
                Text("Bitte Geburtsjahr, Größe und Gewicht ausfüllen. Die Formel gilt nur für Erwachsene ab \(GoalCalculator.minimumAge).")
                    .font(.footnote).foregroundStyle(Color.muted).multilineTextAlignment(.center)
            }
        }
        .keyboardDone()
    }
}

struct GoalForm: View {
    let submit: String
    let onSubmit: (Targets) -> Void
    @State private var kcal: Double?
    @State private var p: Double?
    @State private var c: Double?
    @State private var f: Double?

    init(targets: Targets, submit: String, onSubmit: @escaping (Targets) -> Void) {
        self.submit = submit
        self.onSubmit = onSubmit
        _kcal = State(initialValue: targets.kcal)
        _p = State(initialValue: targets.p)
        _c = State(initialValue: targets.c)
        _f = State(initialValue: targets.f)
    }

    private var targets: Targets? {
        guard let kcal, let p, let c, let f else { return nil }
        return Targets(kcal: kcal, p: p, f: f, c: c)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            NumberField(title: "Kalorien", unit: "kcal", value: $kcal, range: 1200...8000)
            AdaptiveRow(spacing: 10) {
                NumberField(title: "Protein", unit: "g", value: $p, range: 20...400)
                NumberField(title: "Kohlenh.", unit: "g", value: $c, range: 0...1500)
                NumberField(title: "Fett", unit: "g", value: $f, range: 20...400)
            }
            if let t = targets, abs(t.kcalFromMacros - t.kcal) > t.kcal * 0.05 {
                Text("Deine Makros ergeben zusammen \(Format.whole(t.kcalFromMacros)) kcal, dein Kalorienziel ist \(Format.whole(t.kcal)) kcal.").note()
            }
            Button(submit) { if let targets { onSubmit(targets) } }.buttonStyle(.big).disabled(targets == nil)
        }
        .keyboardDone()
    }
}
