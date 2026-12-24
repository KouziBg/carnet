import Foundation
import Observation

/// Logique de l'écran de séance : brouillon, validation, correction et annulation.
@MainActor @Observable
final class SetLogger {
    struct Draft: Equatable { var grams = 0, reps = 1, isWarmup = false, rir: Int? }
    enum Undo { case added(SetEntry, item: UUID), deleted(SetEntry, index: Int, item: UUID) }

    var draft = Draft()
    private(set) var focus: UUID?
    private(set) var editing: UUID?
    private(set) var undo: Undo?
    /// Compteurs observés par l'écran pour lancer vibrations et animations.
    private(set) var logged = 0
    private(set) var milestones = 0
    private(set) var undoToken = 0
    /// Exercices pour lesquels on a demandé une série de plus.
    private var extra: Set<UUID> = []

    @ObservationIgnored private var lockedUntil = Date.distantPast
    @ObservationIgnored private let store: Store

    init(store: Store) {
        self.store = store
        let items = store.current?.exercises ?? []
        focus = (items.first { !isDone($0) } ?? items.first)?.id
        resetDraft()
    }

    // MARK: Lecture

    var session: WorkoutSession? { store.current }
    var item: SessionExercise? { session?.exercises.first { $0.id == focus } ?? session?.exercises.first }
    var exercise: Exercise? { item.flatMap { store.exercise($0.exerciseID) } }
    var kind: LoadKind { exercise?.loadKind ?? .machine }

    var previous: (session: WorkoutSession, exercise: SessionExercise)? {
        guard let item, let session else { return nil }
        return Training.lastPerformance(of: item.exerciseID, in: store.journal.sessions, before: session.startedAt)
    }

    func isDone(_ item: SessionExercise) -> Bool { item.plannedSets > 0 ? item.isComplete : !item.workingSets.isEmpty }

    var showsDonePanel: Bool {
        guard let item else { return false }
        return item.plannedSets > 0 && item.isComplete && !extra.contains(item.id) && editing == nil
    }

    var nextIncomplete: SessionExercise? {
        guard let item, let all = session?.exercises, let index = all.firstIndex(where: { $0.id == item.id }) else { return nil }
        return (all[(index + 1)...] + all[..<index]).first { !isDone($0) }
    }

    var canFinishWithoutAsking: Bool {
        guard let session, session.setCount > 0 else { return false }
        return session.exercises.allSatisfy { $0.workingSets.count >= $0.plannedSets }
    }

    /// Faux juste après une validation, pour ignorer les doubles appuis.
    func isUnlocked(now: Date = Date()) -> Bool { now >= lockedUntil }

    // MARK: Actions

    func move(to id: UUID?) {
        focus = id
        undo = nil
        resetDraft()
    }

    func resetDraft() {
        editing = nil
        guard let item else { return }
        let fill = Training.prefill(current: item, previous: previous?.exercise, kind: kind)
        draft = Draft(grams: fill.grams, reps: fill.reps)
    }

    func askForMore() {
        guard let item else { return }
        extra.insert(item.id)
        resetDraft()
    }

    func validate(now: Date = Date()) {
        guard isUnlocked(now: now), let item else { return }
        lockedUntil = now.addingTimeInterval(0.6)
        if let editing, var set = item.sets.first(where: { $0.id == editing }) {
            (set.grams, set.reps, set.isWarmup, set.rir) = (draft.grams, draft.reps, draft.isWarmup, draft.rir)
            store.update(set, in: item.id)
            resetDraft()
            return
        }
        let before = Training.reachedMilestone(item)
        let set = SetEntry(reps: draft.reps, grams: draft.grams, isWarmup: draft.isWarmup, rir: draft.rir, at: now)
        store.log(set, in: item.id)
        if !set.isWarmup { extra.remove(item.id) }
        logged += 1
        offer(.added(set, item: item.id))
        resetDraft()
        // Sans nombre de séries prévu, un palier après une seule série n'aurait pas de sens.
        if !before, item.plannedSets > 0, let updated = self.item, Training.reachedMilestone(updated) { milestones += 1 }
    }

    func toggleEdit(_ set: SetEntry) {
        undo = nil
        if editing == set.id { resetDraft(); return }
        editing = set.id
        draft = Draft(grams: set.grams, reps: set.reps, isWarmup: set.isWarmup, rir: set.rir)
    }

    func deleteEdited() {
        guard let item, let index = item.sets.firstIndex(where: { $0.id == editing }) else { return }
        let set = item.sets[index]
        store.delete(set: set.id, in: item.id)
        offer(.deleted(set, index: index, item: item.id))
        resetDraft()
    }

    func performUndo() {
        switch undo {
        case .added(let set, let item):
            store.delete(set: set.id, in: item)
            resetDraft()
            draft = Draft(grams: set.grams, reps: set.reps, isWarmup: set.isWarmup, rir: set.rir)
        case .deleted(let set, let index, let item):
            store.restore(set, at: index, in: item)
            resetDraft()
        case nil: break
        }
        undo = nil
    }

    func clearUndo() { undo = nil }

    func add(_ exercise: Exercise) {
        store.addToCurrent(exercise)
        move(to: session?.exercises.last?.id)
    }

    /// Retire l'exercice affiché, seulement s'il n'a aucune série.
    func removeItem() {
        guard let item, item.sets.isEmpty else { return }
        store.removeFromCurrent(item.id)
        move(to: (session?.exercises.first { !isDone($0) } ?? session?.exercises.first)?.id)
    }

    private func offer(_ action: Undo) {
        undo = action
        undoToken += 1
    }
}
