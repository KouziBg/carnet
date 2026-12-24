import Foundation

/// Fichiers lisibles dans un tableur français : point-virgule, virgule décimale, UTF-8 avec BOM.
enum CSVExport {
    static func files(_ journal: Journal, calendar: Calendar = .current) -> [(name: String, text: String)] {
        [("carnet-series.csv", sets(journal, calendar: calendar)), ("carnet-jours.csv", days(journal, calendar: calendar))]
    }

    static func sets(_ journal: Journal, calendar: Calendar = .current) -> String {
        let names = Dictionary(uniqueKeysWithValues: journal.exercises.map { ($0.id, $0.name) })
        var rows = [["Jour", "Heure", "Séance", "Exercice", "Série", "Échauffement", "Charge (kg)", "Reps", "RIR", "Note de séance"]]
        for session in Training.finished(journal.sessions) {
            for item in session.exercises {
                for (index, set) in item.sets.enumerated() {
                    rows.append([session.day.description, clock(set.at, calendar), session.title, names[item.exerciseID] ?? "",
                                 String(index + 1), set.isWarmup ? "oui" : "non", kilos(set.grams), String(set.reps),
                                 set.rir.map { $0 == 4 ? "4+" : String($0) } ?? "", session.note])
                }
            }
        }
        return render(rows)
    }

    static func days(_ journal: Journal, calendar: Calendar = .current) -> String {
        let weights = Dictionary(uniqueKeysWithValues: journal.weights.map { ($0.day, $0) })
        let sleeps = Dictionary(uniqueKeysWithValues: journal.sleeps.map { ($0.day, $0) })
        var food: [DayKey: [Nutrient: Int]] = [:]
        for total in journal.nutrients { food[total.day, default: [:]][total.nutrient] = total.amount }
        var rows = [["Jour", "Poids (kg)", "Calories (kcal)", "Protéines (g)", "Coucher", "Réveil", "Durée au lit (min)"]]
        for day in Set(weights.keys).union(sleeps.keys).union(food.keys).sorted() {
            let night = sleeps[day]
            rows.append([day.description, weights[day].map { kilos($0.grams) } ?? "",
                         food[day]?[.energy].map(String.init) ?? "", food[day]?[.protein].map(String.init) ?? "",
                         night.map { clock($0.bedtime, calendar) } ?? "", night.map { clock($0.wake, calendar) } ?? "",
                         night.map { String($0.minutes) } ?? ""])
        }
        return render(rows)
    }

    static func kilos(_ grams: Int) -> String {
        var text = String(format: "%.3f", locale: Locale(identifier: "en_US_POSIX"), Double(grams) / 1000)
        while text.hasSuffix("0") { text.removeLast() }
        if text.hasSuffix(".") { text.removeLast() }
        return text.replacingOccurrences(of: ".", with: ",")
    }

    private static func clock(_ date: Date, _ calendar: Calendar) -> String {
        let minute = Daily.minuteOfDay(date, calendar: calendar)
        return String(format: "%02d:%02d", minute / 60, minute % 60)
    }

    private static func render(_ rows: [[String]]) -> String {
        "\u{FEFF}" + rows.map { $0.map(escape).joined(separator: ";") }.joined(separator: "\r\n") + "\r\n"
    }

    /// Un texte libre qui commence comme une formule est neutralisé, pour que le tableur ne l'exécute pas.
    private static func escape(_ field: String) -> String {
        var text = field
        if let first = text.first, "=+@".contains(first) || (first == "-" && Double(text.replacingOccurrences(of: ",", with: ".")) == nil) {
            text = "'" + text
        }
        guard text.contains(where: { ";\"\r\n".contains($0) || $0.isNewline }) else { return text }
        return "\"" + text.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}
