import Foundation

enum JournalError: Error, Equatable {
    /// Fichier créé par une version plus récente de l'app.
    case newerFormat(Int)
    case unreadable
    case inconsistent(String)
}

extension JournalError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .newerFormat: "Ce fichier vient d'une version plus récente de l'app. Mets l'app à jour, puis réessaie."
        case .unreadable: "Ce fichier n'est pas une sauvegarde de Carnet, ou il est abîmé."
        case .inconsistent(let detail): "Cette sauvegarde contient des données incohérentes : \(detail)."
        }
    }
}

enum JournalCoding {
    private struct Header: Decodable { let format: Int }

    static func encode(_ journal: Journal, pretty: Bool = false) throws -> Data {
        let encoder = JSONEncoder()
        // Secondes depuis 2001 : garde la précision exacte des dates.
        encoder.dateEncodingStrategy = .deferredToDate
        encoder.outputFormatting = pretty ? [.sortedKeys, .prettyPrinted] : [.sortedKeys]
        return try encoder.encode(journal)
    }

    /// Lit, met à niveau si besoin, puis contrôle tout avant de rendre quoi que ce soit.
    static func decode(_ data: Data) throws -> Journal {
        let decoder = JSONDecoder()
        guard let header = try? decoder.decode(Header.self, from: data) else { throw JournalError.unreadable }
        guard header.format <= Journal.currentFormat else { throw JournalError.newerFormat(header.format) }
        guard header.format >= 1 else { throw JournalError.unreadable }
        // Les futures mises à niveau (1 vers 2, etc.) se placent ici.
        guard let journal = try? decoder.decode(Journal.self, from: data) else { throw JournalError.unreadable }
        try validate(journal)
        return journal
    }

    static func validate(_ journal: Journal) throws {
        let ids = Set(journal.exercises.map(\.id))
        func check(_ condition: Bool, _ detail: String) throws {
            if !condition { throw JournalError.inconsistent(detail) }
        }
        try check(ids.count == journal.exercises.count, "exercice en double")
        try check(journal.exercises.allSatisfy { $0.repMin >= 1 && $0.repMax >= $0.repMin && $0.incrementGrams > 0 }, "réglage d'exercice invalide")
        try check(journal.templates.allSatisfy { $0.items.allSatisfy { ids.contains($0.exerciseID) && $0.sets > 0 } }, "modèle qui cite un exercice absent")
        try check(Set(journal.sessions.map(\.id)).count == journal.sessions.count, "séance en double")
        try check(journal.sessions.filter { $0.endedAt == nil }.count <= 1, "plusieurs séances en cours")
        for session in journal.sessions {
            try check(session.endedAt.map { $0 >= session.startedAt } ?? true, "séance qui finit avant de commencer")
            for item in session.exercises {
                try check(ids.contains(item.exerciseID), "séance qui cite un exercice absent")
                try check(item.sets.allSatisfy { Training.repsRange.contains($0.reps) && (-200_000...500_000).contains($0.grams) }, "série hors limites")
                try check(item.sets.allSatisfy { $0.rir.map { (0...4).contains($0) } ?? true }, "RIR hors limites")
            }
        }
        try check(Set(journal.weights.map(\.day)).count == journal.weights.count, "deux pesées le même jour")
        try check(journal.weights.allSatisfy { Daily.weightRange.contains($0.grams) }, "pesée hors limites")
        try check(Set(journal.sleeps.map(\.day)).count == journal.sleeps.count, "deux nuits le même jour")
        try check(Set(journal.nutrients.map { "\($0.day)/\($0.nutrient.rawValue)" }).count == journal.nutrients.count, "deux totaux le même jour")
        try check(Set(journal.targets.map(\.nutrient)).count == journal.targets.count, "objectif en double")
    }
}
