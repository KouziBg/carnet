import Foundation

/// Un jour du calendrier local, au format AAAA-MM-JJ.
/// Il est figé au moment de la saisie : voyager ne déplace pas une donnée passée.
struct DayKey: Hashable, Comparable, Sendable {
    let year: Int
    let month: Int
    let day: Int

    init(_ date: Date, calendar: Calendar = .current) {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        let parts = gregorian.dateComponents([.year, .month, .day], from: date)
        year = parts.year ?? 1970
        month = parts.month ?? 1
        day = parts.day ?? 1
    }

    init?(_ string: String) {
        let parts = string.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3, parts[0].count == 4, parts[1].count == 2, parts[2].count == 2,
              let y = Int(parts[0]), let m = Int(parts[1]), let d = Int(parts[2]) else { return nil }
        guard let date = Self.utc.date(from: DateComponents(year: y, month: m, day: d)) else { return nil }
        let check = Self.utc.dateComponents([.year, .month, .day], from: date)
        guard check.year == y, check.month == m, check.day == d else { return nil }
        year = y
        month = m
        day = d
    }

    private init(utcDate: Date) {
        let parts = Self.utc.dateComponents([.year, .month, .day], from: utcDate)
        year = parts.year ?? 1970
        month = parts.month ?? 1
        day = parts.day ?? 1
    }

    /// Calcul en UTC, pour que les changements d'heure n'aient aucun effet.
    func adding(days: Int) -> DayKey {
        DayKey(utcDate: utcMidnight.addingTimeInterval(Double(days) * 86_400))
    }

    /// Nombre de jours entre `other` et ce jour.
    func days(since other: DayKey) -> Int {
        Int((utcMidnight.timeIntervalSince(other.utcMidnight) / 86_400).rounded())
    }

    /// Début du jour dans le calendrier donné, pour l'affichage et HealthKit.
    func start(in calendar: Calendar = .current) -> Date {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        let date = gregorian.date(from: DateComponents(year: year, month: month, day: day)) ?? utcMidnight
        return gregorian.startOfDay(for: date)
    }

    /// Lundi de la semaine de ce jour.
    var monday: DayKey {
        let weekday = Self.utc.component(.weekday, from: utcMidnight) // 1 = dimanche
        return adding(days: -((weekday + 5) % 7))
    }

    static func < (a: DayKey, b: DayKey) -> Bool {
        (a.year, a.month, a.day) < (b.year, b.month, b.day)
    }

    private var utcMidnight: Date {
        Self.utc.date(from: DateComponents(year: year, month: month, day: day)) ?? Date(timeIntervalSince1970: 0)
    }

    private static let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }()
}

extension DayKey: CustomStringConvertible {
    var description: String { String(format: "%04d-%02d-%02d", year, month, day) }
}

extension DayKey: Codable {
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        guard let key = DayKey(raw) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Jour invalide : \(raw)")
        }
        self = key
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(description)
    }
}
