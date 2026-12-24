import Foundation

/// Règles de musculation. Aucune dépendance à l'interface ni au stockage.
enum Training {
    static let staleAfter: TimeInterval = 3 * 3600
    static let repsRange = 1...100

    static func gramsRange(for kind: LoadKind) -> ClosedRange<Int> {
        kind == .bodyweight ? -200_000...500_000 : 0...500_000
    }

    // MARK: Double progression

    /// Palier atteint : assez de séries de travail, toutes à la même charge et au maximum de la fourchette.
    static func reachedMilestone(_ exercise: SessionExercise) -> Bool {
        let sets = exercise.workingSets
        guard let first = sets.first, sets.count >= exercise.plannedSets else { return false }
        return sets.allSatisfy { $0.grams == first.grams && $0.reps >= exercise.repMax }
    }

    // MARK: 1RM estimé

    /// Formule d'Epley, en grammes. Rien au-delà de 10 reps, où elle n'est plus fiable.
    static func estimatedMax(grams: Int, reps: Int) -> Int? {
        guard grams > 0, (1...10).contains(reps) else { return nil }
        if reps == 1 { return grams }
        return Int((Double(grams) * (1 + Double(reps) / 30)).rounded())
    }

    /// Meilleure estimation de la séance. Rien pour un exercice au poids du corps.
    static func bestEstimatedMax(_ exercise: SessionExercise, kind: LoadKind) -> Int? {
        guard kind != .bodyweight else { return nil }
        return exercise.workingSets.compactMap { estimatedMax(grams: $0.grams, reps: $0.reps) }.max()
    }

    // MARK: Historique

    static func finished(_ sessions: [WorkoutSession]) -> [WorkoutSession] {
        sessions.filter { $0.endedAt != nil }.sorted { $0.startedAt < $1.startedAt }
    }

    /// Dernière fois où l'exercice a eu au moins une série de travail, avant la date donnée.
    static func lastPerformance(of exerciseID: UUID, in sessions: [WorkoutSession], before date: Date = .distantFuture)
        -> (session: WorkoutSession, exercise: SessionExercise)? {
        for session in finished(sessions).reversed() where session.startedAt < date {
            if let match = session.exercises.last(where: { $0.exerciseID == exerciseID && !$0.workingSets.isEmpty }) {
                return (session, match)
            }
        }
        return nil
    }

    /// Série proposée : la dernière série de travail du jour, sinon la première de la dernière séance.
    static func prefill(current: SessionExercise, previous: SessionExercise?, kind: LoadKind) -> (grams: Int, reps: Int) {
        if let last = current.workingSets.last { return (last.grams, last.reps) }
        if let first = previous?.workingSets.first { return (first.grams, first.reps) }
        let grams: Int
        switch kind {
        case .barbell: grams = 20_000
        case .machine: grams = 20_000
        case .dumbbell: grams = 10_000
        case .bodyweight: grams = 0
        }
        return (grams, current.repMin)
    }

    // MARK: Séance

    static func isStale(_ session: WorkoutSession, now: Date) -> Bool {
        session.endedAt == nil && now.timeIntervalSince(session.lastSetAt ?? session.startedAt) > staleAfter
    }

    /// Fin retenue : celle de la dernière série si la séance a été oubliée.
    static func endDate(for session: WorkoutSession, now: Date) -> Date {
        guard let last = session.lastSetAt else { return max(now, session.startedAt) }
        return now.timeIntervalSince(last) > staleAfter ? last : max(now, last)
    }

    /// Modèle jamais fait, sinon fait il y a le plus longtemps.
    static func suggestedTemplate(_ templates: [WorkoutTemplate], sessions: [WorkoutSession]) -> WorkoutTemplate? {
        templates.min { lastUse(of: $0, in: sessions) < lastUse(of: $1, in: sessions) }
    }

    static func lastUse(of template: WorkoutTemplate, in sessions: [WorkoutSession]) -> Date {
        finished(sessions).last { $0.templateID == template.id }?.startedAt ?? .distantPast
    }

    /// Semaines consécutives avec au moins une séance. La semaine en cours ne casse pas la série.
    static func weekStreak(_ sessions: [WorkoutSession], today: DayKey) -> Int {
        let weeks = Set(finished(sessions).map(\.day.monday))
        var week = today.monday
        if !weeks.contains(week) { week = week.adding(days: -7) }
        var streak = 0
        while weeks.contains(week) {
            streak += 1
            week = week.adding(days: -7)
        }
        return streak
    }

    // MARK: Tonnage

    /// Total soulevé en grammes, hors échauffement. Purement ludique, pas une mesure de progression.
    static func tonnage(_ session: WorkoutSession, exercises: [UUID: Exercise]) -> Int {
        session.exercises.reduce(0) { total, item in
            let exercise = exercises[item.exerciseID]
            // Deux haltères, ou deux côtés travaillés l'un après l'autre.
            let factor = exercise?.loadKind == .dumbbell || exercise?.isUnilateral == true ? 2 : 1
            return total + item.workingSets.reduce(0) { $0 + max(0, $1.grams) * $1.reps * factor }
        }
    }
}

/// Disques à charger de chaque côté d'une barre de 20 kg.
enum Plates {
    static let barGrams = 20_000
    static let sizes = [25_000, 20_000, 15_000, 10_000, 5_000, 2_500, 1_250]

    /// `remainder` est ce que les disques ne peuvent pas atteindre, des deux côtés réunis.
    static func perSide(total: Int) -> (plates: [Int], remainder: Int) {
        guard total > barGrams else { return ([], min(0, total - barGrams)) }
        var left = (total - barGrams) / 2
        var plates: [Int] = []
        for size in sizes {
            while left >= size {
                plates.append(size)
                left -= size
            }
        }
        return (plates, total - barGrams - 2 * plates.reduce(0, +))
    }
}

/// Une comparaison amusante pour un tonnage. Masses approximatives.
struct FunWeight: Equatable, Sendable {
    let singular: String
    let plural: String
    let grams: Int

    static let all: [FunWeight] = [
        .init(singular: "gros chat", plural: "gros chats", grams: 6_000),
        .init(singular: "labrador", plural: "labradors", grams: 30_000),
        .init(singular: "panda", plural: "pandas", grams: 100_000),
        .init(singular: "piano droit", plural: "pianos droits", grams: 220_000),
        .init(singular: "cheval", plural: "chevaux", grams: 500_000),
        .init(singular: "petite voiture", plural: "petites voitures", grams: 1_000_000),
        .init(singular: "hippopotame", plural: "hippopotames", grams: 1_500_000),
        .init(singular: "éléphant d'Asie", plural: "éléphants d'Asie", grams: 4_000_000),
        .init(singular: "bus", plural: "bus", grams: 12_000_000),
    ]

    /// Le plus gros objet entièrement soulevé, et combien de fois.
    static func match(grams: Int) -> (count: Int, item: FunWeight)? {
        guard let item = all.last(where: { $0.grams <= grams }) else { return nil }
        return (grams / item.grams, item)
    }
}
