import Foundation
import Testing
@testable import BulkBuddyCore

private let catalog = try! Catalog.load()

/// Referenzwerte aus der Web-App (erzeugt von app/tools/export-ios.mjs).
private struct Golden: Decodable {
    struct Search: Decodable { let q: String; let ids: [String] }
    struct Target: Decodable { let profile: Profile; let kg: Double; let year: Int; let result: Targets }
    struct Plan: Decodable {
        struct Result: Decodable { struct T: Decodable { let kcal: Double; let p: Double }; let kind: String; let target: T?; let meals: Int?; let proteinOnly: Bool? }
        let kcal: Double; let p: Double; let result: Result
    }
    struct Suggest: Decodable { struct Hit: Decodable { let id: String; let grams: [Double]; let kcal: Double }; let kcal: Double; let p: Double; let tag: IdeaTag?; let result: [Hit] }
    struct Weights: Decodable { let input: [WeightPoint]; let averages: [Double]; let rate: Double }
    let normalize: [[String]]
    let search: [Search]
    let targets: [Target]
    let plans: [Plan]
    let suggest: [Suggest]
    let weights: Weights

    static let shared = try! JSONDecoder().decode(Golden.self, from: Data(contentsOf: Bundle.module.url(forResource: "golden", withExtension: "json")!))
}

@Suite("Rechnet genauso wie die Web-App")
struct ParityTests {
    fileprivate let golden = Golden.shared

