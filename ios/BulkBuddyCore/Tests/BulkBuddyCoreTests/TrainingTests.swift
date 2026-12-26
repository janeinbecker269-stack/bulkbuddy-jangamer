import Foundation
import Testing
@testable import BulkBuddyCore

private let catalog = try! Catalog.load().training
private func d(_ s: String) -> Day { Day(s)! }
private func set(_ kg: Double?, _ reps: Double, rir: Int? = nil, done: Bool = true) -> WorkoutSet { WorkoutSet(done: done, kg: kg, reps: reps, rir: rir) }
private func workout(_ id: String, _ day: String, _ sets: [WorkoutSet], _ exercise: String = "bankdrucken", kind: ExerciseKind = .weight, start: Date? = nil) -> Workout {
    Workout(id: id, date: d(day), name: "Test", finished: true, exercises: [WorkoutExercise(exerciseId: exercise, name: exercise, kind: kind, sets: sets)], start: start)
}

@Suite struct ExerciseCatalogTests {
    @Test func everyExerciseIsComplete() {
        #expect(catalog.exercises.count == 231)
        for e in catalog.exercises {
            #expect((e.info?.count ?? 0) > 20, "\(e.name)")
            #expect(e.alternative.flatMap { catalog.byID[$0] } != nil, "\(e.name)")
        }
        // Alle elf gewünschten Muskelgruppen sind besetzt.
        for m in Muscle.allCases { #expect(catalog.exercises.contains { $0.muscle == m }, "\(m)") }
    }
    @Test func templates() {
        #expect(catalog.templates.map(\.name) == ["Push", "Pull", "Legs", "Arme & Schultern", "Upper Body", "Full Body"])
        for p in catalog.templates { for x in p.exercises { #expect(catalog.byID[x.exerciseId]?.name == x.name && x.repsLow <= x.repsHigh) } }
    }
    @Test func searchFindsNamesAliasesAndMuscles() {
        #expect(catalog.find("bankdrücken").first?.id == "bankdrucken")
        #expect(catalog.find("bench press").first?.id == "bankdrucken")
        #expect(catalog.find("Schrägbankdrücken Kurzhantel").first?.id == "kurzhantel-schragbankdrucken")
        #expect(catalog.find("", muscle: .hamstrings).count == 8)
        #expect(catalog.find("curls", muscle: .hamstrings).map(\.id) == ["nordic-curls"])
        #expect(catalog.find("xyz").isEmpty)
        let own = Exercise(id: "own", name: "Bankdrücken Spezial", muscle: .chest, kind: .weight)
        #expect(catalog.find("bankdr", own: [own]).first == own)
    }
}

@Suite struct RecordTests {
    @Test func firstWorkoutIsTheBaseline() {
        let w = workout("a", "2026-12-01", [set(60, 8), set(60, 9)])
        #expect(TrainingLog([w]).records(in: w).isEmpty)
    }
    @Test func weightAndRepRecords() {
        let a = workout("a", "2026-12-01", [set(60, 8), set(50, 12)])
        let b = workout("b", "2026-12-04", [set(62.5, 5), set(60, 9), set(60, 9), set(50, 12), set(40, 13), set(70, 1, done: false)])
        // 62,5 kg ist neues Höchstgewicht, 60 × 9 sind mehr Wiederholungen als je mit mindestens 60 kg.
        // Der zweite gleiche Satz ist kein Rekord mehr. 40 × 13 schlägt die 12 mit 50 kg.
        #expect(TrainingLog([a, b]).records(in: b) == [0: [0: .weight, 1: .reps, 4: .reps]])
    }
    @Test func laterWorkoutsDoNotChangeOldRecords() {
        let list = [workout("a", "2026-12-01", [set(60, 8)]), workout("b", "2026-12-02", [set(65, 8)]), workout("c", "2026-12-03", [set(80, 8)])]
        #expect(TrainingLog(list).records(in: list[1]) == [0: [0: .weight]])
    }
    @Test func runningWorkoutComparesWithEverything() {
        var now = workout("now", "2026-12-05", [set(61, 1)])
        now.finished = false
        #expect(TrainingLog([workout("a", "2026-12-01", [set(60, 8)])]).records(in: now) == [0: [0: .weight]])
    }
    @Test func assistedMachinesCountBackwards() {
        let id = "klimmzuge-mit-unterstutzung"
        let a = workout("a", "2026-12-01", [set(30, 8)], id), b = workout("b", "2026-12-02", [set(25, 8)], id), c = workout("c", "2026-12-03", [set(40, 8)], id)
        let log = TrainingLog([a, b, c])
        #expect(log.records(in: b) == [0: [0: .weight]])
        #expect(log.records(in: c).isEmpty)
        #expect(log.bestSets.first?.set.kg == 25)
        #expect(a.volume == 0)
        let s = log.sessions(of: id)
        #expect(TrainingLog.compare(s[1], with: s[0]).verdict == .better)
    }
    @Test func timeAndCardio() {
        let plank = [WorkoutSet(done: true, sec: 60)]
        #expect(TrainingLog.record(WorkoutSet(done: true, sec: 65), exerciseID: "plank", kind: .time, after: plank) == .duration)
        let run = [WorkoutSet(done: true, min: 30, km: 5)]
        #expect(TrainingLog.record(WorkoutSet(done: true, min: 20, km: 6), exerciseID: "laufband", kind: .cardio, after: run) == .distance)
        #expect(TrainingLog.record(WorkoutSet(done: true, min: 20, km: 4), exerciseID: "laufband", kind: .cardio, after: run) == nil)
    }
}

@Suite struct ProgressionTests {
    private let press = catalog.byID["kurzhantel-schragbankdrucken"]
    private func sessions(_ all: [WorkoutSet]..., id: String = "kurzhantel-schragbankdrucken", kind: ExerciseKind = .weight) -> [ExerciseSession] {
        TrainingLog(all.enumerated().map { workout("\($0)", "2026-12-0\($0 + 1)", $1, id, kind: kind) }).sessions(of: id)
    }
    @Test func exampleFromTheBrief() throws {
        // 34 × 9, 34 × 8, 32 × 8: erst Wiederholungen aufbauen, der schwächere 34er-Satz zuerst.
        let p = try #require(TrainingLog.progression(sessions([set(34, 9), set(34, 8), set(32, 8)]), exercise: press))
        #expect(p.kind == .moreReps)
        #expect(p.sets.map(\.reps) == [9, 9, 8] && p.sets.map(\.kg) == [34, 34, 32])
        #expect(p.sets.allSatisfy { !$0.done })
        #expect(p.title == "Satz 2: 34 kg × 9")
    }
    @Test func moreWeightWhenRangeIsFull() throws {
        let p = try #require(TrainingLog.progression(sessions([set(34, 12), set(34, 12, rir: 1), set(32, 10)]), exercise: press))
        #expect(p.kind == .moreWeight)
        #expect(p.sets.map(\.kg) == [36, 36, 32] && p.sets.map(\.reps) == [8, 8, 10])
    }
    @Test func notWhenOneSetWasAtTheLimit() throws {
        let p = try #require(TrainingLog.progression(sessions([set(34, 12), set(34, 12, rir: 0)]), exercise: press))
        #expect(p.kind == .repeatFirst && p.sets.map(\.kg) == [34, 34])
    }
    @Test func lessWeightAfterTwoWeakSessions() throws {
        #expect(TrainingLog.progression(sessions([set(40, 5)]), exercise: press)?.kind == .moreReps)
        let p = try #require(TrainingLog.progression(sessions([set(40, 5)], [set(40, 6)]), exercise: press))
        #expect(p.kind == .lessWeight && p.sets[0].kg == 38)
    }
    @Test func bodyweightTimeAndCardio() throws {
        #expect(TrainingLog.progression(sessions([set(nil, 15), set(nil, 12)], id: "liegestutze", kind: .body), exercise: nil)?.sets.map(\.reps) == [15, 13])
        #expect(TrainingLog.progression(sessions([WorkoutSet(done: true, sec: 60)], id: "plank", kind: .time), exercise: nil)?.sets[0].sec == 65)
        #expect(TrainingLog.progression(sessions([WorkoutSet(done: true, min: 30)], id: "laufband", kind: .cardio), exercise: nil) == nil)
        #expect(TrainingLog.progression([], exercise: press) == nil)
    }
    @Test func steps() {
        #expect(TrainingLog.step(for: press) == 2)
        #expect(TrainingLog.step(for: catalog.byID["kniebeugen"]) == 5)
        #expect(TrainingLog.step(for: catalog.byID["bankdrucken"]) == 2.5)
    }
}

@Suite struct TrainingStatisticsTests {
    @Test func comparisonAndEstimatedMax() {
        let s = TrainingLog([workout("a", "2026-12-01", [set(60, 10), set(60, 8)]), workout("b", "2026-12-04", [set(60, 10), set(60, 9)])]).sessions(of: "bankdrucken")
        let c = TrainingLog.compare(s[1], with: s[0])
        #expect(c.verdict == .better && c.kgChange == 0 && c.amountChange == 0 && c.volumeChange == 60)
        #expect(s[0].estimatedMax == 80)
        #expect(s[0].volume == 1080 && s[0].totalAmount == 18)
        #expect(TrainingLog([workout("x", "2026-12-01", [set(20, 25)])]).sessions(of: "bankdrucken")[0].estimatedMax == nil)
    }
    @Test func weeksStartOnMondayAndHaveNoGaps() {
        #expect(d("2026-12-27").weekStart == d("2026-12-21")) // Sonntag
        #expect(d("2026-12-21").weekStart == d("2026-12-21"))
        let log = TrainingLog([workout("a", "2026-12-06", [set(10, 10)]), workout("b", "2026-12-21", [set(10, 10)]), workout("c", "2026-12-21", [set(10, 5)]), workout("e", "2026-12-24", [set(10, 5)])])
        let w = log.weeks(12, until: d("2026-12-27"))
        #expect(w.map(\.start.description) == ["2026-11-30", "2026-12-07", "2026-12-14", "2026-12-21"])
        #expect(w.map(\.volume) == [100, 0, 0, 200])
        #expect(w.map(\.days) == [1, 0, 0, 2])
        #expect(log.weeks(2, until: d("2026-12-27")).count == 2)
        #expect(TrainingLog.empty.weeks(12, until: d("2026-12-27")).isEmpty)
    }
    @Test func monthsAndFrequency() {
        let log = TrainingLog([workout("a", "2026-10-31", [set(10, 10)]), workout("b", "2026-12-01", [set(10, 10)]), workout("c", "2026-12-24", [set(10, 10)])])
        #expect(log.months(6, until: d("2026-12-27")).map(\.days) == [1, 0, 2])
        #expect(log.months(2, until: d("2026-12-27")).map(\.days) == [0, 2])
        #expect(log.daysPerWeek(until: d("2026-12-27")) == 0.5)
        #expect(TrainingLog([workout("a", "2026-12-26", [set(10, 10)])]).daysPerWeek(until: d("2026-12-27")) == 1)
        #expect(TrainingLog.empty.daysPerWeek(until: .today) == nil)
    }
    @Test func onlyRealFinishedSetsCount() {
        var open = workout("a", "2026-12-01", [set(100, 10)])
        open.finished = false
        #expect(TrainingLog([open]).workouts.isEmpty)
        #expect(workout("b", "2026-12-01", [set(100, 10, done: false)]).volume == 0)
    }
    @Test func sameDayIsOrderedByTime() {
        let t = Date(timeIntervalSince1970: 1_800_000_000)
        let log = TrainingLog([workout("spät", "2026-12-01", [set(50, 8)], start: t.addingTimeInterval(3600)), workout("früh", "2026-12-01", [set(40, 8)], start: t)])
        #expect(log.workouts.map(\.id) == ["früh", "spät"])
    }
    @Test func bestSetsKnowTheirFirstDate() {
        let log = TrainingLog([workout("a", "2026-12-01", [set(60, 8)]), workout("b", "2026-12-04", [set(60, 8)]), workout("c", "2026-12-06", [set(55, 12)])])
        #expect(log.bestSets.map(\.date.description) == ["2026-12-01"])
        #expect(log.bestSets[0].set.kg == 60)
    }
}

@Suite struct WorkoutFlowTests {
    @Test func planUsesLastValuesUnchecked() {
        let log = TrainingLog([workout("a", "2026-12-01", [set(60, 8, rir: 2), set(55, 8)])])
        let w = Workout.start(catalog.templates[0], log: log, at: Date(timeIntervalSince1970: 1_800_000_000))
        let first = w.exercises[0]
        #expect(first.sets.map(\.kg) == [60, 55, 55] && first.sets.allSatisfy { !$0.done && $0.rir == nil })
        #expect(first.repsLow == 6 && first.repsHigh == 10)
        #expect(w.exercises[1].sets.count == 3 && w.exercises[1].sets[0].kg == nil)
        #expect(!w.finished && w.start != nil)
    }
    @Test func finishingKeepsOnlyCheckedSets() throws {
        let now = Date(timeIntervalSince1970: 1_800_003_000)
        var w = workout("a", "2026-12-01", [set(60, 8), set(60, 8, done: false), set(nil, 8)], start: now.addingTimeInterval(-3000))
        w.finished = false
        w.exercises.append(WorkoutExercise(exerciseId: "x", name: "x", kind: .weight, sets: [WorkoutSet()]))
        #expect(w.openSets == 1)
        let f = try #require(w.finish(at: now))
        #expect(f.finished && f.minutes == 50 && f.exercises.count == 1 && f.setCount == 1)
        var moved = f
        moved.move(to: now.addingTimeInterval(-86_400 * 3))
        #expect(moved.minutes == 50 && moved.date == Day(now).adding(-3))
        w.exercises[0].sets[0].done = false
        #expect(w.finish(at: now) == nil)
    }
    @Test func suggestionLeavesCheckedSetsAlone() throws {
        let s = TrainingLog([workout("a", "2026-12-01", [set(50, 12), set(50, 12)])]).sessions(of: "bankdrucken")
        let p = try #require(TrainingLog.progression(s, exercise: catalog.byID["bankdrucken"]))
        let e = WorkoutExercise(exerciseId: "bankdrucken", name: "", kind: .weight, sets: [set(50, 12), set(50, 12, done: false), set(40, 10, done: false)])
        #expect(e.applying(p).sets.map(\.kg) == [50, 52.5, 40])
        #expect(e.sets.map(\.kg) == [50, 50, 40], "Ohne Bestätigung bleibt alles gleich")
    }
    @Test func planSortsByMuscle() {
        var p = TrainingPlan(id: "p", name: "p", exercises: ["wadenheben-stehend", "latziehen", "fremd", "bankdrucken", "butterfly"].map { .init(exerciseId: $0, name: $0, kind: .weight) })
        p.sortByMuscle { catalog.byID[$0]?.muscle }
        #expect(p.exercises.map(\.exerciseId) == ["bankdrucken", "butterfly", "latziehen", "wadenheben-stehend", "fremd"])
    }
    @Test func setsNeedValuesBeforeTheyCount() {
        #expect(WorkoutSet(kg: 0, reps: 10).isComplete(.weight))
        #expect(!WorkoutSet(reps: 10).isComplete(.weight))
        #expect(!WorkoutSet(kg: 50, reps: 0).isComplete(.weight))
        #expect(WorkoutSet(reps: 10).isComplete(.body))
        #expect(set(34, 9).text(.weight) == "34 kg × 9")
        #expect(set(2.5, 9).text(.body) == "9 Wdh. + 2,5 kg")
    }
    @Test func backupKeepsTrainingAndStaysReadableForTheWebApp() throws {
        var b = BackupTests.sample
        var w = workout("w2", "2026-12-26", [set(60, 8, rir: 1)], start: Date(timeIntervalSince1970: 1_800_000_000))
        w.exercises[0].repsLow = 6
        b.workouts.append(w)
        b.ownExercises = [.init(Exercise(id: "own", name: "Meine Übung", muscle: .hamstrings, kind: .weight, equipment: "Band", info: "Text"))]
        b.plans = [w.asPlan(id: "p")]
        let back = try Backup.parse(b.data())
        #expect(back == b)
        #expect(back.ownExercises[0].muscle == "Beine" && back.ownExercises[0].exercise.muscle == .hamstrings)
        var bad = b
        bad.plans[0].exercises[0].repsHigh = 1
        #expect(throws: BackupError.damaged) { try Backup.parse(try bad.data()) }
    }
}
