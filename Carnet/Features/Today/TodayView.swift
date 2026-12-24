import SwiftUI

@MainActor
struct TodayView: View {
    let today: DayKey
    let openWorkout: () -> Void

    private enum Pad: String, Identifiable { case energy, protein, weight, sleep; var id: String { rawValue } }

    @Environment(Store.self) private var store
    @Environment(StepCounter.self) private var steps
    @Environment(\.scenePhase) private var phase
    /// Nil : on suit le jour en cours, même si l'app reste ouverte après minuit.
    @State private var chosen: DayKey?
    @State private var pad: Pad?
    @State private var party = 0

    private var day: DayKey { min(chosen ?? today, today) }
    private var stepCount: Int? { if case .count(let value) = steps.state, value > 0 { value } else { nil } }
    private var filled: Int {
        [store.weight(on: day) != nil, store.sleep(on: day) != nil, store.amount(.energy, on: day) != nil, stepCount != nil].filter { $0 }.count
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                dayPicker
                HStack(alignment: .center, spacing: 14) {
                    Fonte(mood: mood, color: .tomato, size: 118)
                    SpeechBubble(text: phrase)
                }
                workoutCard
                Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                    GridRow { weightCard; sleepCard }
                    GridRow { energyCard; stepsCard }
                }
                proteinCard
            }
            .padding(.horizontal, 16).padding(.bottom, 12)
        }
        .scrollIndicators(.hidden)
        .overlay { Confetti(trigger: party) }
        .onChange(of: filled) { old, new in if new == 4 && old == 3 && day == today { party += 1 } }
        .sensoryFeedback(.success, trigger: party)
        .task(id: Refresh(day: day, active: phase == .active, on: store.journal.preferences.stepsEnabled)) {
            if store.journal.preferences.stepsEnabled && phase != .background { await steps.refresh(day: day) }
        }
        .sheet(item: $pad) { sheet(for: $0) }
    }

    private struct Refresh: Equatable { let day: DayKey, active: Bool, on: Bool }

    // MARK: Fonte

    private var mood: Fonte.Mood {
        if filled == 4 { return .party }
        if store.current != nil { return .strong }
        if let night = store.sleep(on: day), night.minutes < 6 * 60 { return .sleepy }
        return .happy
    }

    private var phrase: String {
        if day != today { return "Un oubli ? Je ne dirai rien. Complète tranquillement." }
        if store.current != nil { return "On a une séance sur le feu, reviens !" }
        if filled == 4 { return "Carton plein ! Tout est noté, tu peux frimer." }
        if store.weight(on: day) == nil { return "On passe sur la balance ? Promis, je ne regarde pas." }
        if let night = store.sleep(on: day), night.minutes < 6 * 60 { return "\(Format.duration(minutes: night.minutes)) au lit… je bâille rien que d'y penser." }
        if store.sleep(on: day) == nil { return "Et cette nuit, bien dormi ? Moi, comme une masse." }
        if store.amount(.energy, on: day) == nil { return "N'oublie pas de noter tes calories avant d'aller dormir." }
        return "Belle journée. Il manque juste un peu de marche."
    }

    // MARK: Cartes

    private var dayPicker: some View {
        HStack(spacing: 10) {
            IconButton(symbol: "chevron.left", label: "Jour précédent") { chosen = day.adding(days: -1) }
            VStack(spacing: 0) {
                Text(Format.relativeDay(day, today: today)).font(.fun(.title2, .black)).lineLimit(1).minimumScaleFactor(0.6)
                Text("\(filled) sur 4 notés").font(.fun(.subheadline, .bold)).contentTransition(.numericText())
            }
            .frame(maxWidth: .infinity)
            IconButton(symbol: "chevron.right", label: "Jour suivant") {
                let next = day.adding(days: 1)
                chosen = next >= today ? nil : next
            }
            .disabled(day >= today)
        }
        .padding(.top, 6)
    }

    private var workoutCard: some View {
        let sessions = store.journal.sessions.filter { $0.day == day && $0.endedAt != nil }
        let streak = Training.weekStreak(store.journal.sessions, today: today)
        return Button(action: openWorkout) {
            HStack(spacing: 14) {
                Image(systemName: "dumbbell.fill").font(.system(size: 30, weight: .black)).rotationEffect(.degrees(-18))
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.current != nil ? "Séance en cours" : sessions.last?.title ?? (day == today ? "On s'y met ?" : "Pas de séance"))
                        .font(.fun(.title3, .black)).lineLimit(1).minimumScaleFactor(0.7)
                    Text(sessions.isEmpty
                         ? (streak > 0 ? "\(Format.count(streak, "semaine")) d'affilée avec une séance" : "Ta première semaine commence ici")
                         : Format.count(sessions.reduce(0) { $0 + $1.setCount }, "série") + (sessions.count > 1 ? " en \(sessions.count) séances" : " dans la poche"))
                        .font(.fun(.subheadline, .bold)).lineLimit(1).minimumScaleFactor(0.7)
                }
                Spacer(minLength: 0)
                Image(systemName: "arrow.right").font(.fun(.headline, .black))
            }
            .padding(16)
        }
        .buttonStyle(ChunkyStyle(fill: .tomato, radius: 24))
    }

    private var weightCard: some View {
        let entry = store.weight(on: day)
        let average = Daily.weightAverage(store.journal.weights, endingOn: day)
        return DayCard(title: "Poids", symbol: "scalemass.fill", color: .candy, value: entry.map { Format.kilos($0.grams) }, unit: "kg",
                       detail: average.map { "Moyenne \(Format.kilos(($0 + 50) / 100 * 100)) kg" } ?? "Moyenne dès 3 pesées", empty: "Me peser") { pad = .weight }
    }

    private var sleepCard: some View {
        let night = store.sleep(on: day)
        return DayCard(title: "Au lit", symbol: "moon.zzz.fill", color: .grape, value: night.map { Format.duration(minutes: $0.minutes) }, unit: "",
                       detail: night.map { "\(Format.clock($0.bedtime)) à \(Format.clock($0.wake))" } ?? "Coucher et réveil", empty: "Noter ma nuit") { pad = .sleep }
    }

    private var energyCard: some View {
        let amount = store.amount(.energy, on: day), target = store.target(.energy)
        return DayCard(title: "Calories", symbol: "fork.knife", color: .leaf, value: amount.map(Format.number), unit: "kcal",
                       detail: target.map { "Objectif \(Format.number($0))" } ?? "Total du jour", empty: "Noter le total",
                       progress: amount.flatMap { a in target.map { Double(a) / Double(max($0, 1)) } }) { pad = .energy }
    }

    private var stepsCard: some View {
        let enabled = store.journal.preferences.stepsEnabled
        let detail: String = switch steps.state {
        case .count: "Depuis Santé"
        case .nothing: "Autorisé dans Santé ?"
        case .unavailable: "Santé n'est pas disponible"
        case .idle: "Depuis Santé"
        }
        return DayCard(title: "Pas", symbol: "shoeprints.fill", color: .sky, value: stepCount.map(Format.number), unit: "",
                       detail: enabled ? detail : "Lus dans Santé", empty: enabled ? "Aucun pas disponible" : "Connecter") {
            Task {
                if !enabled {
                    await steps.requestAccess()
                    store.setPreferences { $0.stepsEnabled = true }
                }
                await steps.refresh(day: day)
            }
        }
    }

    private var proteinCard: some View {
        let amount = store.amount(.protein, on: day), target = store.target(.protein)
        return Button { pad = .protein } label: {
            HStack {
                Label("Protéines", systemImage: "fish.fill").font(.fun(.headline))
                Spacer()
                Text(amount.map { "\(Format.number($0))\(target.map { " / \(Format.number($0))" } ?? "") g" } ?? "Facultatif").font(.fun(.headline, .black))
            }
            .padding(.horizontal, 16).frame(minHeight: 50)
        }
        .buttonStyle(ChunkyStyle(fill: amount == nil ? .paper : .leaf, radius: 18, depth: 4))
    }

    // MARK: Saisies

    @ViewBuilder private func sheet(for pad: Pad) -> some View {
        let day = day
        switch pad {
        case .weight:
            let recent = store.weight(on: day)?.grams ?? store.journal.weights.filter { $0.day < day }.max { $0.day < $1.day }?.grams ?? 70_000
            NumberPad(title: "Poids à jeun", unit: "kg", decimals: true, initial: Format.kilos(recent),
                      isValid: { Daily.weightRange.contains(Int(($0 * 1000).rounded())) },
                      onErase: store.weight(on: day) == nil ? nil : { store.setWeight(nil, on: day) },
                      onDone: { store.setWeight(Int(($0 * 1000).rounded()), on: day) })
                .plainSheet(height: NumberPad.height)
        case .energy: nutrientPad(.energy, "Calories du jour", "kcal", Daily.kcalRange, day)
        case .protein: nutrientPad(.protein, "Protéines du jour", "g", Daily.proteinRange, day)
        case .sleep: SleepSheet(day: day).environment(store).plainSheet(height: 500)
        }
    }

    private func nutrientPad(_ nutrient: Nutrient, _ title: String, _ unit: String, _ range: ClosedRange<Int>, _ day: DayKey) -> some View {
        let amount = store.amount(nutrient, on: day)
        return NumberPad(title: title, unit: unit, decimals: false, initial: amount.map(String.init) ?? "",
                         isValid: { range.contains(Int($0)) },
                         onErase: amount == nil ? nil : { store.setAmount(nil, nutrient, on: day) },
                         onDone: { store.setAmount(Int($0), nutrient, on: day) })
            .plainSheet(height: NumberPad.height)
    }
}

