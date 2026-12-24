import Charts
import SwiftUI

@MainActor
struct ProgressScreen: View {
    let today: DayKey
    enum Section: String, CaseIterable { case exercises = "Exercices", sessions = "Séances", weight = "Poids" }

    @Environment(Store.self) private var store
    @State var section = Section.exercises
    @State private var exercise: Exercise?
    @State private var session: WorkoutSession?

    var body: some View {
        VStack(spacing: 10) {
            ScreenTitle(text: "Progrès").padding(.top, 6)
            HStack(spacing: 8) {
                ForEach(Section.allCases, id: \.self) { item in
                    Button { section = item } label: {
                        Text(item.rawValue).font(.fun(.subheadline, .black)).lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity, minHeight: 42)
                    }
                    .buttonStyle(ChunkyStyle(fill: section == item ? .sun : .paper, radius: 15, depth: 4))
                    .accessibilityAddTraits(section == item ? .isSelected : [])
                }
            }
            ScrollView {
                VStack(spacing: 12) {
                    switch section {
                    case .exercises: exercises
                    case .sessions: sessions
                    case .weight: WeightBoard(today: today)
                    }
                }
                .padding(.bottom, 12)
            }
            .scrollIndicators(.hidden)
        }
        .padding(.horizontal, 16)
        .sheet(item: $exercise) { ExerciseHistory(exercise: $0, today: today).environment(store).plainSheet() }
        .sheet(item: $session) { SessionDetail(sessionID: $0.id, today: today).environment(store).plainSheet() }
    }

    @ViewBuilder private var exercises: some View {
        let done = practiced
        if done.isEmpty { nothing("Termine une séance et je te montre ta progression ici.") }
        ForEach(done, id: \.exercise.id) { entry in
            Button { exercise = entry.exercise } label: {
                HStack(spacing: 12) {
                    Circle().fill(entry.exercise.group.color).overlay(Circle().strokeBorder(Color.ink, lineWidth: 3)).frame(width: 30, height: 30)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(entry.exercise.name).font(.fun(.headline, .black)).multilineTextAlignment(.leading)
                        Text(SetsText.make(entry.last, entry.exercise.loadKind)).font(.fun(.subheadline, .bold)).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").font(.fun(.headline, .black))
                }
                .padding(14)
            }
            .buttonStyle(ChunkyStyle(fill: .paper, radius: 22))
        }
    }

    private var practiced: [(exercise: Exercise, last: SessionExercise)] {
        var seen: Set<UUID> = []
        var result: [(Exercise, SessionExercise)] = []
        let map = store.exercisesByID
        for session in store.history {
            for item in session.exercises where !item.workingSets.isEmpty && seen.insert(item.exerciseID).inserted {
                if let exercise = map[item.exerciseID] { result.append((exercise, item)) }
            }
        }
        return result
    }

    @ViewBuilder private var sessions: some View {
        let history = store.history
        if history.isEmpty { nothing("Pas encore de séance. La barre s'ennuie un peu.") }
        ForEach(history) { item in
            Button { session = item } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(Format.relativeDay(item.day, today: today)).font(.fun(.subheadline, .bold))
                    Text(item.title).font(.fun(.title3, .black)).multilineTextAlignment(.leading)
                    Text("\(Format.count(item.setCount, "série")), \(Format.count(item.exercises.filter { !$0.sets.isEmpty }.count, "exercice"))").font(.fun(.subheadline, .bold))
                }
                .padding(14).frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(ChunkyStyle(fill: .paper, radius: 22))
        }
    }

    private func nothing(_ text: String) -> some View {
        VStack(spacing: 14) {
            Fonte(mood: .sleepy, color: .tomato, size: 150)
            Text(text).font(.fun(.title3, .black)).multilineTextAlignment(.center)
        }
        .padding(.vertical, 40).padding(.horizontal, 20)
    }
}

@MainActor
private struct ExerciseHistory: View {
    let exercise: Exercise
    let today: DayKey
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss

    private struct Point: Identifiable { let id: UUID, date: Date, kilos: Double }

    private var entries: [(session: WorkoutSession, item: SessionExercise)] {
        store.history.flatMap { session in
            session.exercises.filter { $0.exerciseID == exercise.id && !$0.workingSets.isEmpty }.map { (session, $0) }
        }
    }

