import SwiftData
import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var app
    @Query private var goals: [GoalRecord]

    var body: some View {
        ZStack {
            Color.background.ignoresSafeArea()
            if app.catalogFailed {
                ContentUnavailableView("Die Lebensmittel fehlen", systemImage: "exclamationmark.triangle", description: Text("Installiere BulkBuddy bitte neu. Sichere vorher deine Daten."))
            } else if app.catalog == nil {
                ProgressView()
            } else if goals.isEmpty {
                OnboardingView()
            } else {
                MainTabs()
            }
        }
        .task { await app.loadCatalog() }
    }
}

struct MainTabs: View {
    var body: some View {
        TabView {
            Tab("Heute", systemImage: "house") { TodayView() }
            Tab("Fortschritt", systemImage: "chart.line.uptrend.xyaxis") { ProgressPage() }
            Tab("Profil", systemImage: "person") { ProfileView() }
        }
        .noticeOverlay()
    }
}
