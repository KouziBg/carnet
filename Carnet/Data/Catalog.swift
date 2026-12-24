import Foundation

/// Exercices et modèles fournis au premier lancement.
enum Catalog {
    static func exercises() -> [Exercise] {
        rows.map { row in
            Exercise(catalogKey: row.key, name: row.name, group: row.group, loadKind: row.kind,
                     isUnilateral: row.unilateral, repMin: row.min, repMax: row.max, incrementGrams: row.step)
        }
    }

    static func templates(using exercises: [Exercise]) -> [WorkoutTemplate] {
        let ids = Dictionary(exercises.compactMap { e in e.catalogKey.map { ($0, e.id) } }, uniquingKeysWith: { a, _ in a })
        func make(_ name: String, _ items: [(String, Int)]) -> WorkoutTemplate {
            WorkoutTemplate(name: name, items: items.compactMap { key, sets in
                ids[key].map { TemplateItem(exerciseID: $0, sets: sets) }
            })
        }
        return [
            make("Haut du corps A", [("bench", 3), ("db_row", 3), ("ohp", 3), ("pulldown", 3), ("curl", 3)]),
            make("Bas du corps", [("squat", 4), ("rdl", 3), ("leg_curl", 3), ("calf_standing", 3)]),
            make("Haut du corps B", [("db_incline", 3), ("pullup", 3), ("lateral", 3), ("cable_row", 3), ("pushdown", 3)]),
        ]
    }

    static func starter() -> Journal {
        let exercises = exercises()
        return Journal(exercises: exercises, templates: templates(using: exercises),
                       targets: [NutrientTarget(nutrient: .energy, amount: 2400)])
    }

    private struct Row {
        let key: String, name: String, group: MuscleGroup, kind: LoadKind, min: Int, max: Int, step: Int, unilateral: Bool
    }

    private static func r(_ key: String, _ name: String, _ group: MuscleGroup, _ kind: LoadKind,
                          _ min: Int, _ max: Int, _ step: Int = 2500, one: Bool = false) -> Row {
        Row(key: key, name: name, group: group, kind: kind, min: min, max: max, step: step, unilateral: one)
    }

    private static let rows: [Row] = [
        r("bench", "Développé couché", .chest, .barbell, 6, 10),
        r("incline", "Développé incliné", .chest, .barbell, 6, 10),
        r("db_bench", "Développé couché haltères", .chest, .dumbbell, 8, 12, 2000),
        r("db_incline", "Développé incliné haltères", .chest, .dumbbell, 8, 12, 2000),
        r("chest_press", "Presse à pectoraux", .chest, .machine, 8, 12, 5000),
        r("cable_fly", "Écarté à la poulie", .chest, .machine, 10, 15),
        r("dips", "Dips", .chest, .bodyweight, 6, 12),
        r("pushup", "Pompes", .chest, .bodyweight, 10, 20),

        r("deadlift", "Soulevé de terre", .back, .barbell, 4, 6, 5000),
        r("row", "Rowing barre", .back, .barbell, 6, 10),
        r("db_row", "Rowing haltère", .back, .dumbbell, 8, 12, 2000, one: true),
        r("pullup", "Tractions", .back, .bodyweight, 5, 10),
        r("chinup", "Tractions supination", .back, .bodyweight, 5, 10),
        r("pulldown", "Tirage vertical", .back, .machine, 8, 12, 5000),
        r("cable_row", "Tirage horizontal", .back, .machine, 8, 12, 5000),
        r("tbar", "Rowing T-bar", .back, .machine, 8, 12),
        r("pullover", "Pull-over à la poulie", .back, .machine, 10, 15),
        r("shrug", "Shrugs haltères", .back, .dumbbell, 10, 15, 2000),

        r("ohp", "Développé militaire", .shoulders, .barbell, 6, 10),
        r("db_ohp", "Développé épaules haltères", .shoulders, .dumbbell, 8, 12, 2000),
        r("machine_ohp", "Presse à épaules", .shoulders, .machine, 8, 12, 5000),
        r("lateral", "Élévations latérales", .shoulders, .dumbbell, 12, 20, 1000),
        r("cable_lateral", "Élévations latérales à la poulie", .shoulders, .machine, 12, 20, 1250, one: true),
        r("rear_delt", "Oiseau haltères", .shoulders, .dumbbell, 12, 20, 1000),
        r("face_pull", "Face pull", .shoulders, .machine, 12, 20),

        r("curl", "Curl haltères", .arms, .dumbbell, 8, 12, 1000),
        r("bar_curl", "Curl barre", .arms, .barbell, 8, 12),
        r("hammer", "Curl marteau", .arms, .dumbbell, 8, 12, 1000),
        r("preacher", "Curl au pupitre", .arms, .machine, 8, 12),
        r("pushdown", "Extension triceps à la poulie", .arms, .machine, 10, 15),
        r("overhead_ext", "Extension triceps nuque", .arms, .dumbbell, 10, 15, 1000, one: true),
        r("skullcrusher", "Barre au front", .arms, .barbell, 8, 12),
        r("close_bench", "Développé couché prise serrée", .arms, .barbell, 6, 10),

        r("squat", "Squat", .legs, .barbell, 5, 8),
        r("front_squat", "Squat avant", .legs, .barbell, 5, 8),
        r("goblet", "Squat goblet", .legs, .machine, 10, 15, 2000),
        r("leg_press", "Presse à cuisses", .legs, .machine, 8, 12, 5000),
        r("hack", "Hack squat", .legs, .machine, 8, 12, 5000),
        r("rdl", "Soulevé de terre roumain", .legs, .barbell, 8, 12),
        r("hip_thrust", "Hip thrust", .legs, .barbell, 8, 12, 5000),
        r("lunge", "Fentes haltères", .legs, .dumbbell, 8, 12, 2000),
        r("bulgarian", "Squat bulgare", .legs, .dumbbell, 8, 12, 2000),
        r("leg_ext", "Extension des jambes", .legs, .machine, 10, 15, 5000),
        r("leg_curl", "Leg curl", .legs, .machine, 10, 15, 5000),
        r("calf_standing", "Mollets debout", .legs, .machine, 10, 15, 5000),
        r("calf_seated", "Mollets assis", .legs, .machine, 12, 20),
        r("adductor", "Adducteurs", .legs, .machine, 12, 20, 5000),

        r("cable_crunch", "Crunch à la poulie", .core, .machine, 10, 15),
        r("leg_raise", "Relevé de jambes suspendu", .core, .bodyweight, 8, 15),
        r("ab_wheel", "Roue abdominale", .core, .bodyweight, 6, 12),
    ]
}
