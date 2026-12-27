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
                VStack(alignment: .leading, spacing: 16) {
                    Text("\(Format.whole(n.kcal)) kcal").font(.system(.largeTitle, design: .rounded, weight: .bold)).contentTransition(.numericText(value: n.kcal))
                    AdaptiveRow {
                        ForEach(Macro.allCases, id: \.self) { value($0, n) }
                    }
                }
                .animation(.snappy, value: grams)
                .card()
                ChipRow(options: Meal.allCases, selection: meal, title: \.title) { meal = $0 }
                footer
            }
            .padding(Space.page)
        }
        .scrollDismissesKeyboard(.interactively)
        .bottomAction { Button(submit) { if let grams { onSubmit(grams, meal, n) } }.buttonStyle(.big).disabled(grams == nil) }
        .background(Color.background)
        .foregroundStyle(Color.ink)
        .navigationTitle("Menge")
        .navigationBarTitleDisplayMode(.inline)
        .keyboardDone()
    }

    private func value(_ m: Macro, _ n: Nutrients) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                Circle().fill(m.color).frame(width: 8, height: 8)
                Text(m.title).font(.footnote).foregroundStyle(Color.muted)
            }
            Text(Format.grams(m == .protein ? n.p : m == .carbs ? n.c : n.f)).font(.metricSmall)
        }
        .lineLimit(1).minimumScaleFactor(0.7)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
