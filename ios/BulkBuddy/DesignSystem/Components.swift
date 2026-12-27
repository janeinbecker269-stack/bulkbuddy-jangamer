import BulkBuddyCore
import SwiftUI

struct CalorieRing: View {
    let eaten: Double
    let goal: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let left = goal - eaten
        ZStack {
            Circle().stroke(Color.tintSoft, lineWidth: 12)
            Circle()
                .trim(from: 0, to: goal > 0 ? min(1, max(0, eaten / goal)) : 0)
                .stroke(Color.brand, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .opacity(eaten > 0 ? 1 : 0)
            VStack(spacing: 2) {
                Text(Format.whole(abs(left)))
                    .font(.title.bold())
                    .contentTransition(.numericText(value: left))
                Text(left >= 0 ? "kcal übrig" : "kcal drüber").font(.footnote).foregroundStyle(Color.muted)
            }
            .lineLimit(1).minimumScaleFactor(0.6).padding(16)
        }
        .aspectRatio(1, contentMode: .fit)
        .animation(reduceMotion ? nil : .smooth(duration: 0.6), value: eaten)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(Format.whole(abs(left))) \(left >= 0 ? "Kilokalorien übrig" : "Kilokalorien über dem Ziel")")
    }
}

struct MacroBar: View {
    let title: String
    let value: Double
    let goal: Double
    /// Immer zweizeilig, damit mehrere Balken nebeneinander gleich aussehen
    var isStacked = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Group {
                if isStacked { stacked } else {
                    ViewThatFits(in: .horizontal) {
                        HStack { label; Spacer(minLength: 8); amount }
                        stacked
                    }
                }
            }
            .font(.subheadline)
            GeometryReader { geo in
                Capsule().fill(Color.tintSoft)
                    .overlay(alignment: .leading) {
                        Capsule().fill(Color.brand).frame(width: geo.size.width * (goal > 0 ? min(1, max(0, value / goal)) : 0))
                    }
            }
            .frame(height: 8)
            .animation(reduceMotion ? nil : .smooth(duration: 0.6), value: value)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title): \(Format.whole(value)) von \(Format.whole(goal)) Gramm")
    }

    private var stacked: some View { VStack(alignment: .leading, spacing: 0) { label; amount.minimumScaleFactor(0.8) } }
    private var label: some View { Text(title).lineLimit(1) }
    private var amount: some View {
        (Text(Format.whole(value)).bold() + Text(" / \(Format.whole(goal)) g").foregroundStyle(Color.muted)).lineLimit(1)
    }
}

/// Reines Zahlenfeld mit deutschem Komma. Der Wert ist nil, solange die Eingabe leer oder ungültig ist.
struct DecimalField: View {
    let label: String
    @Binding var value: Double?
    let range: ClosedRange<Double>
    @Binding var showsError: Bool
    var focused: FocusState<Bool>.Binding
    @State private var text = ""

    var body: some View {
        TextField("", text: $text)
            .keyboardType(.decimalPad)
            .focused(focused)
            .accessibilityLabel(label)
            .onAppear { if let value { text = NumberInput.text(value) } }
            .onChange(of: text) {
                let n = NumberInput.parse(text).flatMap { range.contains($0) ? $0 : nil }
                if n != value { value = n }
                if n != nil || text.isEmpty { showsError = false }
            }
            .onChange(of: value) {
                // Änderung von außen, z. B. über einen Portions-Knopf oder geleert nach dem Speichern.
                let typed = NumberInput.parse(text)
                if let value {
                    if typed != value { text = NumberInput.text(value) }
                } else if let typed, range.contains(typed) { text = "" }
            }
            .onChange(of: focused.wrappedValue) { if !focused.wrappedValue { showsError = value == nil && !text.isEmpty } }
    }
}

/// Zahleneingabe mit Beschriftung und Fehlerhinweis für Formulare.
struct NumberField: View {
    let title: String
    var unit = ""
    @Binding var value: Double?
    let range: ClosedRange<Double>

    @State private var showsError = false
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.subheadline.weight(.medium)).lineLimit(1).minimumScaleFactor(0.8).accessibilityHidden(true)
            HStack(spacing: 4) {
                DecimalField(label: title, value: $value, range: range, showsError: $showsError, focused: $focused)
                if !unit.isEmpty { Text(unit).font(.subheadline).foregroundStyle(Color.muted).accessibilityHidden(true) }
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 48)
            .fieldFrame(focused: focused, error: showsError)
            .onTapGesture { focused = true }
            if showsError {
                Text("\(NumberInput.text(range.lowerBound)) bis \(NumberInput.text(range.upperBound))").font(.footnote).foregroundStyle(.red)
            }
        }
    }
}

/// Großes Feld ohne Beschriftung für die Sätze im Training. Die Überschrift steht über der Spalte.
struct SetField: View {
    let label: String
    @Binding var value: Double?
    let range: ClosedRange<Double>
    var isDone = false