    private var points: [Point] {
        entries.reversed().compactMap { entry in
            Training.bestEstimatedMax(entry.item, kind: exercise.loadKind).map { Point(id: entry.item.id, date: entry.session.startedAt, kilos: Double($0) / 1000) }
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                HStack(alignment: .top) {
                    ScreenTitle(text: exercise.name)
                    IconButton(symbol: "xmark", label: "Fermer") { dismiss() }
                }
                chart
                ForEach(entries, id: \.item.id) { entry in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(Format.relativeDay(entry.session.day, today: today)).font(.fun(.subheadline, .bold))
                            Text(SetsText.make(entry.item, exercise.loadKind)).font(.fun(.headline, .black))
                        }
                        Spacer(minLength: 0)
                        if entry.item.plannedSets > 0 && Training.reachedMilestone(entry.item) {
                            Image(systemName: "star.fill").font(.fun(.title3, .black)).padding(8).sticker(.sun, radius: 12, depth: 3).accessibilityLabel("Palier atteint")
                        }
                    }
                    .padding(14).sticker(.paper, radius: 20, depth: 4)
                }
            }
            .padding(16)
        }
        .foregroundStyle(Color.ink)
        .background(Ground(color: exercise.group.color))
    }

    @ViewBuilder private var chart: some View {
        if points.count >= 2, let first = points.first, let last = points.last {
            let gain = last.kilos - first.kilos
            VStack(alignment: .leading, spacing: 6) {
                Text("1RM estimé : \(Format.kilos(Int((last.kilos * 1000).rounded() / 500) * 500)) kg").font(.fun(.title3, .black))
                Text(gain >= 0.5 ? "+\(Format.kilos(Int((gain * 1000).rounded() / 500) * 500)) kg depuis le début. Ça pousse !" : "Une tendance, pas un vrai maximum testé.")
                    .font(.fun(.subheadline, .bold))
                Chart(points) { point in
                    LineMark(x: .value("Jour", point.date), y: .value("1RM estimé", point.kilos))
                        .lineStyle(StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round)).foregroundStyle(Color.ink).interpolationMethod(.monotone)
                    PointMark(x: .value("Jour", point.date), y: .value("1RM estimé", point.kilos))
                        .symbol { Circle().fill(Color.sun).overlay(Circle().strokeBorder(Color.ink, lineWidth: 3)).frame(width: 16, height: 16) }
                }
                .modifier(ChartLook(unit: "kg", low: points.map(\.kilos).min() ?? 0, high: points.map(\.kilos).max() ?? 1))
                .frame(height: 190)
            }
            .padding(16).sticker(.paper, radius: 24)
        } else {
            HStack(spacing: 14) {
                Fonte(mood: .happy, color: .tomato, size: 90)
                SpeechBubble(text: exercise.loadKind == .bodyweight
                             ? "Au poids du corps, regarde plutôt tes reps et ton lest."
                             : "Encore une séance avec des séries de 10 reps ou moins, et je trace ta courbe.")
            }
        }
    }
}

/// Axes discrets et échelle resserrée autour des valeurs.
private struct ChartLook: ViewModifier {
    let unit: String, low: Double, high: Double

    func body(content: Content) -> some View {
        let margin = max(1, (high - low) * 0.2)
        content
            .chartYScale(domain: (low - margin)...(high + margin))
            .chartXScale(range: .plotDimension(padding: 14))
            .chartXAxis { AxisMarks(preset: .aligned, values: .automatic(desiredCount: 3)) { AxisValueLabel(format: .dateTime.day().month(.abbreviated).locale(Format.french)).font(.fun(.caption, .bold)).foregroundStyle(Color.ink) } }
            .chartYAxis { AxisMarks(values: .automatic(desiredCount: 4)) { AxisGridLine().foregroundStyle(Color.ink.opacity(0.12)); AxisValueLabel().font(.fun(.caption, .bold)).foregroundStyle(Color.ink) } }
    }
}

@MainActor
struct SessionDetail: View {
    let sessionID: UUID
    let today: DayKey
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var confirming = false