    @Test func normalize() { for pair in golden.normalize { #expect(FoodSearch.normalize(pair[0]) == pair[1]) } }
    @Test func search() { for s in golden.search { #expect(catalog.search.find(s.q, limit: 10).map(\.id) == s.ids, "\(s.q)") } }
    @Test func targets() {
        #expect(golden.targets.count == 24)
        for t in golden.targets { #expect(GoalCalculator.targets(t.profile, kg: t.kg, year: t.year) == t.result) }
    }
    @Test func plans() {
        for x in golden.plans {
            let plan = RestPlan(goal: Targets(kcal: 3000, p: 130, f: 65, c: 470), eaten: Targets(kcal: x.kcal, p: x.p, f: 0, c: 0))
            if let t = x.result.target {
                #expect(plan == .open(kcal: t.kcal, protein: t.p, meals: x.result.meals!, proteinOnly: x.result.proteinOnly!))
            } else { #expect(plan == .done) }
        }
    }
    @Test func suggestions() {
        for x in golden.suggest {
            let own = Suggester.suggest(catalog.ideas, foods: catalog.foodByID, kcal: x.kcal, protein: x.p, tag: x.tag)
            #expect(own.map(\.id) == x.result.map(\.id))
            #expect(own.map { $0.items.map(\.grams) } == x.result.map(\.grams))
        }
    }
    @Test func weights() throws {
        let own = WeightTrend.points(golden.weights.input).map(\.average)
        for (a, b) in zip(own, golden.weights.averages) { #expect(abs(a - b) < 1e-9) }
        #expect(abs(try #require(WeightTrend.weeklyRate(golden.weights.input)) - golden.weights.rate) < 1e-9)
    }
}

@Suite struct DayTests {
    @Test func everyDayRoundTrips() {
        for n in stride(from: -40_000, through: 60_000, by: 1) { #expect(Day(number: n).number == n) }
        #expect(Day("1970-01-01")!.number == 0)
    }
    @Test func rejectsImpossibleDays() {
        for s in ["2026-02-29", "2026-13-01", "2026-1-01", "", "heute", "2026-00-10", "+026-01-01"] { #expect(Day(s) == nil, "\(s)") }
        #expect(Day("2028-02-29") != nil)
    }
    @Test func surviveClockChange() {
        let berlin = TimeZone(identifier: "Europe/Berlin")!
        for s in ["2026-03-29", "2026-10-25", "2026-12-31"] { #expect(Day(Day(s)!.date(timeZone: berlin), timeZone: berlin).description == s) }
        #expect(Day("2026-12-31")!.adding(1).description == "2027-01-01")
        // 23:30 UTC ist in Berlin schon der nächste Tag.
        #expect(Day(ISO8601DateFormatter().date(from: "2026-12-25T23:30:00Z")!, timeZone: berlin).description == "2026-12-26")
    }
}

@Suite struct CatalogTests {
    @Test func complete() {
        #expect(catalog.foods.count == 7140)
        #expect(catalog.foodByID["C133000"]?.per100 == Nutrients(kcal: 348, p: 13.2, f: 6.7, c: 53.3))
        #expect(catalog.foodByID["C133000"]?.usualGrams == 90)
        #expect(catalog.ideas.count == 24)
    }
    @Test func ownFoodsComeFirst() {
        let own = Food(id: "own-1", name: "Skyr Vanille", per100: Nutrients(kcal: 70, p: 9, f: 0, c: 8), isOwn: true)
        #expect(catalog.search.adding([own]).find("skyr v").first == own)
    }
}

@Suite struct GoalTests {
    @Test func oldDaysKeepTheirGoal() {
        func goal(_ d: String, _ k: Double) -> Goal { Goal(from: Day(d)!, targets: Targets(kcal: k, p: 1, f: 1, c: 1)) }
        let goals = [goal("2026-12-10", 3000), goal("2026-12-01", 2800)]
        #expect(Goal.valid(on: Day("2026-12-09")!, in: goals)?.targets.kcal == 2800)
        #expect(Goal.valid(on: Day("2026-12-10")!, in: goals)?.targets.kcal == 3000)
        #expect(Goal.valid(on: Day("2020-01-01")!, in: goals)?.targets.kcal == 2800)
        #expect(Goal.valid(on: .today, in: []) == nil)
    }
}

@Suite struct InputTests {
    @Test func germanNumbers() {
        #expect(NumberInput.parse("70,5") == 70.5)
        #expect(NumberInput.parse(" 70.5 ") == 70.5)
        #expect(NumberInput.parse(",5") == 0.5)
        for s in ["", "abc", "1,2,3", "-5", "1e5", ".", "٣"] { #expect(NumberInput.parse(s) == nil, "\(s)") }
        #expect(NumberInput.text(70.5) == "70,5")
        #expect(NumberInput.text(80) == "80")
    }
}

@Suite struct PlausibilityTests {
    @Test func rules() {
        func check(_ k: Double, _ p: Double?, _ f: Double?, _ c: Double?) -> Bool { Plausibility.warning(Nutrients(kcal: k, p: p, f: f, c: c)) == nil }
        #expect(check(348, 13.2, 6.7, 53.3))
        #expect(!check(1600, 75, 6, 7))
        #expect(!check(700, 75, 6, 7))
        #expect(!check(100, 60, 30, 20))
        #expect(!check(50, 20, 10, 20))
        #expect(check(42, nil, nil, nil))
    }
}

@Suite struct BackupTests {
    static var sample: Backup {
        var b = Backup()
        b.profile = Profile(sex: .m, birthYear: 2008, heightCm: 180, activity: .medium, pace: .calm)
        b.goals = [Goal(from: Day("2026-12-25")!, targets: Targets(kcal: 2980, p: 125, f: 65, c: 474))]
        b.entries = [.init(id: "e1", date: Day("2026-12-25")!, meal: .lunch, foodId: "C133000", name: "Haferflocken", grams: 80, nutrients: Nutrients(kcal: 278.4, p: 10.56, f: nil, c: 42.64), estimated: nil)]
        b.workouts = [.init(id: "w1", date: Day("2026-12-25")!, name: "Push", finished: true, exercises: [.init(exerciseId: "bankdrucken", name: "Bankdrücken", kind: .weight, sets: [.init(done: true, kg: 62.5, reps: 8)])])]
        b.savedMeals = [.init(id: "m1", name: "Standardfrühstück", items: [.init(foodId: "C133000", name: "Haferflocken", grams: 80, nutrients: Nutrients(kcal: 278.4, p: 10.56, f: nil, c: 42.64))])]
        return b
    }
    @Test func webFilesWithoutSavedMealsStillWork() throws {
        let json = String(decoding: try Self.sample.data(), as: UTF8.self)
        var object = try #require(JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any])
        object["savedMeals"] = nil
        #expect(try Backup.parse(JSONSerialization.data(withJSONObject: object)).savedMeals.isEmpty)
    }
    @Test func roundTrip() throws {
        let data = try Self.sample.data()
        #expect(try Backup.parse(data) == Self.sample)
        let json = String(decoding: data, as: UTF8.self)
        // Die Web-App verlangt null statt fehlender Felder.
        #expect(json.contains("\"f\" : null") && json.contains("\"lastBackup\" : null"))
    }
    @Test func explainsErrors() throws {
        #expect(throws: BackupError.notABackup) { try Backup.parse(Data("hallo".utf8)) }
        #expect(throws: BackupError.otherVersion) { try Backup.parse(Data(#"{"version":2}"#.utf8)) }
        #expect(throws: BackupError.damaged) { try Backup.parse(Data(#"{"version":1}"#.utf8)) }
        #expect(throws: BackupError.noGoal) { try Backup.parse(try Backup().data()) }
        var bad = Self.sample
        bad.entries[0].grams = -1
        #expect(throws: BackupError.damaged) { try Backup.parse(try bad.data()) }
        bad = Self.sample
        bad.entries.append(bad.entries[0])
        #expect(throws: BackupError.damaged) { try Backup.parse(try bad.data()) }
        bad = Self.sample
        bad.savedMeals[0].items = []
        #expect(throws: BackupError.damaged) { try Backup.parse(try bad.data()) }
    }
}
