import BulkBuddyCore
import SwiftUI

/// Menge und Mahlzeit wählen, die Nährwerte rechnen live mit.
struct AmountView<Footer: View>: View {
    let food: Food
    let submit: String
    let onSubmit: (Double, Meal, Nutrients) -> Void
    let footer: Footer
    @State private var grams: Double?
    @State private var meal: Meal

    init(food: Food, grams: Double, meal: Meal, submit: String, onSubmit: @escaping (Double, Meal, Nutrients) -> Void, @ViewBuilder footer: () -> Footer = { EmptyView() }) {
        (self.food, self.submit, self.onSubmit, self.footer) = (food, submit, onSubmit, footer())
        _grams = State(initialValue: grams)
        _meal = State(initialValue: meal)
    }

    var body: some View {
        let n = food.per100.scaled(toGrams: grams ?? 0)
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(food.name).font(.title2.bold())
                    if let detail = food.detail, detail != food.name { Text(detail).font(.subheadline).foregroundStyle(Color.muted) }
                }
                NumberField(title: "Menge", unit: "g", value: $grams, range: 1...5000)
                if !food.portions.isEmpty {
                    ChipRow(options: food.portions, selection: food.portions.first { $0.grams == grams }, title: { "\($0.label) ≈ \(Format.whole($0.grams)) g" }) { grams = $0.grams }
                }
                VStack(spacing: 10) {
                    row("Kalorien", "\(Format.whole(n.kcal)) kcal").font(.title3.bold())
                    Divider()
                    row("Protein", Format.grams(n.p))
                    Divider()
                    row("Kohlenhydrate", Format.grams(n.c))
                    Divider()
                    row("Fett", Format.grams(n.f))
                }
                .card()
                ChipRow(options: Meal.allCases, selection: meal, title: \.title) { meal = $0 }
                Button(submit) { if let grams { onSubmit(grams, meal, n) } }.buttonStyle(.big).disabled(grams == nil)
                footer
            }
            .padding(16)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.background)
        .foregroundStyle(Color.ink)
        .navigationTitle("Menge")
        .navigationBarTitleDisplayMode(.inline)
        .keyboardDone()
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack { Text(title); Spacer(); Text(value).monospacedDigit().contentTransition(.numericText()) }
            .accessibilityElement(children: .combine)
    }
}