/// Pastille du jour : pointillés tant qu'elle est vide, couleur une fois notée.
@MainActor
private struct DayCard: View {
    let title: String
    let symbol: String
    let color: Color
    let value: String?
    let unit: String
    let detail: String
    let empty: String
    var progress: Double?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(title).font(.fun(.headline))
                    Spacer()
                    Image(systemName: symbol).font(.system(size: 20, weight: .black))
                }
                Spacer(minLength: 2)
                if let value {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(value).font(.fun(.title, .black)).monospacedDigit().contentTransition(.numericText())
                        Text(unit).font(.fun(.subheadline))
                    }
                    .lineLimit(1).minimumScaleFactor(0.6)
                } else {
                    Text(empty).font(.fun(.title3, .black)).lineLimit(2).minimumScaleFactor(0.7).multilineTextAlignment(.leading)
                }
                if let progress { bar(progress) }
                Text(detail).font(.fun(.caption, .bold)).lineLimit(1).minimumScaleFactor(0.7)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 124, alignment: .leading)
        }
        .buttonStyle(ChunkyStyle(fill: value == nil ? .paper : color, radius: 24))
        .animation(.spring(response: 0.4, dampingFraction: 0.6), value: value)
    }

    private func bar(_ progress: Double) -> some View {
        GeometryReader { geo in
            Capsule().fill(Color.paper).overlay(alignment: .leading) {
                Capsule().fill(Color.ink).frame(width: max(8, geo.size.width * min(1, progress)))
            }
        }
        .frame(height: 8)
        .accessibilityLabel("\(Int(progress * 100)) % de l'objectif")
    }
}