    @State private var showsError = false
    @FocusState private var focused: Bool

    var body: some View {
        DecimalField(label: label, value: $value, range: range, showsError: $showsError, focused: $focused)
            .font(.title3.weight(.semibold).monospacedDigit())
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 52)
            .fieldFrame(focused: focused, error: showsError, fill: isDone ? .tintSoft : .white)
            .onTapGesture { focused = true }
    }
}

extension View {
    fileprivate func fieldFrame(focused: Bool, error: Bool, fill: Color = .white) -> some View {
        background(fill, in: .rect(cornerRadius: 12))
            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(error ? .red : focused ? Color.brand : Color(white: 0.78), lineWidth: focused ? 2 : 1) }
            .contentShape(.rect)
    }
}

/// Kennzahl mit Beschriftung.
struct Stat: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.subheadline).foregroundStyle(Color.muted)
            Text(value).font(.title2.bold()).lineLimit(1).minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// Auswahl mit Erklärung zu jeder Möglichkeit.
struct ChoiceCards<T: Hashable>: View {
    let title: String
    let options: [T]
    @Binding var selection: T
    let label: (T) -> (title: String, detail: String?)

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.subheadline.weight(.medium)).accessibilityAddTraits(.isHeader)
            ForEach(options, id: \.self) { option in
                let text = label(option)
                let isOn = option == selection
                Button { selection = option } label: {
                    HStack(spacing: 12) {
                        Image(systemName: isOn ? "checkmark.circle.fill" : "circle").foregroundStyle(isOn ? Color.brand : Color.dot).font(.title3)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(text.title).fontWeight(.medium)
                            if let detail = text.detail { Text(detail).font(.subheadline).foregroundStyle(Color.muted) }
                        }
                        Spacer(minLength: 0)
                    }
                    .multilineTextAlignment(.leading)
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .frame(minHeight: 48)
                    .background(isOn ? Color.tintSoft : .white, in: .rect(cornerRadius: 14))
                    .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(isOn ? Color.brand : Color.hairline) }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
    }
}

/// Knöpfe in einer Reihe zum Wischen, einer davon ausgewählt.
struct ChipRow<T: Hashable>: View {
    let options: [T]
    let selection: T?
    let title: (T) -> String
    let pick: (T) -> Void

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(options, id: \.self) { o in
                    let isOn = o == selection
                    Button(title(o)) { pick(o) }
                        .font(.subheadline)
                        .padding(.horizontal, 14).frame(minHeight: 44)
                        .foregroundStyle(isOn ? .white : Color.ink)
                        .background(isOn ? Color.brand : .white, in: .capsule)
                        .overlay { Capsule().strokeBorder(isOn ? Color.brand : Color(white: 0.78)) }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }
        }
        .scrollIndicators(.hidden)
        .scrollClipDisabled()
    }
}

private struct NoticeOverlay: ViewModifier {
    let isEnabled: Bool
    @Environment(\.accessibilityVoiceOverEnabled) private var hasVoiceOver
    @Environment(AppModel.self) private var app

    /// Mit VoiceOver dauert es länger, den Knopf zu finden.
    private var undoSeconds: Double {
        #if DEBUG
        if TestSupport.isActive { return 40 }
        #endif
        return hasVoiceOver ? 20 : 6
    }

    func body(content: Content) -> some View {
        content.overlay(alignment: .bottom) {
            if isEnabled, let notice = app.notice {
                HStack(spacing: 16) {
                    Text(notice.text)
                    if let undo = notice.undo {
                        Button("Rückgängig") {
                            undo()
                            app.notice = nil
                        }
                        .fontWeight(.semibold).tint(Color(red: 0.65, green: 0.86, blue: 0.75))
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.white)
                .padding(.horizontal, 18).frame(minHeight: 48)
                .background(Color.ink, in: .rect(cornerRadius: 14))
                .padding(.horizontal, 16).padding(.bottom, 72)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .task(id: notice.id) {
                    AccessibilityNotification.Announcement(notice.text).post()
                    try? await Task.sleep(for: .seconds(notice.undo == nil ? 2.5 : undoSeconds))
                    if !Task.isCancelled { withAnimation(.snappy) { app.notice = nil } }
                }
            }
        }
    }
}

extension View {
    /// Nur auf dem vordersten Bildschirm einschalten, sonst gibt es jede Meldung doppelt.
    func noticeOverlay(isEnabled: Bool = true) -> some View { modifier(NoticeOverlay(isEnabled: isEnabled)) }

    /// „Fertig" über der Zahlentastatur, die selbst keine Eingabetaste hat.
    func keyboardDone() -> some View {
        toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Fertig") { UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil) }
            }
        }
    }
}

/// Abschnitt einer Liste mit Überschrift. iOS 18 schreibt sie sonst in Großbuchstaben, iOS 26 nicht.
struct TitledSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        Section { content } header: { Text(title).textCase(nil) }
    }
}
