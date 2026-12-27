import BulkBuddyCore
import SwiftUI

/// Plan mit Startknopf. Antippen der Zeile zeigt die Übungen.
struct PlanRow: View {
    let plan: TrainingPlan
    let isTemplate: Bool
    @Environment(TrainingStore.self) private var training

    var body: some View {
        HStack(spacing: 8) {
            NavigationLink { PlanDetail(plan: plan, isTemplate: isTemplate) } label: {
                LinkRow(title: plan.name, detail: plan.hint ?? Format.count(plan.exercises.count, "Übung", "Übungen"))
            }
            .buttonStyle(.plain)
            if training.active == nil {
                Button { training.start(plan) } label: {
                    Image(systemName: "play.fill").font(.footnote).foregroundStyle(Color.brandDark)
                        .frame(width: 44, height: 44).background(Color.tintSoft, in: .circle)
                }
                .accessibilityLabel("\(plan.name) starten")
            }
        }
    }
}

private struct PlanDetail: View {
    let plan: TrainingPlan
    let isTemplate: Bool
    @Environment(TrainingStore.self) private var training
    @Environment(\.dismiss) private var dismiss
    @State private var editing: TrainingPlan?
    @State private var asksDelete = false

    var body: some View {
        // Nach dem Bearbeiten den gespeicherten Stand zeigen.
        let plan = isTemplate ? plan : training.plans.first { $0.id == self.plan.id } ?? self.plan
        ScrollView {
            VStack(spacing: 14) {
                Button("Training starten") { training.start(plan) }.buttonStyle(.big).disabled(training.active != nil || plan.exercises.isEmpty)
                if training.active != nil { Text("Beende zuerst dein laufendes Training.").note() }
                VStack(spacing: 0) {
                    ForEach(Array(plan.exercises.enumerated()), id: \.offset) { i, x in
                        NavigationLink { ExerciseDetail(id: x.exerciseId, name: x.name, kind: x.kind) } label: {
                            LinkRow(title: x.name, detail: (training.exercise(x.exerciseId).map { "\($0.muscle.rawValue) · " } ?? "") + x.target)
                        }
                        .buttonStyle(.plain)
                        if i < plan.exercises.count - 1 { Divider() }
                    }
                    if plan.exercises.isEmpty { Text("Noch keine Übungen").foregroundStyle(Color.muted).frame(minHeight: 48) }
                }
                .card(padding: 10)
                Button(isTemplate ? "Kopieren und anpassen" : "Bearbeiten") {
                    editing = isTemplate ? TrainingPlan(id: UUID().uuidString, name: plan.name, exercises: plan.exercises) : plan
                }
                .buttonStyle(.soft)
                if !isTemplate { Button("Plan löschen", role: .destructive) { asksDelete = true }.foregroundStyle(.red).frame(minHeight: 44) }
            }
            .padding(16)
        }
        .foregroundStyle(Color.ink)
        .background(Color.background)
        .navigationTitle(plan.name).navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editing) { PlanEditor(plan: $0) }
        .confirmationDialog("\(plan.name) löschen?", isPresented: $asksDelete, titleVisibility: .visible) {
            Button("Löschen", role: .destructive) {
                dismiss()
                training.delete(plan)
            }
        } message: { Text("Deine vergangenen Trainings bleiben erhalten.") }
    }
}

extension TrainingPlan.Item {
    /// "3 Sätze · 8 bis 12 Wdh."
    var target: String {
        let count = Format.count(sets, "Satz", "Sätze")
        guard kind == .weight || kind == .body else { return count }
        return "\(count) · \(repsLow == repsHigh ? "\(repsLow)" : "\(repsLow) bis \(repsHigh)") Wdh."
    }
}

struct PlanEditor: View {
    @State var plan: TrainingPlan
    @Environment(TrainingStore.self) private var training
    @Environment(\.dismiss) private var dismiss
    @State private var isPicking = false

    var body: some View {
        NavigationStack {
            List {
                Section { TextField("Name, z. B. Push", text: $plan.name).accessibilityLabel("Name des Plans").submitLabel(.done) }
                Section {
                    ForEach($plan.exercises, id: \.exerciseId) { $item in PlanItemRow(item: $item) }
                        .onMove { plan.exercises.move(fromOffsets: $0, toOffset: $1) }
                        .onDelete { plan.exercises.remove(atOffsets: $0) }
                    Button("Übung hinzufügen", systemImage: "plus") { isPicking = true }
                } header: { Text("Übungen").textCase(nil) } footer: {
                    if plan.exercises.count > 1 { Text("Halte eine Übung gedrückt, um sie zu verschieben. Nach links wischen entfernt sie.") }
                }
                if plan.exercises.count > 1 {
                    Button("Nach Muskelgruppe sortieren", systemImage: "arrow.up.arrow.down") {
                        withAnimation { plan.sortByMuscle { training.exercise($0)?.muscle } }
                    }
                }
            }
            .scrollDismissesKeyboard(.immediately)
            .scrollContentBackground(.hidden)
            .background(Color.background)
            .navigationTitle(training.plans.contains { $0.id == plan.id } ? "Plan bearbeiten" : "Neuer Plan").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Speichern") {
                        plan.name = trimmed
                        if training.save(plan) { dismiss() }
                    }
                    .disabled(trimmed.isEmpty || plan.exercises.isEmpty)
                }
            }
            .sheet(isPresented: $isPicking) {
                ExercisePicker(hidden: Set(plan.exercises.map(\.exerciseId))) { picked in
                    plan.exercises += picked.map { .init(exerciseId: $0.id, name: $0.name, kind: $0.kind) }
                }
            }
        }
        .foregroundStyle(Color.ink)
        .interactiveDismissDisabled(!plan.exercises.isEmpty)
    }

    private var trimmed: String { String(plan.name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80)) }
}

private struct PlanItemRow: View {
    @Binding var item: TrainingPlan.Item

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(item.name).font(.body.weight(.medium))
            Stepper(Format.count(item.sets, "Satz", "Sätze"), value: $item.sets, in: 1...12).frame(minHeight: 44)
            if item.kind == .weight || item.kind == .body {
                Stepper("Von \(item.repsLow) Wdh.", value: Binding(get: { item.repsLow }, set: { item.repsLow = $0; item.repsHigh = max(item.repsHigh, $0) }), in: 1...50).frame(minHeight: 44)
                Stepper("Bis \(item.repsHigh) Wdh.", value: Binding(get: { item.repsHigh }, set: { item.repsHigh = $0; item.repsLow = min(item.repsLow, $0) }), in: 1...50).frame(minHeight: 44)
            }
        }
        .font(.subheadline)
        .padding(.vertical, 4)
    }
}
