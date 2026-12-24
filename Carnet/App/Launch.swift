import SwiftUI

/// Ouverture de la base au démarrage.
@MainActor
enum Launch {
    case ready(Store, recovered: Bool)
    case blocked(String)

    static func run(file: JournalFile) -> Launch {
        switch file.load() {
        case .firstLaunch: .ready(Store(journal: Catalog.starter(), file: file), recovered: false)
        case .loaded(let journal): .ready(Store(journal: journal, file: file), recovered: false)
        case .recovered(let journal): .ready(Store(journal: journal, file: file), recovered: true)
        case .failed(let message): .blocked(message)
        }
    }

    /// Repart d'une sauvegarde ou de zéro. L'ancien fichier est mis de côté, jamais effacé.
    static func restart(file: JournalFile, with journal: Journal) -> Launch {
        do {
            if FileManager.default.fileExists(atPath: file.main.path) { try file.setAside() }
            try file.save(journal)
            return .ready(Store(journal: journal, file: file), recovered: false)
        } catch {
            return .blocked(error.localizedDescription)
        }
    }
}

/// La base existe mais ne s'ouvre pas : on explique, sans rien écraser.
@MainActor
struct BlockedView: View {
    let message: String
    let restart: (Journal) -> Void
    @State private var importing = false
    @State private var confirming = false
    @State private var problem: String?

    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            Fonte(mood: .sleepy, color: .sky, size: 150)
            Text("Je n'arrive pas à ouvrir tes données").font(.fun(.title, .black)).multilineTextAlignment(.center)
            Text(problem ?? message).font(.fun(.body, .semibold)).multilineTextAlignment(.center)
            Text("Rien n'a été effacé.").font(.fun(.body, .bold))
            Spacer()
            BigButton(title: "Restaurer une sauvegarde", symbol: "arrow.down.doc.fill") { importing = true }
            BigButton(title: "Repartir de zéro", fill: .paper) { confirming = true }
        }
        .foregroundStyle(Color.ink)
        .padding(20)
        .background(Ground(color: .tomato))
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            do { restart(try JournalDocument.read(result.get())) } catch { problem = error.localizedDescription }
        }
        .confirmationDialog("Repartir avec un carnet vide ?", isPresented: $confirming, titleVisibility: .visible) {
            Button("Repartir de zéro", role: .destructive) { restart(Catalog.starter()) }
        } message: {
            Text("L'ancien fichier reste sur l'iPhone, mais l'app ne l'utilisera plus.")
        }
    }
}
