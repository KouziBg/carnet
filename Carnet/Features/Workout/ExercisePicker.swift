import SwiftUI

/// Liste d'exercices avec recherche. Sert à choisir, ou à gérer la bibliothèque.
@MainActor
struct ExercisePicker: View {
    enum Purpose { case choose(excluding: Set<UUID>, action: (Exercise) -> Void), manage }

    let purpose: Purpose
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    @State private var editing: Exercise?

    private var isManaging: Bool { if case .manage = purpose { true } else { false } }

    private var results: [Exercise] {
        let words = Self.fold(search).split(separator: " ")
        return store.activeExercises.filter { exercise in
            if case .choose(let excluded, _) = purpose, excluded.contains(exercise.id) { return false }
            let name = Self.fold(exercise.name + " " + exercise.group.title)
            return words.allSatisfy { name.contains($0) }
        }
    }

    private static func fold(_ text: String) -> String {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Format.french)
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                ScreenTitle(text: isManaging ? "Exercices" : "Ajouter")
                IconButton(symbol: "xmark", label: "Fermer") { dismiss() }
            }
            TextField("Chercher un exercice", text: $search)
                .textFieldStyle(.plain).font(.fun(.body, .bold)).autocorrectionDisabled()
                .padding(.horizontal, 14).frame(minHeight: 48).sticker(.paper, radius: 16, depth: 4)
            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(MuscleGroup.allCases, id: \.self) { group in
                        let items = results.filter { $0.group == group }
                        if !items.isEmpty {
                            Text(group.title).font(.fun(.headline, .black)).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 4)
                            ForEach(items) { row($0) }
                        }
                    }
                    if results.isEmpty { Text("Rien à ce nom. Tu peux le créer juste en dessous.").font(.fun(.body, .bold)).padding(.vertical, 20) }
                }
                .padding(.bottom, 8)
            }
            .scrollIndicators(.hidden)
            BigButton(title: "Créer un exercice", symbol: "plus") {
                editing = Exercise(name: search.trimmingCharacters(in: .whitespaces).capitalizedFirst, group: .chest, loadKind: .barbell)
            }
        }
        .foregroundStyle(Color.ink)
        .padding(16)
        .background(Ground(color: .grape))
        .sheet(item: $editing) { ExerciseEditor(exercise: $0).environment(store).plainSheet() }
    }

    private func row(_ exercise: Exercise) -> some View {
        Button {
            switch purpose {
            case .manage: editing = exercise
            case .choose(_, let action): action(exercise); dismiss()
            }
        } label: {
            HStack(spacing: 12) {
                Circle().fill(exercise.group.color).overlay(Circle().strokeBorder(Color.ink, lineWidth: 2.5)).frame(width: 22, height: 22)
                VStack(alignment: .leading, spacing: 0) {
                    Text(exercise.name).font(.fun(.headline)).multilineTextAlignment(.leading)
                    Text("\(exercise.loadKind.title), \(exercise.repMin) à \(exercise.repMax) reps").font(.fun(.caption, .bold))
                }
                Spacer(minLength: 0)
                Image(systemName: isManaging ? "pencil" : "plus").font(.fun(.headline, .black))
            }
            .padding(.horizontal, 14).padding(.vertical, 9)
        }
        .buttonStyle(ChunkyStyle(fill: .paper, radius: 18, depth: 4))
    }
}

@MainActor
struct ExerciseEditor: View {
    @State var exercise: Exercise
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var confirming = false

    private static let increments = [500, 1000, 1250, 2000, 2500, 5000, 10_000]
    private var isNew: Bool { store.exercise(exercise.id) == nil }
    private var cleanName: String { exercise.name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                HStack {
                    ScreenTitle(text: isNew ? "Nouvel exercice" : "Exercice")
                    IconButton(symbol: "xmark", label: "Fermer sans enregistrer") { dismiss() }
                }
                TextField("Nom de l'exercice", text: $exercise.name)
                    .textFieldStyle(.plain).font(.fun(.title3, .black))
                    .padding(.horizontal, 14).frame(minHeight: 54).sticker(.paper, radius: 18, depth: 4)
                choices("Muscle", MuscleGroup.allCases, selected: exercise.group, title: \.title, color: \.color) { exercise.group = $0 }
                choices("Charge", LoadKind.allCases, selected: exercise.loadKind, title: \.title, color: { _ in .sun }) { exercise.loadKind = $0 }
                VStack(spacing: 12) {
                    ValueStepper(label: "Reps minimum", text: "\(exercise.repMin)", canLower: exercise.repMin > 1, canRaise: exercise.repMin < exercise.repMax) { exercise.repMin += $0 }
                    ValueStepper(label: "Reps maximum", text: "\(exercise.repMax)", canLower: exercise.repMax > exercise.repMin, canRaise: exercise.repMax < 50) { exercise.repMax += $0 }
                    ValueStepper(label: "Palier de charge", text: "\(Format.kilos(exercise.incrementGrams)) kg",
                                 canLower: exercise.incrementGrams > Self.increments[0], canRaise: exercise.incrementGrams < Self.increments[Self.increments.count - 1]) { step in
                        let next = step > 0 ? Self.increments.first { $0 > exercise.incrementGrams } : Self.increments.last { $0 < exercise.incrementGrams }
                        exercise.incrementGrams = next ?? exercise.incrementGrams
                    }
                    Toggle(isOn: $exercise.isUnilateral) {
                        VStack(alignment: .leading) {
                            Text("Un côté à la fois").font(.fun(.body, .bold))
                            Text("Note les reps du côté le plus faible").font(.fun(.caption, .semibold))
                        }
                    }
                    .toggleStyle(.switch).tint(.leaf)
                }
                .padding(16).sticker(.paper, radius: 22)
                Text("Ces réglages valent pour les prochaines séances. L'historique ne change pas.").font(.fun(.subheadline, .bold)).frame(maxWidth: .infinity, alignment: .leading)
                BigButton(title: "Enregistrer", symbol: "checkmark") {
                    exercise.name = cleanName
                    store.save(exercise)
                    dismiss()
                }
                .disabled(cleanName.isEmpty)
                if !isNew {
                    Button("Retirer cet exercice") { confirming = true }.font(.fun(.headline, .bold)).underline().buttonStyle(.plain).frame(minHeight: 44)
                }
            }
            .padding(16)
        }
        .foregroundStyle(Color.ink)
        .background(Ground(color: exercise.group.color))
        .confirmationDialog("Retirer « \(cleanName) » ?", isPresented: $confirming, titleVisibility: .visible) {
            Button("Retirer", role: .destructive) { store.remove(exercise: exercise.id); dismiss() }
        } message: {
            Text("Il disparaît de la liste et de tes modèles. Ses séries passées restent dans l'historique.")
        }
    }

    private func choices<T: Hashable>(_ title: String, _ options: [T], selected: T, title name: @escaping (T) -> String,
                                      color: @escaping (T) -> Color, pick: @escaping (T) -> Void) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.fun(.headline, .black))
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible())], spacing: 8) {
                ForEach(options, id: \.self) { option in
                    Button { pick(option) } label: {
                        Text(name(option)).font(.fun(.subheadline, .black)).lineLimit(2).minimumScaleFactor(0.7).multilineTextAlignment(.center)
                            .padding(.horizontal, 6).frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(ChunkyStyle(fill: option == selected ? color(option) : .mist, radius: 14, depth: option == selected ? 4 : 2))
                    .accessibilityAddTraits(option == selected ? .isSelected : [])
                }
            }
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading).sticker(.paper, radius: 22)
    }
}