@MainActor
private struct SleepSheet: View {
    let day: DayKey
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var bed: Int?
    @State private var wake: Int?

    private var bedMinute: Int { bed ?? store.sleep(on: day).map { Daily.minuteOfDay($0.bedtime) } ?? 23 * 60 }
    private var wakeMinute: Int { wake ?? store.sleep(on: day).map { Daily.minuteOfDay($0.wake) } ?? 7 * 60 }
    private var entry: SleepEntry { Daily.sleep(day: day, bedMinute: bedMinute, wakeMinute: wakeMinute) }

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("Ma nuit").font(.fun(.title3, .black))
                Spacer()
                if store.sleep(on: day) != nil {
                    Button("Effacer la nuit") { store.setSleep(nil, on: day); dismiss() }.font(.fun(.subheadline, .bold)).underline().buttonStyle(.plain)
                }
            }
            .frame(minHeight: 44)
            Fonte(mood: .sleepy, color: .grape, size: 96)
            VStack(spacing: 0) {
                Text(Format.duration(minutes: entry.minutes)).font(.fun(.largeTitle, .black)).monospacedDigit().contentTransition(.numericText())
                Text("au lit, pas forcément endormi").font(.fun(.subheadline, .bold))
            }
            .animation(.snappy, value: entry.minutes)
            HStack(spacing: 12) {
                clock("Coucher", minute: bedMinute) { bed = $0 }
                clock("Réveil", minute: wakeMinute) { wake = $0 }
            }
            BigButton(title: "C'est noté", symbol: "checkmark", fill: .sun) { store.setSleep(entry, on: day); dismiss() }
        }
        .foregroundStyle(Color.ink)
        .padding(18)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color.paper)
    }

    private func clock(_ title: String, minute: Int, set: @escaping (Int) -> Void) -> some View {
        VStack(spacing: 6) {
            Text(title).font(.fun(.headline))
            ClockPicker(label: title, minute: minute, set: set)
        }
        .padding(12).frame(maxWidth: .infinity).sticker(.mist, radius: 20, depth: 4)
    }
}

@MainActor
struct ClockPicker: View {
    let label: String
    let minute: Int
    let set: (Int) -> Void

    var body: some View {
        DatePicker(label, selection: Binding(
            get: { Calendar.current.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: DayKey(Date()).start()) ?? Date() },
            set: { set(Daily.minuteOfDay($0)) }
        ), displayedComponents: .hourAndMinute)
        .labelsHidden()
        .environment(\.locale, Format.french)
    }
}
