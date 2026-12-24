import XCTest
@testable import Carnet

final class DataTests: XCTestCase {
    private var folder = URL(fileURLWithPath: "/")
    private let now = Date(timeIntervalSince1970: 1_798_000_000.123)

    override func setUp() {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent("carnet-tests-\(UUID().uuidString)")
    }

    override func tearDown() { try? FileManager.default.removeItem(at: folder) }

    private func sample() -> Journal {
        var journal = Catalog.starter()
        let day = DayKey("2026-12-24")!
        var item = SessionExercise(exercise: journal.exercises[0], plannedSets: 3)
        item.sets = [SetEntry(reps: 10, grams: 82_500, rir: 4, at: now), SetEntry(reps: 5, grams: 40_000, isWarmup: true, at: now)]
        journal.sessions = [WorkoutSession(title: "Haut; \"A\"", templateID: journal.templates[0].id, day: day, startedAt: now,
                                           endedAt: now.addingTimeInterval(60), note: "=1+1\nlourd", exercises: [item])]
        journal.weights = [WeightEntry(day: day, grams: 78_400, at: now)]
        journal.nutrients = [NutrientTotal(day: day, nutrient: .energy, amount: 2350)]
        journal.sleeps = [Daily.sleep(day: day, bedMinute: 1400, wakeMinute: 420)]
        return journal
    }

    func testCatalogIsConsistent() throws {
        let journal = Catalog.starter()
        try JournalCoding.validate(journal)
        XCTAssertEqual(journal.exercises.count, 50)
        XCTAssertEqual(Set(journal.exercises.compactMap(\.catalogKey)).count, 50)
        XCTAssertEqual(journal.templates.map(\.items.count), [5, 4, 5])
    }

    func testExportThenRestoreIsIdentical() throws {
        let journal = sample()
        XCTAssertEqual(try JournalCoding.decode(JournalCoding.encode(journal, pretty: true)), journal)
    }

    func testUnknownNutrientSurvives() throws {
        var journal = sample()
        journal.nutrients.append(NutrientTotal(day: DayKey("2026-12-24")!, nutrient: Nutrient(rawValue: "potassium_mg"), amount: 3500))
        XCTAssertEqual(try JournalCoding.decode(JournalCoding.encode(journal)), journal)
    }

    func testBadFilesAreRefused() throws {
        XCTAssertThrowsError(try JournalCoding.decode(Data("bonjour".utf8))) { XCTAssertEqual($0 as? JournalError, .unreadable) }
        XCTAssertThrowsError(try JournalCoding.decode(Data(#"{"format":99}"#.utf8))) { XCTAssertEqual($0 as? JournalError, .newerFormat(99)) }
        var journal = sample()
        journal.exercises.removeFirst()
        let data = try JournalCoding.encode(journal)
        XCTAssertThrowsError(try JournalCoding.decode(data))
        journal = sample()
        journal.weights.append(journal.weights[0])
        XCTAssertThrowsError(try JournalCoding.validate(journal))
    }

    func testFileRoundTripAndFirstLaunch() throws {
        let file = JournalFile(folder: folder)
        XCTAssertEqual(file.load(), .firstLaunch)
        let journal = sample()
        try file.save(journal)
        XCTAssertEqual(file.load(), .loaded(journal))
    }

    func testDamagedFileFallsBackToYesterday() throws {
        let file = JournalFile(folder: folder)
        let old = sample()
        try file.save(old)
        var new = old
        new.weights = []
        try file.save(new, now: Date().addingTimeInterval(86_400))
        try Data("{".utf8).write(to: file.main)
        XCTAssertEqual(file.load(), .recovered(old))
        // L'original abîmé est gardé de côté.
        let names = try FileManager.default.contentsOfDirectory(atPath: folder.path)
        XCTAssertTrue(names.contains { $0.hasPrefix("journal.illisible-") })
        XCTAssertFalse(names.contains("journal.json"))
    }

    func testNewerFileIsNeverReplaced() throws {
        let file = JournalFile(folder: folder)
        try file.save(sample())
        try file.save(sample(), now: Date().addingTimeInterval(86_400))
        let future = Data(#"{"format":99}"#.utf8)
        try future.write(to: file.main)
        guard case .failed = file.load() else { return XCTAssertTrue(false, "le fichier devait être refusé") }
        XCTAssertEqual(try Data(contentsOf: file.main), future)
    }

    func testCSV() {
        let sets = CSVExport.sets(sample())
        XCTAssertTrue(sets.contains(";82,5;10;4+;"))
        XCTAssertTrue(sets.contains("\"Haut; \"\"A\"\"\""))
        XCTAssertTrue(sets.contains("\"'=1+1\nlourd\""))
        XCTAssertTrue(CSVExport.days(sample()).contains("2026-12-24;78,4;2350;;23:20;07:00;460"))
        XCTAssertEqual(CSVExport.kilos(-7_500), "-7,5")
        XCTAssertEqual(CSVExport.kilos(100_000), "100")
    }
}
