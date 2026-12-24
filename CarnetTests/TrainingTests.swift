import XCTest
@testable import Carnet

final class TrainingTests: XCTestCase {
    private let bench = Exercise(name: "Développé couché", group: .chest, loadKind: .barbell)
    private let start = Date(timeIntervalSince1970: 1_798_000_000)

    private func performed(_ sets: [(Int, Int)], planned: Int = 3, warmups: [(Int, Int)] = [], exercise: Exercise? = nil) -> SessionExercise {
        var item = SessionExercise(exercise: exercise ?? bench, plannedSets: planned)
        item.sets = warmups.map { SetEntry(reps: $0.1, grams: $0.0, isWarmup: true, at: start) }
            + sets.enumerated().map { SetEntry(reps: $1.1, grams: $1.0, at: start.addingTimeInterval(Double($0) * 180)) }
        return item
    }

    private func session(_ items: [SessionExercise], at date: Date, ended: Bool = true, template: UUID? = nil) -> WorkoutSession {
        WorkoutSession(title: "Test", templateID: template, day: DayKey(date), startedAt: date,
                       endedAt: ended ? date.addingTimeInterval(3600) : nil, exercises: items)
    }

    func testMilestoneNeedsEverySetAtTheTop() {
        XCTAssertTrue(Training.reachedMilestone(performed([(80_000, 12), (80_000, 12), (80_000, 13)])))
        XCTAssertFalse(Training.reachedMilestone(performed([(80_000, 12), (80_000, 12), (80_000, 11)])))
    }

    func testMilestoneNeedsPlannedSetsAndSameLoad() {
        XCTAssertFalse(Training.reachedMilestone(performed([(80_000, 12), (80_000, 12)])))
        XCTAssertFalse(Training.reachedMilestone(performed([(80_000, 12), (80_000, 12), (77_500, 12)])))
        XCTAssertFalse(Training.reachedMilestone(performed([], planned: 0)))
    }

    func testMilestoneIgnoresWarmups() {
        let item = performed([(80_000, 12), (80_000, 12), (80_000, 12)], warmups: [(40_000, 5)])
        XCTAssertTrue(Training.reachedMilestone(item))
        XCTAssertFalse(Training.reachedMilestone(performed([(80_000, 12), (80_000, 12)], warmups: [(80_000, 12)])))
    }

    func testEstimatedMax() {
        XCTAssertEqual(Training.estimatedMax(grams: 100_000, reps: 1), 100_000)
        XCTAssertEqual(Training.estimatedMax(grams: 90_000, reps: 10), 120_000)
        XCTAssertNil(Training.estimatedMax(grams: 90_000, reps: 11))
        XCTAssertNil(Training.estimatedMax(grams: 0, reps: 5))
        XCTAssertNil(Training.bestEstimatedMax(performed([(10_000, 5)]), kind: .bodyweight))
    }

    func testPrefillOrder() {
        let previous = performed([(77_500, 11), (77_500, 9)])
        let empty = performed([])
        XCTAssertEqual(Training.prefill(current: empty, previous: previous, kind: .barbell).grams, 77_500)
        XCTAssertEqual(Training.prefill(current: empty, previous: previous, kind: .barbell).reps, 11)
        let started = performed([(80_000, 10)], warmups: [(40_000, 5)])
        XCTAssertEqual(Training.prefill(current: started, previous: previous, kind: .barbell).reps, 10)
        XCTAssertEqual(Training.prefill(current: empty, previous: nil, kind: .bodyweight).grams, 0)
    }

    func testLastPerformanceSkipsUnfinishedAndEmpty() {
        let old = session([performed([(70_000, 8)])], at: start)
        let empty = session([performed([], warmups: [(20_000, 5)])], at: start.addingTimeInterval(86_400))
        let running = session([performed([(90_000, 8)])], at: start.addingTimeInterval(172_800), ended: false)
        let found = Training.lastPerformance(of: bench.id, in: [running, empty, old])
        XCTAssertEqual(found?.session.id, old.id)
    }

    func testForgottenSessionEndsAtLastSet() {
        let running = session([performed([(80_000, 10), (80_000, 9)])], at: start, ended: false)
        let last = start.addingTimeInterval(180)
        XCTAssertFalse(Training.isStale(running, now: last.addingTimeInterval(3 * 3600)))
        XCTAssertTrue(Training.isStale(running, now: last.addingTimeInterval(3 * 3600 + 1)))
        XCTAssertEqual(Training.endDate(for: running, now: last.addingTimeInterval(4 * 3600)), last)
        XCTAssertEqual(Training.endDate(for: running, now: last.addingTimeInterval(600)), last.addingTimeInterval(600))
    }

    func testSuggestedTemplateIsTheOldest() {
        let a = WorkoutTemplate(name: "A"), b = WorkoutTemplate(name: "B"), c = WorkoutTemplate(name: "C")
        let done = [session([], at: start, template: b.id), session([], at: start.addingTimeInterval(86_400), template: a.id)]
        XCTAssertEqual(Training.suggestedTemplate([a, b], sessions: done)?.name, "B")
        XCTAssertEqual(Training.suggestedTemplate([a, b, c], sessions: done)?.name, "C")
        XCTAssertNil(Training.suggestedTemplate([], sessions: done))
    }

    func testWeekStreak() {
        let today = DayKey("2026-12-24")! // jeudi
        func on(_ day: String) -> WorkoutSession {
            var s = session([], at: start)
            s.day = DayKey(day)!
            return s
        }
        XCTAssertEqual(Training.weekStreak([], today: today), 0)
        XCTAssertEqual(Training.weekStreak([on("2026-12-20"), on("2026-12-07")], today: today), 2)
        XCTAssertEqual(Training.weekStreak([on("2026-12-21"), on("2026-12-20"), on("2026-12-01")], today: today), 2)
    }

    func testPlates() {
        XCTAssertEqual(Plates.perSide(total: 80_000).plates, [25_000, 5_000])
        XCTAssertEqual(Plates.perSide(total: 82_500).plates, [25_000, 5_000, 1_250])
        XCTAssertEqual(Plates.perSide(total: 20_000).plates, [])
        XCTAssertEqual(Plates.perSide(total: 81_000).remainder, 1_000)
    }

    func testTonnageCountsBothDumbbellsAndSkipsWarmups() {
        var curl = Exercise(name: "Curl", group: .arms, loadKind: .dumbbell)
        curl.isUnilateral = true
        let pull = Exercise(name: "Tractions", group: .back, loadKind: .bodyweight)
        let s = session([performed([(100_000, 10)], warmups: [(50_000, 10)]),
                         performed([(10_000, 10)], exercise: curl),
                         performed([(-20_000, 10)], exercise: pull)], at: start)
        let map = Dictionary(uniqueKeysWithValues: [bench, curl, pull].map { ($0.id, $0) })
        XCTAssertEqual(Training.tonnage(s, exercises: map), 1_200_000)
        XCTAssertEqual(FunWeight.match(grams: 1_200_000)?.item.singular, "petite voiture")
        XCTAssertNil(FunWeight.match(grams: 5_000))
    }
}
