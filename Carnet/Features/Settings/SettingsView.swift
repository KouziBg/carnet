import SwiftUI
import UniformTypeIdentifiers

@MainActor
struct SettingsView: View {
    private struct Export: Identifiable { let id = UUID(); let document: JournalDocument, type: UTType, name: String, isBackup: Bool }
    private enum TargetPad: String, Identifiable { case energy, protein; var id: String { rawValue } }

    @Environment(Store.self) private var store
    @State private var managing = false
    @State private var target: TargetPad?
    @State private var export: Export?
    @State private var importing = false
    /// Sauvegarde lue et contrôlée, en attente d'un accord.
    @State private var incoming: Journal?
    @State private var message: String?

    private var preferences: Preferences { store.journal.preferences }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                ScreenTitle(text: "Réglages").padding(.top, 6)
                card("Mes données", .paper) {
                    Text(preferences.lastExportAt.map { "Dernière sauvegarde : \(Format.relativeDay(DayKey($0), today: DayKey(Date())).lowercased())." }
                         ?? "Aucune sauvegarde pour l'instant. Tout vit sur cet iPhone, alors pense à exporter.")
                        .font(.fun(.subheadline, .bold)).frame(maxWidth: .infinity, alignment: .leading)
                    BigButton(title: "Sauvegarder", symbol: "square.and.arrow.up.fill", action: exportBackup)
                    HStack(spacing: 10) {
                        small("Séries CSV") { exportCSV(0) }
                        small("Jours CSV") { exportCSV(1) }
                    }
                    small("Restaurer une sauvegarde") { importing = true }
                    Text("Le fichier n'est pas chiffré : range-le dans un endroit sûr.").font(.fun(.caption, .bold)).frame(maxWidth: .infinity, alignment: .leading)
                }
                card("Objectifs", .leaf) {
                    goal("Calories", .energy, "kcal", .energy)
                    goal("Protéines", .protein, "g", .protein)
                }
                card("Rappels", .candy) {
                    toggle("Pesée du matin", isOn: preferences.weighInReminder) { on in setReminder { $0.weighInReminder = on } }
                    if preferences.weighInReminder {
                        HStack {
                            Text("Heure").font(.fun(.body, .bold))
                            Spacer()
                            ClockPicker(label: "Heure du rappel", minute: preferences.weighInMinute) { minute in
                                store.setPreferences { $0.weighInMinute = minute }
                                Reminders.apply(store.journal.preferences)
                            }
                        }
                    }
                    toggle("Sauvegarde le dimanche à 18 h", isOn: preferences.exportReminder) { on in setReminder { $0.exportReminder = on } }
                }
                card("Exercices", .sky) { small("Gérer mes exercices") { managing = true } }
                HStack(spacing: 14) {
                    Fonte(mood: .happy, color: .sun, size: 90)
                    SpeechBubble(text: "Pas de compte, pas de serveur, pas de pub. Juste toi, moi et de la fonte.")
                }
            }
            .padding(.horizontal, 16).padding(.bottom, 12)
        }
        .scrollIndicators(.hidden)
        .sheet(isPresented: $managing) { ExercisePicker(purpose: .manage).environment(store).plainSheet() }
        .sheet(item: $target) { targetPad($0) }
        .fileExporter(isPresented: Binding(get: { export != nil }, set: { if !$0 { export = nil } }), document: export?.document,
                      contentType: export?.type ?? .json, defaultFilename: export?.name) { [isBackup = export?.isBackup ?? false] result in
            switch result {
            case .success: if isBackup { store.setPreferences { $0.lastExportAt = Date() } }
            case .failure(let error): message = error.localizedDescription
            }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            do { incoming = try JournalDocument.read(result.get()) } catch { message = error.localizedDescription }
        }
        .confirmationDialog("Remplacer toutes tes données ?", isPresented: Binding(get: { incoming != nil }, set: { if !$0 { incoming = nil } }),
                            titleVisibility: .visible, presenting: incoming) { journal in
            Button("Tout remplacer", role: .destructive) { restore(journal) }
            Button("Sauvegarder d'abord l'actuel") { exportBackup() }
        } message: { journal in
            Text("Cette sauvegarde contient \(Format.count(journal.sessions.count, "séance")) et \(Format.count(journal.weights.count, "pesée")). Elle remplacera les \(Format.count(store.journal.sessions.count, "séance")) et \(Format.count(store.journal.weights.count, "pesée")) de cet iPhone.")
        }
        .alert("Oups", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) { Button("Compris") {} } message: { Text(message ?? "") }
    }

    // MARK: Actions

    private func exportBackup() {
        do {
            let data = try JournalCoding.encode(store.journal, pretty: true)
            export = Export(document: JournalDocument(data: data), type: .json, name: "carnet-\(DayKey(Date()))", isBackup: true)
        } catch { message = error.localizedDescription }
    }

    private func exportCSV(_ index: Int) {
        let file = CSVExport.files(store.journal)[index]
        export = Export(document: JournalDocument(data: Data(file.text.utf8)), type: .commaSeparatedText, name: file.name, isBackup: false)
    }

    private func restore(_ journal: Journal) {
        store.replaceAll(with: journal)
        Reminders.apply(journal.preferences)
        message = "Sauvegarde restaurée."
    }

    private func setReminder(_ edit: @escaping (inout Preferences) -> Void) {
        store.setPreferences(edit)
        Task {
            let wanted = store.journal.preferences.weighInReminder || store.journal.preferences.exportReminder
            if wanted, await !Reminders.requestAccess() {
                store.setPreferences { $0.weighInReminder = false; $0.exportReminder = false }
                message = "Les notifications sont bloquées. Active-les dans Réglages > Notifications > Carnet."
            }
            Reminders.apply(store.journal.preferences)
        }
    }

    // MARK: Morceaux

    private func card(_ title: String, _ color: Color, @ViewBuilder content: () -> some View) -> some View {
        VStack(spacing: 12) {
            Text(title).font(.fun(.title3, .black)).frame(maxWidth: .infinity, alignment: .leading)
            content()
        }
        .padding(16).sticker(color, radius: 24)
    }

    private func small(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Text(title).font(.fun(.headline, .black)).lineLimit(1).minimumScaleFactor(0.7).padding(.horizontal, 10).frame(maxWidth: .infinity, minHeight: 46) }
            .buttonStyle(ChunkyStyle(fill: .mist, radius: 16, depth: 4))
    }

    private func toggle(_ title: String, isOn: Bool, set: @escaping (Bool) -> Void) -> some View {
        Toggle(title, isOn: Binding(get: { isOn }, set: set)).toggleStyle(.switch).font(.fun(.body, .bold)).tint(.ink)
    }

    private func goal(_ title: String, _ nutrient: Nutrient, _ unit: String, _ pad: TargetPad) -> some View {
        HStack {
            Text(title).font(.fun(.body, .bold))
            Spacer()
            Button { target = pad } label: {
                Text(store.target(nutrient).map { "\(Format.number($0)) \(unit)" } ?? "Choisir").font(.fun(.headline, .black)).padding(.horizontal, 14).frame(minHeight: 44)
            }
            .buttonStyle(ChunkyStyle(fill: .paper, radius: 15, depth: 4))
        }
    }

    private func targetPad(_ pad: TargetPad) -> some View {
        let nutrient: Nutrient = pad == .energy ? .energy : .protein
        let range = pad == .energy ? Daily.kcalRange : Daily.proteinRange
        let amount = store.target(nutrient)
        return NumberPad(title: pad == .energy ? "Objectif de calories" : "Objectif de protéines", unit: pad == .energy ? "kcal" : "g", decimals: false,
                         initial: amount.map(String.init) ?? "", isValid: { $0 >= 1 && range.contains(Int($0)) },
                         onErase: amount == nil ? nil : { store.setTarget(nil, nutrient) }, onDone: { store.setTarget(Int($0), nutrient) })
            .plainSheet(height: NumberPad.height)
    }
}
