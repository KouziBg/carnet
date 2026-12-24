import Foundation
import SwiftUI

enum Format {
    static let french = Locale(identifier: "fr_FR")

    static func kilos(_ grams: Int) -> String {
        (Double(grams) / 1000).formatted(.number.precision(.fractionLength(0...2)).locale(french)).replacingOccurrences(of: "-", with: "−")
    }

    /// Charge telle qu'on la lit : « +5 » pour un lest, « −10 » pour une assistance.
    static func load(_ grams: Int, _ kind: LoadKind?) -> String {
        kind == .bodyweight && grams > 0 ? "+\(kilos(grams))" : kilos(grams)
    }

    static func number(_ value: Int) -> String { value.formatted(.number.locale(french)) }

    static func duration(minutes: Int) -> String {
        minutes < 60 ? "\(minutes) min" : "\(minutes / 60) h \(String(format: "%02d", minutes % 60))"
    }

    static func clock(_ date: Date) -> String { date.formatted(.dateTime.hour().minute().locale(french)) }
    static func clock(minute: Int) -> String { String(format: "%02d:%02d", minute / 60, minute % 60) }

    static func shortDay(_ day: DayKey) -> String {
        day.start().formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).locale(french))
    }

    static func relativeDay(_ day: DayKey, today: DayKey) -> String {
        switch today.days(since: day) {
        case 0: "Aujourd'hui"
        case 1: "Hier"
        default: day.start().formatted(.dateTime.weekday(.wide).day().month(.wide).locale(french)).capitalizedFirst
        }
    }

    static func count(_ value: Int, _ singular: String, _ plural: String? = nil) -> String {
        "\(number(value)) \(value > 1 ? plural ?? singular + "s" : singular)"
    }
}

extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}

extension MuscleGroup {
    var title: String {
        switch self {
        case .chest: "Pectoraux"
        case .back: "Dos"
        case .shoulders: "Épaules"
        case .arms: "Bras"
        case .legs: "Jambes"
        case .core: "Abdos"
        }
    }

    var color: Color {
        switch self {
        case .chest: .tomato
        case .back: .sky
        case .shoulders: .sun
        case .arms: .candy
        case .legs: .leaf
        case .core: .grape
        }
    }
}

extension LoadKind {
    var title: String {
        switch self {
        case .barbell: "Barre"
        case .machine: "Machine, poulie, autre"
        case .dumbbell: "Haltères"
        case .bodyweight: "Poids du corps"
        }
    }

    /// Ce que signifie le chiffre noté.
    var hint: String {
        switch self {
        case .barbell: "Charge avec la barre"
        case .machine: "Charge totale"
        case .dumbbell: "Charge d'un haltère"
        case .bodyweight: "Lest ajouté, négatif si assistance"
        }
    }
}
