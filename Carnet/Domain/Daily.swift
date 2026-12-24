import Foundation

enum Daily {
    static let kcalRange = 0...20_000
    static let proteinRange = 0...1_000
    static let weightRange = 20_000...400_000

    /// Moyenne des pesées des 7 jours finissant à `day`. Rien en dessous de 3 pesées.
    static func weightAverage(_ entries: [WeightEntry], endingOn day: DayKey) -> Int? {
        let start = day.adding(days: -6)
        let window = entries.filter { $0.day >= start && $0.day <= day }
        guard window.count >= 3 else { return nil }
        return Int((Double(window.reduce(0) { $0 + $1.grams }) / Double(window.count)).rounded())
    }

    /// Construit une nuit à partir de deux heures d'horloge, pour un réveil le jour donné.
    /// Un coucher plus tard que le réveil a eu lieu la veille.
    static func sleep(day: DayKey, bedMinute: Int, wakeMinute: Int, calendar: Calendar = .current) -> SleepEntry {
        let bedDay = bedMinute >= wakeMinute ? day.adding(days: -1) : day
        return SleepEntry(day: day,
                          bedtime: date(bedDay, minute: bedMinute, calendar: calendar),
                          wake: date(day, minute: wakeMinute, calendar: calendar))
    }

    static func minuteOfDay(_ date: Date, calendar: Calendar = .current) -> Int {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }

    private static func date(_ day: DayKey, minute: Int, calendar: Calendar) -> Date {
        let start = day.start(in: calendar)
        return calendar.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: start)
            ?? start.addingTimeInterval(Double(minute) * 60)
    }
}
