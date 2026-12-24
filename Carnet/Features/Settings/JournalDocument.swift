import SwiftUI
import UniformTypeIdentifiers

/// Fichier écrit par l'export.
struct JournalDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.json, .commaSeparatedText]
    let data: Data

    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }

    /// Lit et contrôle une sauvegarde choisie par l'utilisateur.
    static func read(_ url: URL) throws -> Journal {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else { throw JournalError.unreadable }
        return try JournalCoding.decode(data)
    }
}
