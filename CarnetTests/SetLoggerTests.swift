import XCTest
@testable import Carnet

final class SetLoggerTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_798_000_000)

    /// Séance « Haut du corps A » : développé couché, 3 séries de 6 à 10, palier de 2,5 kg.
    private func run(free: Bool = false, _ body: @MainActor (Store, SetLogger) -> Void) {
        MainActor.assumeIsolated {
            let store = Store(journal: Catalog.starter())
            store.start(free ? nil : store.journal.templates[0], now: now)
            body(store, SetLogger(store: store))
        }
    }

    @MainActor private func log(_ logger: SetLogger, _ count: Int, from offset: Double = 0) {
        for index in 0..<count { logger.validate(now: now.addingTimeInterval(offset + Double(index) * 60)) }
    }

    func testDoubleTapLogsOnce() {
        run { store, logger in
            logger.validate(now: now)
            logger.validate(now: now.addingTimeInterval(0.3))
            XCTAssertEqual(store.current?.setCount, 1)
            logger.validate(now: now.addingTimeInterval(0.7))
            XCTAssertEqual(store.current?.setCount, 2)
        }
    }

    func testNextSetRepeatsTheLastWithoutWarmupOrRIR() {
        run { _, logger in
            logger.draft = .init(grams: 80_000, reps: 9, isWarmup: false, rir: 2)
            logger.validate(now: now)
            XCTAssertEqual(logger.draft, .init(grams: 80_000, reps: 9))
            logger.draft = .init(grams: 40_000, reps: 5, isWarmup: true)
            logger.validate(now: now.addingTimeInterval(60))
            XCTAssertEqual(logger.draft, .init(grams: 80_000, reps: 9))
        }
    }

    func testMilestoneIsCelebratedOnce() {
        run { _, logger in
            logger.draft = .init(grams: 80_000, reps: 10)
            log(logger, 2)
            XCTAssertEqual(logger.milestones, 0)
            logger.validate(now: now.addingTimeInterval(300))
            XCTAssertEqual(logger.milestones, 1)
            XCTAssertTrue(logger.showsDonePanel)
            logger.askForMore()
            XCTAssertFalse(logger.showsDonePanel)
            logger.validate(now: now.addingTimeInterval(400))
            XCTAssertEqual(logger.milestones, 1)
            XCTAssertTrue(logger.showsDonePanel)
        }
    }

    func testUndoAddedSetRestoresTheDraft() {
        run { store, logger in
            logger.draft = .init(grams: 82_500, reps: 7, rir: 1)
            logger.validate(now: now)
            logger.performUndo()
            XCTAssertEqual(store.current?.setCount, 0)
            XCTAssertEqual(logger.draft, .init(grams: 82_500, reps: 7, rir: 1))
            XCTAssertNil(logger.undo)
        }
    }

    func testEditThenDeleteThenUndoKeepsOrder() {
        run { store, logger in
            logger.draft = .init(grams: 80_000, reps: 10)
            log(logger, 2)
            let first = logger.item!.sets[0]
            logger.toggleEdit(first)
            logger.draft.reps = 8
            logger.validate(now: now.addingTimeInterval(300))
            XCTAssertEqual(logger.item?.sets.map(\.reps), [8, 10])
            XCTAssertNil(logger.editing)
            logger.toggleEdit(logger.item!.sets[0])
            logger.deleteEdited()
            XCTAssertEqual(logger.item?.sets.map(\.reps), [10])
            logger.performUndo()
            XCTAssertEqual(logger.item?.sets.map(\.reps), [8, 10])
            XCTAssertEqual(logger.item?.sets[0].id, first.id)
        }
    }

    func testMovingToTheNextExercise() {
        run { _, logger in
            log(logger, 3)
            let next = logger.nextIncomplete
            XCTAssertEqual(next?.id, logger.session?.exercises[1].id)
            logger.move(to: next?.id)
            XCTAssertEqual(logger.item?.id, next?.id)
            XCTAssertEqual(logger.kind, .dumbbell)
            XCTAssertFalse(logger.canFinishWithoutAsking)
        }
    }

    func testFreeSession() {
        run(free: true) { store, logger in
            XCTAssertNil(logger.item)
            logger.validate(now: now)
            XCTAssertEqual(store.current?.setCount, 0)
            logger.add(store.journal.exercises[0])
            logger.add(store.journal.exercises[1])
            logger.draft.reps = 12
            logger.validate(now: now)
            XCTAssertEqual(logger.item?.workingSets.count, 1)
            XCTAssertFalse(logger.showsDonePanel)
            XCTAssertEqual(logger.milestones, 0)
            logger.move(to: store.current?.exercises[0].id)
            logger.removeItem()
            XCTAssertEqual(store.current?.exercises.count, 1)
            logger.removeItem()
            XCTAssertEqual(store.current?.exercises.count, 1)
        }
    }

    func testResumedSessionStartsAtTheFirstUnfinishedExercise() {
        run { store, logger in
            log(logger, 3)
            XCTAssertEqual(SetLogger(store: store).item?.id, store.current?.exercises[1].id)
        }
    }
}
