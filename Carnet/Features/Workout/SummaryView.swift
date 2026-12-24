import SwiftUI

/// Bilan de fin de séance.
@MainActor
struct SummaryView: View {
    let sessionID: UUID
    let resume: () -> Void
    let close: () -> Void

    @Environment(Store.self) private var store
    @State private var note = ""
    @State private var party = 0

    private static let titles = ["Énorme !", "Bien joué !", "Quelle séance !", "Propre, net !", "La fonte a pleuré !"]

    var body: some View {
        if let session = store.session(sessionID) {
            VStack(spacing: 10) {
                ScrollView {
                    VStack(spacing: 14) {
                        Fonte(mood: .party, color: .tomato, size: 150).padding(.top, 10)
                        Text(Self.titles[session.setCount % Self.titles.count]).font(.system(size: 42, weight: .black, design: .rounded)).minimumScaleFactor(0.6).lineLimit(1)
                        HStack(spacing: 12) {
                            stat(Format.duration(minutes: minutes(session)), "de séance", .sky)
                            stat("\(session.setCount)", session.setCount > 1 ? "séries" : "série", .leaf)
                        }
                        tonnage(session)
                        ForEach(session.exercises.filter { !$0.sets.isEmpty }) { row($0) }
                        TextField("Une note pour plus tard ?", text: $note, axis: .vertical)
                            .textFieldStyle(.plain).font(.fun(.body, .bold)).lineLimit(1...4)
                            .padding(14).sticker(.paper, radius: 18, depth: 4)
                    }
                    .padding(.horizontal, 16).padding(.bottom, 10)
                }
                .scrollIndicators(.hidden)
                VStack(spacing: 4) {
                    BigButton(title: "Rentrer au vestiaire", symbol: "checkmark") { store.setNote(note, for: sessionID); close() }
                    Button("Oups, reprendre la séance") { store.setNote(note, for: sessionID); resume() }
                        .font(.fun(.headline, .bold)).underline().buttonStyle(.plain).frame(minHeight: 40)
                }
                .padding(.horizontal, 16)
            }
            .overlay { Confetti(trigger: party) }
            .sensoryFeedback(.success, trigger: party)
            .onAppear { note = session.note; party += 1 }
            .onDisappear { store.setNote(note, for: sessionID) }
        }
    }

    private func minutes(_ session: WorkoutSession) -> Int {
        Int(((session.endedAt ?? session.startedAt).timeIntervalSince(session.startedAt) / 60).rounded())
    }

    private func stat(_ value: String, _ label: String, _ color: Color) -> some View {
        VStack(spacing: 0) {
            Text(value).font(.fun(.largeTitle, .black)).lineLimit(1).minimumScaleFactor(0.5)
            Text(label).font(.fun(.subheadline, .bold))
        }
        .padding(12).frame(maxWidth: .infinity).sticker(color, radius: 22)
    }

    @ViewBuilder private func tonnage(_ session: WorkoutSession) -> some View {
        let total = Training.tonnage(session, exercises: store.exercisesByID)
        if let match = FunWeight.match(grams: total) {
            VStack(spacing: 2) {
                Text("\(Format.number(total / 1000)) kg soulevés").font(.fun(.title2, .black))
                Text("Soit environ \(Format.count(match.count, match.item.singular, match.item.plural)). Tranquille.").font(.fun(.body, .bold)).multilineTextAlignment(.center)
            }
            .padding(14).frame(maxWidth: .infinity).sticker(.sun, radius: 22)
        }
    }

    private func row(_ item: SessionExercise) -> some View {
        let exercise = store.exercise(item.exerciseID)
        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(exercise?.name ?? "").font(.fun(.headline, .black))
                Text(SetsText.make(item, exercise?.loadKind)).font(.fun(.subheadline, .bold))
            }
            Spacer(minLength: 0)
            if item.plannedSets > 0 && Training.reachedMilestone(item) {
                Text("Palier !").font(.fun(.subheadline, .black)).padding(.horizontal, 10).padding(.vertical, 5).sticker(.sun, radius: 11, depth: 3).rotationEffect(.degrees(4))
            }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).sticker(.paper, radius: 20, depth: 4)
    }
}

/// « 80 kg × 12, 12, 11 », ou chaque série en entier si la charge change.
enum SetsText {
    static func make(_ item: SessionExercise, _ kind: LoadKind?) -> String {
        let sets = item.workingSets
        guard let first = sets.first else { return "Échauffement seulement" }
        if sets.allSatisfy({ $0.grams == first.grams }) {
            return "\(Format.load(first.grams, kind)) kg × " + sets.map { "\($0.reps)" }.joined(separator: ", ")
        }
        return sets.map { "\(Format.load($0.grams, kind)) × \($0.reps)" }.joined(separator: ", ")
    }
}
