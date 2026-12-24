import Foundation

// Toutes les masses sont en grammes, en nombres entiers : 2,5 kg = 2500.

enum MuscleGroup: String, Codable, CaseIterable, Sendable {
    case chest, back, shoulders, arms, legs, core
}

/// Donne le sens de la charge notée.
enum LoadKind: String, Codable, CaseIterable, Sendable {
    /// Charge totale, barre comprise.
    case barbell
    /// Charge totale affichée par la machine ou la poulie.
    case machine
    /// Charge d'un seul haltère.
    case dumbbell
    /// Lest ajouté ; négatif en cas d'assistance.
    case bodyweight
}

struct Exercise: Codable, Identifiable, Hashable, Sendable {
    var id = UUID()
    /// Identifiant stable du catalogue fourni, absent pour un exercice personnel.
    var catalogKey: String?
    var name: String
    var group: MuscleGroup
    var loadKind: LoadKind
    /// Les reps notées sont celles du côté le plus faible.
    var isUnilateral = false
    var repMin = 8
    var repMax = 12
    var incrementGrams = 2500
    var isArchived = false
}

struct TemplateItem: Codable, Identifiable, Hashable, Sendable {
    var id = UUID()
    var exerciseID: UUID
    var sets = 3
}

struct WorkoutTemplate: Codable, Identifiable, Hashable, Sendable {
    var id = UUID()
    var name: String
    var items: [TemplateItem] = []
}

struct SetEntry: Codable, Identifiable, Hashable, Sendable {
    var id = UUID()
    var reps: Int
    var grams: Int
    var isWarmup = false
    /// Reps en réserve, de 0 à 4 ; 4 signifie « 4 ou plus ».
    var rir: Int?
    var at: Date
}

/// Un exercice dans une séance, avec une copie de ses réglages du jour :
/// modifier l'exercice plus tard ne réécrit pas l'historique.
struct SessionExercise: Codable, Identifiable, Hashable, Sendable {
    var id = UUID()
    var exerciseID: UUID
    var repMin: Int
    var repMax: Int
    var incrementGrams: Int
    /// 0 si aucune série n'était prévue.
    var plannedSets: Int
    var sets: [SetEntry] = []

    init(exercise: Exercise, plannedSets: Int) {
        exerciseID = exercise.id
        repMin = exercise.repMin
        repMax = exercise.repMax
        incrementGrams = exercise.incrementGrams
        self.plannedSets = plannedSets
    }

    var workingSets: [SetEntry] { sets.filter { !$0.isWarmup } }
    var isComplete: Bool { !workingSets.isEmpty && workingSets.count >= plannedSets }
}

struct WorkoutSession: Codable, Identifiable, Hashable, Sendable {
    var id = UUID()
    var title: String
    var templateID: UUID?
    var day: DayKey
    var startedAt: Date
    var endedAt: Date?
    var note = ""
    var exercises: [SessionExercise] = []

    var setCount: Int { exercises.reduce(0) { $0 + $1.sets.count } }
    var lastSetAt: Date? { exercises.flatMap(\.sets).map(\.at).max() }
}

/// Un nutriment est une ligne et non une colonne : en ajouter un ne change pas le format.
struct Nutrient: Codable, Hashable, Sendable, RawRepresentable {
    let rawValue: String
    static let energy = Nutrient(rawValue: "energy_kcal")
    static let protein = Nutrient(rawValue: "protein_g")
}

struct NutrientTotal: Codable, Hashable, Sendable {
    var day: DayKey
    var nutrient: Nutrient
    var amount: Int
}

struct NutrientTarget: Codable, Hashable, Sendable {
    var nutrient: Nutrient
    var amount: Int
}

struct WeightEntry: Codable, Hashable, Sendable {
    var day: DayKey
    var grams: Int
    var at: Date
}

/// Temps entre coucher et réveil, pas temps réellement endormi.
struct SleepEntry: Codable, Hashable, Sendable {
    /// Jour du réveil.
    var day: DayKey
    var bedtime: Date
    var wake: Date

    var minutes: Int { max(0, Int((wake.timeIntervalSince(bedtime) / 60).rounded())) }
}

struct Preferences: Codable, Hashable, Sendable {
    var stepsEnabled = false
    var weighInReminder = false
    /// Minutes depuis minuit.
    var weighInMinute = 7 * 60 + 30
    var exportReminder = false
    var lastExportAt: Date?
}

/// Tout le contenu de l'app. C'est à la fois la base locale et le format d'export.
struct Journal: Codable, Hashable, Sendable {
    static let currentFormat = 1

    var format = Journal.currentFormat
    var exercises: [Exercise] = []
    var templates: [WorkoutTemplate] = []
    var sessions: [WorkoutSession] = []
    var nutrients: [NutrientTotal] = []
    var targets: [NutrientTarget] = []
    var weights: [WeightEntry] = []
    var sleeps: [SleepEntry] = []
    var preferences = Preferences()
}
