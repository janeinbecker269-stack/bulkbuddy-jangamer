import BulkBuddyCore
import SwiftData
import SwiftUI

struct OnboardingView: View {
    @Environment(\.modelContext) private var context
    @Environment(AppModel.self) private var app
    @State private var calculated: Calculated?

    struct Calculated: Hashable {
        let profile: Profile
        let kg: Double
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    GoalRing(share: 0.8, width: 8)
                        .overlay { Image(systemName: "arrow.up").font(.title2.weight(.heavy)).foregroundStyle(Color.brand).dynamicTypeSize(.large) }
                        .frame(width: 64, height: 64).accessibilityHidden(true)
                    Text("Wie viel musst du essen?").font(.largeTitle.bold())
                    Text("Ein paar Angaben, dann rechnet BulkBuddy dein Tagesziel aus. Alles bleibt auf diesem iPhone.").foregroundStyle(Color.muted)
                    BodyForm(profile: nil, kg: nil, submit: "Ziel berechnen") { calculated = Calculated(profile: $0, kg: $1) }
                    BackupImportButton(title: "Ich habe schon ein Backup")
                }
                .padding(Space.page)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.background)
            .navigationDestination(item: $calculated) { result($0) }
        }
        .foregroundStyle(Color.ink)
        .noticeOverlay()
    }

    private func result(_ r: Calculated) -> some View {
        let year = Day.today.year
        return ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Dein Tagesziel").font(.largeTitle.bold())
                Text("Du verbrauchst geschätzt etwa **\(Format.whole(GoalCalculator.maintenance(r.profile, kg: r.kg, year: year))) kcal** am Tag. Daraus ergibt sich dieses Ziel. Du kannst es anpassen.")
                GoalForm(targets: GoalCalculator.targets(r.profile, kg: r.kg, year: year), submit: "Los geht’s") { targets in
                    app.write(context) {
                        try context.setProfile(r.profile)
                        try context.setWeight(r.kg, on: .today)
                        try context.setGoal(targets, from: .today)
                    }
                }
                .card()
                Text("Das ist ein Schätzwert (Formel: Mifflin-St Jeor) und kein ärztlicher Rat. Ob er stimmt, zeigt dir nach zwei bis drei Wochen die Waage.")
                    .font(.footnote).foregroundStyle(Color.muted)
            }
            .padding(Space.page)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.background)
    }
}
