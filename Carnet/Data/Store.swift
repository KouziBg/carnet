import Foundation
import Observation

/// Seul point d'écriture de l'app. Chaque changement est enregistré aussitôt, en arrière-plan.
@MainActor @Observable
final class Store {
    private(set) var journal: Journal
    /// Message à montrer si une écriture échoue.
    private(set) var saveError: String?

    @ObservationIgnored private let file: JournalFile?
    @ObservationIgnored private let queue = DispatchQueue(label: "carnet.enregistrement", qos: .userInitiated)

    /// Sans fichier, tout reste en mémoire : utile pour les aperçus et les tests.
    init(journal: Journal, file: JournalFile? = nil) {
        self.journal = journal
        self.file = file
    }

    // MARK: Lecture

    var exercisesByID: [UUID: Exercise] { Dictionary(uniqueKeysWithValues: journal.exercises.map { ($0.id, $0) }) }
    var activeExercises: [Exercise] { journal.exercises.filter { !$0.isArchived } }
    var current: WorkoutSession? { journal.sessions.first { $0.endedAt == nil } }
    var history: [WorkoutSession] { Training.finished(journal.sessions).reversed() }

    func exercise(_ id: UUID) -> Exercise? { journal.exercises.first { $0.id == id } }
    func session(_ id: UUID) -> WorkoutSession? { journal.sessions.first { $0.id == id } }
    func amount(_ nutrient: Nutrient, on day: DayKey) -> Int? {
        journal.nutrients.first { $0.day == day && $0.nutrient == nutrient }?.amount
    }
    func target(_ nutrient: Nutrient) -> Int? { journal.targets.first { $0.nutrient == nutrient }?.amount }
    func weight(on day: DayKey) -> WeightEntry? { journal.weights.first { $0.day == day } }
    func sleep(on day: DayKey) -> SleepEntry? { journal.sleeps.first { $0.day == day } }

    // MARK: Suivi quotidien (nil efface la valeur)

    func setAmount(_ amount: Int?, _ nutrient: Nutrient, on day: DayKey) {
        change { journal in
            journal.nutrients.removeAll { $0.day == day && $0.nutrient == nutrient }
            if let amount { journal.nutrients.append(NutrientTotal(day: day, nutrient: nutrient, amount: amount)) }
        }
    }

    func setTarget(_ amount: Int?, _ nutrient: Nutrient) {
        change { journal in
            journal.targets.removeAll { $0.nutrient == nutrient }
            if let amount { journal.targets.append(NutrientTarget(nutrient: nutrient, amount: amount)) }
        }
    }

    func setWeight(_ grams: Int?, on day: DayKey, at date: Date = Date()) {
        change { journal in
            journal.weights.removeAll { $0.day == day }
            if let grams { journal.weights.append(WeightEntry(day: day, grams: grams, at: date)) }
        }
    }

    func setSleep(_ entry: SleepEntry?, on day: DayKey) {
        change { journal in
            journal.sleeps.removeAll { $0.day == day }
            if let entry { journal.sleeps.append(entry) }
        }
    }

    func setPreferences(_ edit: (inout Preferences) -> Void) {
        change { edit(&$0.preferences) }
    }

    // MARK: Exercices et modèles

    func save(_ exercise: Exercise) {
        change { journal in
            if let index = journal.exercises.firstIndex(where: { $0.id == exercise.id }) {
                journal.exercises[index] = exercise
            } else {
                journal.exercises.append(exercise)
            }
        }
    }

    /// Un exercice déjà utilisé est archivé ; sinon il disparaît vraiment.
    func remove(exercise id: UUID) {
        change { journal in
            for index in journal.templates.indices { journal.templates[index].items.removeAll { $0.exerciseID == id } }
            let used = journal.sessions.contains { $0.exercises.contains { $0.exerciseID == id } }
            if used, let index = journal.exercises.firstIndex(where: { $0.id == id }) {
                journal.exercises[index].isArchived = true
            } else {
                journal.exercises.removeAll { $0.id == id }
            }
        }
    }

    func save(_ template: WorkoutTemplate) {
        change { journal in
            if let index = journal.templates.firstIndex(where: { $0.id == template.id }) {
                journal.templates[index] = template
            } else {
                journal.templates.append(template)
            }
        }
    }

    func remove(template id: UUID) {
        change { $0.templates.removeAll { $0.id == id } }
    }

    // MARK: Séance

