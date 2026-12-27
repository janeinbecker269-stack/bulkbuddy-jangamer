import BulkBuddyCore
import SwiftUI

/// Übungsdatenbank zum Nachschlagen.
struct ExerciseLibrary: View {
    @State private var editing: Exercise?

    var body: some View {
        ExerciseList(hidden: []) { e in
            NavigationLink { ExerciseDetail(id: e.id, name: e.name, kind: e.kind) } label: { ExerciseRow(exercise: e) }
        } onCreate: { editing = .draft(name: $0) }
        .navigationTitle("Übungen").navigationBarTitleDisplayMode(.inline)
        .foregroundStyle(Color.ink)
        .sheet(item: $editing) { OwnExerciseForm(exercise: $0) }
    }
}

/// Eine oder mehrere Übungen auswählen.
struct ExercisePicker: View {
    let hidden: Set<String>
    let onAdd: ([Exercise]) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var picked: [Exercise] = []
    @State private var editing: Exercise?

    var body: some View {
        NavigationStack {
            ExerciseList(hidden: hidden) { e in
                let isOn = picked.contains { $0.id == e.id }
                Button { if isOn { picked.removeAll { $0.id == e.id } } else { picked.append(e) } } label: {
                    HStack {
                        ExerciseRow(exercise: e)
                        Spacer(minLength: 8)
                        Image(systemName: isOn ? "checkmark.circle.fill" : "circle").font(.title3).foregroundStyle(isOn ? Color.brand : Color.dot)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.row)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            } onCreate: { editing = .draft(name: $0) }
            .navigationTitle("Übung hinzufügen").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } } }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if !picked.isEmpty {
                    Button("\(Format.count(picked.count, "Übung", "Übungen")) hinzufügen") {
                        onAdd(picked)
                        dismiss()
                    }
                    .buttonStyle(.big).padding(.horizontal, Space.page).padding(.vertical, 10).background(Color.background)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.snappy, value: picked.isEmpty)
        }
        .foregroundStyle(Color.ink)
        .sheet(item: $editing) { OwnExerciseForm(exercise: $0) { picked.append($0) } }
    }
}

extension Exercise {
    static func draft(name: String) -> Exercise { Exercise(id: "own-\(UUID().uuidString)", name: name, muscle: .chest, kind: .weight) }
}

private struct ExerciseRow: View {
    let exercise: Exercise

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(exercise.name)
            Text([exercise.muscle.rawValue, exercise.equipment, exercise.isOwn ? "Eigene" : nil].compactMap(\.self).joined(separator: " · ")).font(.subheadline).foregroundStyle(Color.muted)
        }
    }
}

/// Suche und Filter nach Muskelgruppe. Ohne Suchwort stehen die Übungen nach Muskelgruppen sortiert.
private struct ExerciseList<Row: View>: View {
    let hidden: Set<String>
    @ViewBuilder let row: (Exercise) -> Row
    let onCreate: (String) -> Void
    @Environment(TrainingStore.self) private var training
    @State private var query = ""
    @State private var muscle: Muscle?

    var body: some View {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let found = training.find(text, muscle: muscle).filter { !hidden.contains($0.id) }
        List {
            Section {
                ChipRow(options: [nil] + Muscle.allCases.map(Optional.some), selection: .some(muscle), title: { $0?.rawValue ?? "Alle" }) { muscle = $0 }
                    .listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
            }
            if text.isEmpty {
                ForEach(Muscle.allCases) { m in
                    let group = found.filter { $0.muscle == m }
                    if !group.isEmpty { ListSection(m.rawValue) { ForEach(group) { row($0) } } }
                }
            } else if !found.isEmpty {
                ListSection { ForEach(found) { row($0) } }
            } else {
                ListSection { Text("Nichts zu „\(text)“ gefunden.").foregroundStyle(Color.muted) }
            }
            ListSection { Button("Eigene Übung anlegen", systemImage: "plus") { onCreate(String(text.prefix(80))) } }
        }
        .pageList()
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Übung suchen")
        .autocorrectionDisabled()
    }
}

struct OwnExerciseForm: View {
    @State var exercise: Exercise
    var onSave: (Exercise) -> Void = { _ in }
    @Environment(TrainingStore.self) private var training
    @Environment(\.dismiss) private var dismiss
    @State private var equipment = ""
    @State private var info = ""

    var body: some View {
        NavigationStack {
            Form {
                ListSection {
                    TextField("Name", text: $exercise.name).accessibilityLabel("Name der Übung")
                    Picker("Muskelgruppe", selection: $exercise.muscle) { ForEach(Muscle.allCases) { Text($0.rawValue).tag($0) } }
                    Picker("Eintragen", selection: $exercise.kind) { ForEach(ExerciseKind.allCases, id: \.self) { Text($0.title).tag($0) } }
                }
                ListSection("Optional") {
                    TextField("Gerät, z. B. Kabelzug", text: $equipment)
                    TextField("Beschreibung", text: $info, axis: .vertical).lineLimit(2...6)
                }
            }
            .pageList()
            .navigationTitle("Eigene Übung").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Speichern") {
                        func clean(_ s: String, _ limit: Int) -> String { String(s.trimmingCharacters(in: .whitespacesAndNewlines).prefix(limit)) }
                        var e = exercise
                        e.name = clean(e.name, 80)
                        (e.equipment, e.info) = (clean(equipment, 80), clean(info, 500))
                        if e.equipment?.isEmpty == true { e.equipment = nil }
                        if e.info?.isEmpty == true { e.info = nil }
                        if training.save(e) {
                            onSave(e)
                            dismiss()
                        }
                    }
                    .disabled(exercise.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear { (equipment, info) = (exercise.equipment ?? "", exercise.info ?? "") }
        }
        .foregroundStyle(Color.ink)
    }
}
