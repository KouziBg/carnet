import Foundation

/// Lit et écrit la base locale. L'écriture est atomique : un arrêt brutal laisse l'ancien fichier intact.
struct JournalFile: Sendable {
    enum LoadResult: Equatable {
        case firstLaunch
        case loaded(Journal)
        /// Le fichier principal était illisible : il est mis de côté et la copie de la veille prend le relais.
        case recovered(Journal)
        /// Rien de lisible. On ne remplace rien sans l'accord de l'utilisateur.
        case failed(String)
    }

    let folder: URL

    var main: URL { folder.appendingPathComponent("journal.json") }
    var backup: URL { folder.appendingPathComponent("journal.veille.json") }

    static func standard() -> JournalFile {
        JournalFile(folder: URL.applicationSupportDirectory.appendingPathComponent("Carnet", isDirectory: true))
    }

    func load() -> LoadResult {
        let files = FileManager.default
        let hasMain = files.fileExists(atPath: main.path), hasBackup = files.fileExists(atPath: backup.path)
        guard hasMain || hasBackup else { return .firstLaunch }
        var problem: Error = JournalError.unreadable
        if hasMain {
            do { return .loaded(try JournalCoding.decode(Data(contentsOf: main))) } catch { problem = error }
            // Un fichier plus récent que l'app est sain : surtout ne pas le remplacer par une vieille copie.
            if case JournalError.newerFormat = problem { return .failed(problem.localizedDescription) }
        }
        guard hasBackup, let journal = try? JournalCoding.decode(Data(contentsOf: backup)) else {
            return .failed(problem.localizedDescription)
        }
        if hasMain { try? setAside() }
        return .recovered(journal)
    }

    /// Garde le fichier illisible à côté, pour pouvoir l'examiner.
    func setAside() throws {
        let name = "journal.illisible-\(Int(Date().timeIntervalSince1970)).json"
        try FileManager.default.moveItem(at: main, to: folder.appendingPathComponent(name))
    }

    func save(_ journal: Journal, now: Date = Date()) throws {
        let files = FileManager.default
        try files.createDirectory(at: folder, withIntermediateDirectories: true)
        try rotateBackup(now: now)
        try JournalCoding.encode(journal).write(to: main, options: .atomic)
    }

    /// Avant la première écriture du jour, garde une copie de l'état précédent.
    private func rotateBackup(now: Date) throws {
        let files = FileManager.default
        guard files.fileExists(atPath: main.path) else { return }
        let modified = try files.attributesOfItem(atPath: main.path)[.modificationDate] as? Date ?? .distantPast
        guard DayKey(modified) != DayKey(now) || !files.fileExists(atPath: backup.path) else { return }
        try Data(contentsOf: main).write(to: backup, options: .atomic)
    }
}
