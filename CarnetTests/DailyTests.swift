import XCTest
@testable import Carnet

final class DailyTests: XCTestCase {
    private var paris: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
        return calendar
    }

    func testDayKeyParsing() {
        XCTAssertEqual(DayKey("2026-02-28")?.description, "2026-02-28")
        XCTAssertNil(DayKey("2026-02-30"))
        XCTAssertNil(DayKey("2026-2-3"))
        XCTAssertNil(DayKey("hier"))
    }

    func testDayKeyArithmetic() {
        let day = DayKey("2026-12-31")!
        XCTAssertEqual(day.adding(days: 1).description, "2027-01-01")
        XCTAssertEqual(day.days(since: DayKey("2026-12-24")!), 7)
        XCTAssertEqual(DayKey("2026-12-24")!.monday.description, "2026-12-21")
        XCTAssertEqual(DayKey("2026-12-27")!.monday.description, "2026-12-21")
        XCTAssertEqual(DayKey("2026-12-21")!.monday.description, "2026-12-21")
    }

    func testDayKeyFollowsTimeZone() {
        let date = ISO8601DateFormatter().date(from: "2026-12-24T23:30:00Z")!
        var tokyo = paris
        tokyo.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        XCTAssertEqual(DayKey(date, calendar: paris).description, "2026-12-25")
        XCTAssertEqual(DayKey(date, calendar: tokyo).description, "2026-12-25")
        var newYork = paris
        newYork.timeZone = TimeZone(identifier: "America/New_York")!
        XCTAssertEqual(DayKey(date, calendar: newYork).description, "2026-12-24")
    }

    func testDaysAcrossClockChange() {
        // Passage à l'heure d'été en France le 29 mars 2026.
        XCTAssertEqual(DayKey("2026-03-28")!.adding(days: 2).description, "2026-03-30")
        XCTAssertEqual(DayKey("2026-03-30")!.days(since: DayKey("2026-03-28")!), 2)
    }

    func testWeightAverage() {
        let today = DayKey("2026-12-24")!
        func entry(_ daysAgo: Int, _ grams: Int) -> WeightEntry {
            WeightEntry(day: today.adding(days: -daysAgo), grams: grams, at: Date())
        }
        XCTAssertNil(Daily.weightAverage([entry(0, 80_000), entry(1, 81_000)], endingOn: today))
        XCTAssertEqual(Daily.weightAverage([entry(0, 80_000), entry(3, 81_000), entry(6, 82_000), entry(7, 200_000)], endingOn: today), 81_000)
    }

    func testSleepCrossesMidnight() {
        let day = DayKey("2026-12-24")!
        let night = Daily.sleep(day: day, bedMinute: 23 * 60 + 15, wakeMinute: 7 * 60, calendar: paris)
        XCTAssertEqual(night.minutes, 465)
        XCTAssertEqual(DayKey(night.bedtime, calendar: paris).description, "2026-12-23")
        let late = Daily.sleep(day: day, bedMinute: 60, wakeMinute: 7 * 60, calendar: paris)
        XCTAssertEqual(late.minutes, 360)
        XCTAssertEqual(DayKey(late.bedtime, calendar: paris).description, "2026-12-24")
    }

    func testSleepDuringClockChange() {
        let night = Daily.sleep(day: DayKey("2026-03-29")!, bedMinute: 23 * 60, wakeMinute: 7 * 60, calendar: paris)
        XCTAssertEqual(night.minutes, 7 * 60)
    }
}