    var body: some View {
        ScrollView {
            if let session = store.session(sessionID) {
                VStack(spacing: 14) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 0) {
                            ScreenTitle(text: session.title)
                            Text("\(Format.relativeDay(session.day, today: today)), de \(Format.clock(session.startedAt)) à \(Format.clock(session.endedAt ?? session.startedAt))").font(.fun(.subheadline, .bold))
                        }
                        IconButton(symbol: "xmark", label: "Fermer") { dismiss() }
                    }
                    if !session.note.isEmpty { Text(session.note).font(.fun(.body, .bold)).padding(14).frame(maxWidth: .infinity, alignment: .leading).sticker(.sun, radius: 18, depth: 4) }
                    ForEach(session.exercises.filter { !$0.sets.isEmpty }) { item in
                        let exercise = store.exercise(item.exerciseID)
                        VStack(alignment: .leading, spacing: 6) {
                            Text(exercise?.name ?? "").font(.fun(.headline, .black))
                            ForEach(Array(item.sets.enumerated()), id: \.element.id) { index, set in
                                HStack {
                                    Text(set.isWarmup ? "Échauff." : "Série \(item.sets[...index].filter { !$0.isWarmup }.count)")
                                    Spacer()
                                    Text("\(Format.load(set.grams, exercise?.loadKind)) kg × \(set.reps)" + (set.rir.map { ", RIR \($0 == 4 ? "4+" : "\($0)")" } ?? "")).monospacedDigit()
                                }
                                .font(.fun(.subheadline, .bold))
                            }
                        }
                        .padding(14).frame(maxWidth: .infinity, alignment: .leading).sticker(.paper, radius: 20, depth: 4)
                    }
                    Button("Supprimer cette séance") { confirming = true }.font(.fun(.headline, .bold)).underline().buttonStyle(.plain).frame(minHeight: 44)
                }
                .padding(16)
            }
        }
        .foregroundStyle(Color.ink)
        .background(Ground(color: .sky))
        .confirmationDialog("Supprimer cette séance ?", isPresented: $confirming, titleVisibility: .visible) {
            Button("Supprimer", role: .destructive) { dismiss(); store.remove(session: sessionID) }
        } message: {
            Text("Ses séries seront effacées pour de bon.")
        }
    }
}

@MainActor
private struct WeightBoard: View {
    let today: DayKey
    @Environment(Store.self) private var store

    private var entries: [WeightEntry] {
        let start = today.adding(days: -89)
        return store.journal.weights.filter { $0.day >= start && $0.day <= today }.sorted { $0.day < $1.day }
    }

    var body: some View {
        let entries = entries
        if entries.count >= 2 {
            let averages = entries.compactMap { entry in Daily.weightAverage(store.journal.weights, endingOn: entry.day).map { (entry.day, Double($0) / 1000) } }
            let kilos = entries.map { Double($0.grams) / 1000 }
            VStack(alignment: .leading, spacing: 6) {
                Text(averages.last.map { "Moyenne sur 7 jours : \(Format.kilos(Int(($0.1 * 10).rounded()) * 100)) kg" } ?? "Encore quelques pesées pour la moyenne").font(.fun(.title3, .black))
                Text("Points : tes pesées. Ligne : la moyenne, bien plus parlante.").font(.fun(.subheadline, .bold))
                Chart {
                    ForEach(entries, id: \.day) { entry in
                        PointMark(x: .value("Jour", entry.day.start()), y: .value("Poids", Double(entry.grams) / 1000))
                            .symbol { Circle().fill(Color.candy).overlay(Circle().strokeBorder(Color.ink, lineWidth: 2)).frame(width: 11, height: 11) }
                    }
                    ForEach(averages, id: \.0) { day, value in
                        LineMark(x: .value("Jour", day.start()), y: .value("Moyenne", value))
                            .lineStyle(StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round)).foregroundStyle(Color.ink).interpolationMethod(.monotone)
                    }
                }
                .modifier(ChartLook(unit: "kg", low: kilos.min() ?? 0, high: kilos.max() ?? 1))
                .frame(height: 230)
            }
            .padding(16).sticker(.paper, radius: 24)
        } else {
            VStack(spacing: 14) {
                Fonte(mood: .happy, color: .candy, size: 150)
                Text("Deux pesées, et la courbe apparaît ici.").font(.fun(.title3, .black)).multilineTextAlignment(.center)
            }
            .padding(.vertical, 40)
        }
    }
}
