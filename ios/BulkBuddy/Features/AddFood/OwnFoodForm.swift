import BulkBuddyCore
import SwiftUI

/// Eigenes Lebensmittel: Werte pro 100 g von der Packung abtippen.
struct OwnFoodForm: View {
    let submit: String
    let onSubmit: (String, Nutrients) -> Void
    @State private var name: String
    @State private var kcal: Double?
    @State private var p: Double?
    @State private var c: Double?
    @State private var f: Double?

    init(name: String, per100: Nutrients?, submit: String, onSubmit: @escaping (String, Nutrients) -> Void) {
        (self.submit, self.onSubmit) = (submit, onSubmit)
        _name = State(initialValue: name)
        _kcal = State(initialValue: per100?.kcal)
        _p = State(initialValue: per100?.p)
        _c = State(initialValue: per100?.c)
        _f = State(initialValue: per100?.f)
    }

    private var title: String { String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(120)) }
    private var nutrients: Nutrients? {
        guard let kcal, let p, let c, let f else { return nil }
        return Nutrients(kcal: kcal, p: p, f: f, c: c)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Name").font(.subheadline.weight(.medium)).accessibilityHidden(true)
                    TextField("z. B. Whey Schoko", text: $name)
                        .accessibilityLabel("Name")
                        .padding(.horizontal, 12).frame(minHeight: 48)
                        .background(.white, in: .rect(cornerRadius: 12))
                        .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Color(white: 0.78)) }
                }
                Text("Werte **pro 100 g**, wie sie auf der Packung stehen.").font(.subheadline).foregroundStyle(Color.muted)
                HStack(alignment: .top, spacing: 12) {
                    NumberField(title: "Kalorien", unit: "kcal", value: $kcal, range: 0...1000)
                    NumberField(title: "Protein", unit: "g", value: $p, range: 0...100)
                }
                HStack(alignment: .top, spacing: 12) {
                    NumberField(title: "Kohlenhydrate", unit: "g", value: $c, range: 0...100)
                    NumberField(title: "Fett", unit: "g", value: $f, range: 0...100)
                }
                if let nutrients, let warning = Plausibility.warning(nutrients) { Text(warning).note() }
                Button(submit) { if let nutrients { onSubmit(title, nutrients) } }
                    .buttonStyle(.big)
                    .disabled(title.isEmpty || nutrients == nil)
            }
            .padding(16)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.background)
        .foregroundStyle(Color.ink)
        .navigationTitle("Eigenes Lebensmittel")
        .navigationBarTitleDisplayMode(.inline)
        .keyboardDone()
    }
}
