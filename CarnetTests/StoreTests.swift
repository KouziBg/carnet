import XCTest
@testable import Carnet

final class StoreTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_798_000_000)

    private func run(_ body: @MainActor (Store) throws -> Void) rethrows {
        try MainActor.assumeIsolated { try body(Store(journal: Catalog.starter())) }
    }

    func testFullSession() {
        run { store in
            let template = store.journal.templates[0]
            store.start(template, now: now)
            store.start(nil, now: now)
            XCTAssertEqual(store.journal.sessions.count, 1)
            let item = store.current!.exercises[0]
            let set = SetEntry(reps: 10, grams: 80_000, at: now.addingTimeInterval(120))
            store.log(set, in: item.id)
            var edited = set
            edited.reps = 9
            store.update(edited, in: item.id)
            XCTAssertEqual(store.current?.exercises[0].sets, [edited])
            store.delete(set: set.id, in: item.id)
            XCTAssertEqual(store.current?.setCount, 0)
            store.restore(edited, at: 5, in: item.id)
            let id = store.finishCurrent(now: now.addingTimeInterval(600))
            XCTAssertNotNil(id)
            XCTAssertNil(store.current)
            store.reopen(id!)
            XCTAssertEqual(store.current?.id, id)
        }
    }

    func testEmptySessionIsNotKept() {
        run { store in
            store.start(nil, now: now)
            XCTAssertNil(store.finishCurrent(now: now))
            XCTAssertTrue(store.journal.sessions.isEmpty)
        }
    }

    func testForgottenSessions() {
        run { store in
            store.start(store.journal.templates[0], now: now)
            XCTAssertFalse(store.checkForgotten(now: now.addingTimeInterval(600)))
            XCTAssertFalse(store.checkForgotten(now: now.addingTimeInterval(4 * 3600)))
            XCTAssertTrue(store.journal.sessions.isEmpty)
            store.start(store.journal.templates[0], now: now)
            store.log(SetEntry(reps: 5, grams: 60_000, at: now), in: store.current!.exercises[0].id)
            XCTAssertTrue(store.checkForgotten(now: now.addingTimeInterval(4 * 3600)))
            store.finishCurrent(now: now.addingTimeInterval(4 * 3600))
            XCTAssertEqual(store.journal.sessions[0].endedAt, now)
        }
    }

    func testEditingAnExerciseKeepsHistory() {
        run { store in
            store.start(store.journal.templates[0], now: now)
            let before = store.current!.exercises[0]
            var exercise = store.exercise(before.exerciseID)!
            exercise.repMax = 20
            store.save(exercise)
            XCTAssertEqual(store.current?.exercises[0].repMax, before.repMax)
        }
    }

    func testRemovingExercise() throws {
        try run { store in
            let template = store.journal.templates[0]
            store.start(template, now: now)
            let used = template.items[0].exerciseID
            let unused = store.journal.exercises.last!.id
            store.remove(exercise: used)
            store.remove(exercise: unused)
            XCTAssertEqual(store.exercise(used)?.isArchived, true)
            XCTAssertNil(store.exercise(unused))
            XCTAssertFalse(store.journal.templates[0].items.contains { $0.exerciseID == used })
            try JournalCoding.validate(store.journal)
        }
    }

    func testDailyValuesAreUniqueAndErasable() throws {
        try run { store in
            let day = DayKey("2026-12-24")!
            store.setAmount(2000, .energy, on: day)
            store.setAmount(2300, .energy, on: day)
            store.setWeight(80_000, on: day)
            store.setWeight(79_500, on: day)
            XCTAssertEqual(store.amount(.energy, on: day), 2300)
            XCTAssertEqual(store.journal.weights.count, 1)
            store.setAmount(nil, .energy, on: day)
            XCTAssertNil(store.amount(.energy, on: day))
            try JournalCoding.validate(store.journal)
        }
    }

    func testChangesReachTheDisk() {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("carnet-store-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = JournalFile(folder: folder)
        MainActor.assumeIsolated {
            let store = Store(journal: Catalog.starter(), file: file)
            store.setWeight(80_000, on: DayKey("2026-12-24")!)
            store.flush()
            XCTAssertEqual(file.load(), .loaded(store.journal))
        }
    }
}