    func start(_ template: WorkoutTemplate?, now: Date = Date()) {
        guard current == nil else { return }
        let items = (template?.items ?? []).compactMap { item in
            exercise(item.exerciseID).map { SessionExercise(exercise: $0, plannedSets: item.sets) }
        }
        change {
            $0.sessions.append(WorkoutSession(title: template?.name ?? "Séance libre", templateID: template?.id,
                                              day: DayKey(now), startedAt: now, exercises: items))
        }
    }

    func addToCurrent(_ exercise: Exercise) {
        editCurrent { $0.exercises.append(SessionExercise(exercise: exercise, plannedSets: 0)) }
    }

    /// Retire un exercice de la séance, seulement s'il n'a aucune série.
    func removeFromCurrent(_ itemID: UUID) {
        editCurrent { $0.exercises.removeAll { $0.id == itemID && $0.sets.isEmpty } }
    }

    func log(_ set: SetEntry, in itemID: UUID) {
        editCurrentItem(itemID) { $0.sets.append(set) }
    }

    func update(_ set: SetEntry, in itemID: UUID) {
        editCurrentItem(itemID) { item in
            if let index = item.sets.firstIndex(where: { $0.id == set.id }) { item.sets[index] = set }
        }
    }

    func delete(set setID: UUID, in itemID: UUID) {
        editCurrentItem(itemID) { $0.sets.removeAll { $0.id == setID } }
    }

    /// Remet une série effacée à sa place.
    func restore(_ set: SetEntry, at index: Int, in itemID: UUID) {
        editCurrentItem(itemID) { $0.sets.insert(set, at: min(index, $0.sets.count)) }
    }

    /// Termine la séance en cours et rend son identifiant, ou nil si elle était vide et n'est pas gardée.
    @discardableResult
    func finishCurrent(now: Date = Date()) -> UUID? {
        guard let session = current else { return nil }
        guard session.setCount > 0 else {
            change { $0.sessions.removeAll { $0.id == session.id } }
            return nil
        }
        change { journal in
            guard let index = journal.sessions.firstIndex(where: { $0.id == session.id }) else { return }
            journal.sessions[index].endedAt = Training.endDate(for: session, now: now)
        }
        return session.id
    }

    func reopen(_ id: UUID) {
        guard current == nil else { return }
        editSession(id) { $0.endedAt = nil }
    }

    func setNote(_ note: String, for id: UUID) { editSession(id) { $0.note = note } }

    func remove(session id: UUID) {
        change { $0.sessions.removeAll { $0.id == id } }
    }

    /// Supprime sans message une séance oubliée et vide. Rend vrai si une séance oubliée attend une décision.
    func checkForgotten(now: Date = Date()) -> Bool {
        guard let session = current, Training.isStale(session, now: now) else { return false }
        if session.setCount == 0 {
            change { $0.sessions.removeAll { $0.id == session.id } }
            return false
        }
        return true
    }

    // MARK: Restauration

    /// `journal` doit venir de `JournalCoding.decode`, qui contrôle tout avant.
    func replaceAll(with journal: Journal) {
        change { $0 = journal }
    }

    /// Attend la fin des écritures en cours, avant de passer en arrière-plan.
    func flush() { queue.sync {} }

    func clearSaveError() { saveError = nil }

    // MARK: Interne

    private func editSession(_ id: UUID, _ edit: (inout WorkoutSession) -> Void) {
        change { journal in
            guard let index = journal.sessions.firstIndex(where: { $0.id == id }) else { return }
            edit(&journal.sessions[index])
        }
    }

    private func editCurrent(_ edit: (inout WorkoutSession) -> Void) {
        guard let id = current?.id else { return }
        editSession(id, edit)
    }

    private func editCurrentItem(_ itemID: UUID, _ edit: (inout SessionExercise) -> Void) {
        editCurrent { session in
            guard let index = session.exercises.firstIndex(where: { $0.id == itemID }) else { return }
            edit(&session.exercises[index])
        }
    }

    private func change(_ edit: (inout Journal) -> Void) {
        var copy = journal
        edit(&copy)
        guard copy != journal else { return }
        journal = copy
        guard let file else { return }
        let snapshot = copy
        queue.async { [weak self] in
            var message: String?
            do { try file.save(snapshot) } catch { message = error.localizedDescription }
            Task { @MainActor [weak self, message] in self?.saveError = message }
        }
    }
}
