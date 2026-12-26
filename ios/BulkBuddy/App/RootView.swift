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
    @Environment(AppModel.self) private var app
    @Environment(TrainingStore.self) private var training

    var body: some View {
        @Bindable var app = app
        @Bindable var training = training
        TabView(selection: $app.tab) {
            Tab("Heute", systemImage: "house", value: AppTab.today) { TodayView() }
            Tab("Training", systemImage: "dumbbell", value: AppTab.training) { TrainingHome() }
            Tab("Fortschritt", systemImage: "chart.line.uptrend.xyaxis", value: AppTab.progress) { ProgressPage() }
            Tab("Profil", systemImage: "person", value: AppTab.profile) { ProfileView() }
        }
        .noticeOverlay(isEnabled: !training.showsActive)
        .fullScreenCover(isPresented: $training.showsActive) { ActiveWorkoutView().tint(.brand) }
    }
}
