import SwiftUI

/// Alle Farben liegen im Asset-Katalog, jeweils für Hell und Dunkel.
extension Color {
    static let brand = Color("Brand")
    /// Grüner Text und grüne Symbole, kräftiger als `brand`
    static let brandText = Color("BrandText")
    /// Text auf grünen Flächen
    static let onBrand = Color("OnBrand")
    static let tintSoft = Color("TintSoft")
    static let background = Color("Background")
    /// Karten und Listenzeilen
    static let surface = Color("Surface")
    /// Eingabefelder und Knöpfe auf Karten
    static let field = Color("Field")
    static let outline = Color("Outline")
    static let ink = Color("Ink")
    static let muted = Color("Muted")
    static let hairline = Color("Hairline")
    static let dot = Color("Dot")
    static let noteBackground = Color("NoteBackground")
    static let noteText = Color("NoteText")
    static let toast = Color("Toast")
}

/// Jeder Makronährstoff hat überall dieselbe Farbe. Der Name steht immer daneben.
enum Macro: CaseIterable {
    case protein, carbs, fat

    var title: String { switch self { case .protein: "Protein"; case .carbs: "Kohlenhydrate"; case .fat: "Fett" } }
    var color: Color { switch self { case .protein: Color("Protein"); case .carbs: Color("Carbs"); case .fat: Color("Fat") } }
}

/// Zahlen in runder, kräftiger Schrift. Alle wachsen mit der eingestellten Textgröße.
extension Font {
    static let metric = Font.system(.title2, design: .rounded, weight: .bold)
    static let metricSmall = Font.system(.title3, design: .rounded, weight: .bold)
}

enum Space {
    static let page: CGFloat = 16
    static let cards: CGFloat = 12
}

extension View {
    /// Deckende Kopfzeile. Über dunklen Diagrammsäulen färbt iOS sie sonst grau und die Schrift weiß.
    /// Bei großer Überschrift nur beim Scrollen, sonst verdeckt der Hintergrund die Überschrift.
    @ViewBuilder
    func solidBar(largeTitle: Bool = false) -> some View {
        let bar = toolbarBackground(Color.background, for: .navigationBar).toolbarBackgroundVisibility(largeTitle ? .automatic : .visible, for: .navigationBar)
        if #available(iOS 26, *) { bar.scrollEdgeEffectStyle(.hard, for: .top) } else { bar }
    }

    func card() -> some View {
        self.padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.surface, in: .rect(cornerRadius: 22))
    }

    /// Gelber Hinweis, kein Alarm.
    func note() -> some View {
        self.font(.subheadline)
            .foregroundStyle(Color.noteText)
            .padding(.horizontal, 14).padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.noteBackground, in: .rect(cornerRadius: 14))
    }

    /// Hauptknopf fest am unteren Rand: immer mit dem Daumen erreichbar, auch bei offener Tastatur.
    func bottomAction(@ViewBuilder _ action: () -> some View) -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) {
            action().padding(.horizontal, Space.page).padding(.vertical, 10).background(Color.background)
        }
    }
}

/// Große Knöpfe: gefüllt für die Hauptaktion, zart für alles andere.
struct BigButtonStyle: ButtonStyle {
    var filled = true
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 12).padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 52)
            .foregroundStyle(filled ? Color.onBrand : Color.brandText)
            .background(filled ? Color.brand : Color.tintSoft, in: .rect(cornerRadius: 16))
            .opacity(isEnabled ? 1 : 0.4)
            .modifier(Pressed(isPressed: configuration.isPressed))
            .contentShape(.rect(cornerRadius: 16))
    }
}

/// Zeilen und Karten, die beim Antippen leicht nachgeben.
struct RowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.contentShape(.rect).modifier(Pressed(isPressed: configuration.isPressed))
    }
}

/// Textknopf in voller Breite. Die ganze Zeile reagiert, nicht nur der Text.
struct LinkButtonStyle: ButtonStyle {
    var alignment = Alignment.center

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold)).foregroundStyle(configuration.role == .destructive ? Color.red : Color.brandText)
            .frame(maxWidth: .infinity, minHeight: 48, alignment: alignment).contentShape(.rect)
            .modifier(Pressed(isPressed: configuration.isPressed))
    }
}

/// Kleiner gefüllter Knopf in einer Karte.
struct PillButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold)).foregroundStyle(Color.onBrand).lineLimit(1)
            .padding(.horizontal, 16).frame(minHeight: 44).background(Color.brand, in: .capsule).contentShape(.capsule)
            .modifier(Pressed(isPressed: configuration.isPressed))
    }
}

private struct Pressed: ViewModifier {
    let isPressed: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.opacity(isPressed ? 0.75 : 1).scaleEffect(isPressed && !reduceMotion ? 0.98 : 1).animation(.snappy(duration: 0.15), value: isPressed)
    }
}

extension ButtonStyle where Self == BigButtonStyle {
    static var big: BigButtonStyle { BigButtonStyle() }
    static var soft: BigButtonStyle { BigButtonStyle(filled: false) }
}
extension ButtonStyle where Self == LinkButtonStyle {
    static var textLink: LinkButtonStyle { LinkButtonStyle() }
    static var textLinkLeading: LinkButtonStyle { LinkButtonStyle(alignment: .leading) }
}
extension ButtonStyle where Self == PillButtonStyle {
    static var pill: PillButtonStyle { PillButtonStyle() }
}
extension ButtonStyle where Self == RowButtonStyle {
    static var row: RowButtonStyle { RowButtonStyle() }
}
