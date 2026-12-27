import BulkBuddyCore
import SwiftUI

/// Nebeneinander, bei sehr großer Schrift untereinander. So wird nichts abgeschnitten.
struct AdaptiveRow<Content: View>: View {
    var alignment = VerticalAlignment.top
    var spacing: CGFloat = 12
    @ViewBuilder let content: Content
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: spacing)) : AnyLayout(HStackLayout(alignment: alignment, spacing: spacing))
        layout { content }
    }
}

/// Symbol in einem zarten Kreis. Alle Zeilen der App benutzen dieselbe Form.
struct IconBadge: View {
    let symbol: String
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        // Bei sehr großer Schrift braucht der Text den Platz.
        if !size.isAccessibilitySize {
            Image(systemName: symbol).font(.body.weight(.medium)).foregroundStyle(Color.brandText)
                .frame(width: 40, height: 40).background(Color.tintSoft, in: .circle)
                .accessibilityHidden(true)
        }
    }
}

/// Trennlinie, die beim Text beginnt und nicht unter dem Symbol.
struct RowDivider: View {
    @Environment(\.dynamicTypeSize) private var size
    var body: some View { Divider().padding(.leading, size.isAccessibilitySize ? 0 : 52) }
}

/// Runder Knopf mit Symbol, z. B. das Plus an jeder Mahlzeit.
struct CircleIcon: View {
    let symbol: String
    var body: some View {
        Image(systemName: symbol).font(.body.weight(.semibold)).foregroundStyle(Color.brandText)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .frame(width: 44, height: 44).background(Color.tintSoft, in: .circle).contentShape(.circle)
    }
}

/// Kreis, der sich mit dem Anteil am Ziel füllt.
struct GoalRing: View {
    let share: Double
    var width: CGFloat = 12
    var track = Color.tintSoft
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Circle().inset(by: width / 2).stroke(track, lineWidth: width)
            Circle().inset(by: width / 2).trim(from: 0, to: min(1, max(0, share)))
                .stroke(Color.brand, style: StrokeStyle(lineWidth: width, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .opacity(share > 0 ? 1 : 0)
        }
        .animation(reduceMotion ? nil : .smooth(duration: 0.6), value: share)
    }
}

/// Ein Makronährstoff: gegessene Menge, Ziel und Balken in der festen Farbe.
struct MacroMeter: View {
    let macro: Macro
    let value: Double
    let goal: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(macro.title).font(.footnote).foregroundStyle(Color.muted)
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 4) { amount; target }
                VStack(alignment: .leading, spacing: 0) { amount; target }
            }
            GeometryReader { geo in
                Capsule().fill(macro.color.opacity(0.18))
                    .overlay(alignment: .leading) { Capsule().fill(macro.color).frame(width: geo.size.width * (goal > 0 ? min(1, max(0, value / goal)) : 0)) }
            }
            .frame(height: 6)
        }
        .lineLimit(1).minimumScaleFactor(0.7)
        .animation(reduceMotion ? nil : .smooth(duration: 0.6), value: value)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(macro.title): \(Format.whole(value)) von \(Format.whole(goal)) Gramm")
    }

    private var amount: some View { Text(Format.whole(value)).font(.metricSmall).contentTransition(.numericText(value: value)) }
    private var target: some View { Text("/ \(Format.whole(goal)) g").font(.footnote).foregroundStyle(Color.muted) }
}

extension Targets {
    func grams(_ m: Macro) -> Double { switch m { case .protein: p; case .carbs: c; case .fat: f } }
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
            Text(title).font(.subheadline.weight(.medium)).lineLimit(1).minimumScaleFactor(0.6).accessibilityHidden(true)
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
            .font(.metricSmall.monospacedDigit())
            .minimumScaleFactor(0.6)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 52)
            .fieldFrame(focused: focused, error: showsError, fill: isDone ? .tintSoft : .field)
            .onTapGesture { focused = true }
    }
}

extension View {
    fileprivate func fieldFrame(focused: Bool, error: Bool, fill: Color = .field) -> some View {
        background(fill, in: .rect(cornerRadius: 14))
            .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(error ? .red : focused ? Color.brand : Color.outline, lineWidth: focused ? 2 : 1) }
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
            Text(value).font(.metric).lineLimit(1).minimumScaleFactor(0.6)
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
    /// Kurze Möglichkeiten passen nebeneinander und sparen Platz.
    var isSideBySide = false
    let label: (T) -> (title: String, detail: String?)

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.subheadline.weight(.medium)).accessibilityAddTraits(.isHeader)
            if isSideBySide { AdaptiveRow(spacing: 8) { cards } } else { cards }
        }
    }

    private var cards: some View {
        ForEach(options, id: \.self) { option in
            let text = label(option)
            let isOn = option == selection
            Button { withAnimation(.snappy) { selection = option } } label: {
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
                .background(isOn ? Color.tintSoft : Color.field, in: .rect(cornerRadius: 14))
                .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(isOn ? Color.brand : Color.outline, lineWidth: isOn ? 1.5 : 1) }
                .contentShape(.rect)
            }
            .buttonStyle(.row)
            .accessibilityAddTraits(isOn ? .isSelected : [])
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
                    Button { withAnimation(.snappy) { pick(o) } } label: {
                        Text(title(o)).font(.subheadline.weight(isOn ? .semibold : .regular))
                            .padding(.horizontal, 16).frame(minHeight: 44)
                            .foregroundStyle(isOn ? Color.onBrand : Color.ink)
                            .background(isOn ? Color.brand : Color.surface, in: .capsule)
                            .overlay { Capsule().strokeBorder(isOn ? Color.brand : Color.hairline) }
                    }
                        .buttonStyle(.row)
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
                AdaptiveRow(alignment: .center, spacing: 16) {
                    Text(notice.text).lineLimit(notice.undo == nil ? nil : 2)
                    if let undo = notice.undo {
                        Button("Rückgängig") {
                            undo()
                            app.notice = nil
                        }
                        .fontWeight(.semibold).tint(Color(red: 0.65, green: 0.86, blue: 0.75)).fixedSize()
                    }
                }
                .font(.subheadline)
                // Größer würde der Hinweis auf kleinen iPhones die Mahlzeiten darunter verdecken.
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .foregroundStyle(.white)
                .padding(.horizontal, 18).padding(.vertical, 6).frame(minHeight: 48)
                .background(Color.toast, in: .rect(cornerRadius: 16))
                .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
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

/// Abschnitt einer Liste im Stil der Karten. Die Überschrift bleibt auf iOS 18 wie auf iOS 26 in normaler Schreibweise.
struct ListSection<Content: View>: View {
    var title: String?
    var footer: String?
    @ViewBuilder let content: Content

    init(_ title: String? = nil, footer: String? = nil, @ViewBuilder content: () -> Content) {
        (self.title, self.footer) = (title, footer)
        self.content = content()
    }

    var body: some View {
        Section { content } header: {
            if let title { Text(title).font(.headline).foregroundStyle(Color.ink).textCase(nil) }
        } footer: {
            if let footer { Text(footer).foregroundStyle(Color.muted) }
        }
        .listRowBackground(Color.surface)
    }
}

extension View {
    /// Weißer Seitenhintergrund für Listen und Formulare.
    func pageList() -> some View { scrollContentBackground(.hidden).background(Color.background) }
}
