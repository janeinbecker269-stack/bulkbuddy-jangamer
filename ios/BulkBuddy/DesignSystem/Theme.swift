import SwiftUI

extension Color {
    static let brand = Color(red: 0x16 / 255, green: 0x79 / 255, blue: 0x4C / 255)
    static let brandDark = Color(red: 0x10 / 255, green: 0x61 / 255, blue: 0x3C / 255)
    static let tintSoft = Color(red: 0xE2 / 255, green: 0xF1 / 255, blue: 0xE9 / 255)
    static let background = Color(red: 0xF4 / 255, green: 0xF6 / 255, blue: 0xF4 / 255)
    static let ink = Color(red: 0x12 / 255, green: 0x18 / 255, blue: 0x15 / 255)
    static let muted = Color(red: 0x59 / 255, green: 0x64 / 255, blue: 0x5E / 255)
    static let hairline = Color(red: 0xE4 / 255, green: 0xE9 / 255, blue: 0xE6 / 255)
    static let noteBackground = Color(red: 0xFD / 255, green: 0xF3 / 255, blue: 0xDC / 255)
    static let noteText = Color(red: 0x6A / 255, green: 0x4A / 255, blue: 0)
    static let dot = Color(red: 0x93 / 255, green: 0xA0 / 255, blue: 0x9A / 255)
}

extension View {
    func card(padding: CGFloat = 18) -> some View {
        self.padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.white, in: .rect(cornerRadius: 20))
    }

    /// Gelber Hinweis, kein Alarm.
    func note() -> some View {
        self.font(.subheadline)
            .foregroundStyle(Color.noteText)
            .padding(.horizontal, 14).padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.noteBackground, in: .rect(cornerRadius: 12))
    }
}

/// Große Knöpfe: gefüllt für die Hauptaktion, zart für alles andere.
struct BigButtonStyle: ButtonStyle {
    var filled = true
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .frame(maxWidth: .infinity, minHeight: 50)
            .foregroundStyle(filled ? .white : Color.brandDark)
            .background(filled ? Color.brand : Color.tintSoft, in: .rect(cornerRadius: 14))
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.4)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
            .contentShape(.rect(cornerRadius: 14))
    }
}

extension ButtonStyle where Self == BigButtonStyle {
    static var big: BigButtonStyle { BigButtonStyle() }
    static var soft: BigButtonStyle { BigButtonStyle(filled: false) }
}
