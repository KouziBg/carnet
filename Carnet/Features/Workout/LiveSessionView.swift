import SwiftUI

/// Séance en cours : lecture en haut, saisie sous le pouce.
@MainActor
struct LiveSessionView: View {
    let finish: () -> Void

    private struct Spot: Equatable { let item: UUID, count: Int }
    private enum Pad: String, Identifiable { case load, reps; var id: String { rawValue } }

    @Environment(Store.self) private var store
    @State private var logger: SetLogger
    @State private var pad: Pad?
    @State private var picking = false
    @State private var confirmingEnd = false
    @State private var showMilestone = false

    init(store: Store, finish: @escaping () -> Void) {
        self.finish = finish
        _logger = State(initialValue: SetLogger(store: store))
    }

    private var session: WorkoutSession? { logger.session }
    private var item: SessionExercise? { logger.item }
    private var kind: LoadKind { logger.kind }
    private var draft: SetLogger.Draft {
        get { logger.draft }
        nonmutating set { logger.draft = newValue }
    }

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 0) {
                header
                if let item, let exercise = logger.exercise {
                    pills
                    board(item, exercise, height: geo.size.height)
                    if let undo = logger.undo { undoBar(undo) }
                    panel(item, exercise)
                } else {
                    empty
                }
            }
        }
        .overlay { Confetti(trigger: logger.milestones) }
        .overlay { if showMilestone { milestoneBanner } }
        .sensoryFeedback(.impact(weight: .heavy, intensity: 1), trigger: logger.logged)
        .sensoryFeedback(.success, trigger: logger.milestones)
        .sensoryFeedback(.selection, trigger: draft)
        .onChange(of: logger.milestones) { withAnimation(.spring(response: 0.4, dampingFraction: 0.5)) { showMilestone = true } }
        .task(id: logger.undoToken) {
            guard logger.undo != nil else { return }
            try? await Task.sleep(for: .seconds(6))
            if !Task.isCancelled { withAnimation { logger.clearUndo() } }
        }
        .task(id: logger.milestones) {
            guard showMilestone else { return }
            try? await Task.sleep(for: .seconds(2.4))
            if !Task.isCancelled { withAnimation { showMilestone = false } }
        }
        .sheet(item: $pad) { padSheet($0) }
        .sheet(isPresented: $picking) {
            ExercisePicker(purpose: .choose(excluding: Set(session?.exercises.map(\.exerciseID) ?? [])) { logger.add($0) })
            .environment(store).plainSheet()
        }
        .confirmationDialog(endTitle, isPresented: $confirmingEnd, titleVisibility: .visible) {
            Button(session?.setCount == 0 ? "Abandonner la séance" : "Terminer la séance", role: session?.setCount == 0 ? .destructive : nil, action: finish)
            Button("Continuer", role: .cancel) {}
        } message: {
            Text(session?.setCount == 0 ? "Aucune série notée : la séance ne sera pas gardée." : "Le modèle ne sera pas modifié.")
        }
    }

    // MARK: Haut

    private var header: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 0) {
                Text(session?.title ?? "").font(.fun(.title2, .black)).lineLimit(1).minimumScaleFactor(0.6)
                if let start = session?.startedAt {
                    TimelineView(.periodic(from: start, by: 30)) { context in
                        Text("\(Format.duration(minutes: max(0, Int(context.date.timeIntervalSince(start) / 60)))) de séance").font(.fun(.subheadline, .bold))
                    }
                }
            }
            Spacer()
            Button { askToFinish() } label: { Text("Terminer").font(.fun(.headline, .black)).padding(.horizontal, 14).frame(minHeight: 44) }
                .buttonStyle(ChunkyStyle(fill: .paper, radius: 16, depth: 4))
        }
        .padding(.horizontal, 16).padding(.vertical, 6)
    }

    private var pills: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(session?.exercises ?? []) { entry in
                        let isFocused = entry.id == item?.id
                        Button { move(to: entry.id) } label: {
                            HStack(spacing: 6) {
                                if logger.isDone(entry) { Image(systemName: "checkmark") }
                                Text(store.exercise(entry.exerciseID)?.name ?? "").lineLimit(1)
                                Text(entry.plannedSets > 0 ? "\(entry.workingSets.count)/\(entry.plannedSets)" : "\(entry.workingSets.count)").monospacedDigit()
                            }
                            .font(.fun(.subheadline, .black)).padding(.horizontal, 12).frame(minHeight: 42)
                        }
                        .buttonStyle(ChunkyStyle(fill: isFocused ? .sun : logger.isDone(entry) ? .leaf : .paper, radius: 15, depth: 4))
                        .accessibilityAddTraits(isFocused ? .isSelected : [])
                        .id(entry.id)
                    }
                    IconButton(symbol: "plus", label: "Ajouter un exercice", fill: .sky) { picking = true }
                }
                .padding(.horizontal, 16).padding(.vertical, 2)
            }
            .scrollIndicators(.hidden)
            .onChange(of: item?.id) { withAnimation { proxy.scrollTo(item?.id, anchor: .center) } }
        }
    }

    private func board(_ item: SessionExercise, _ exercise: Exercise, height: CGFloat) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 10) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(exercise.name).font(.fun(.title, .black)).lineLimit(2).minimumScaleFactor(0.6)
                            Text("\(item.repMin) à \(item.repMax) reps. \(kind.hint)\(exercise.isUnilateral ? ", côté le plus faible" : "")")
                                .font(.fun(.subheadline, .bold))
                        }
                        Spacer(minLength: 0)
                        if item.sets.isEmpty {
                            IconButton(symbol: "trash.fill", label: "Retirer \(exercise.name) de la séance") { withAnimation { logger.removeItem() } }
                        }
                    }
                    if item.sets.isEmpty, let previous = logger.previous, Training.reachedMilestone(previous.exercise) {
                        Label("Palier atteint la dernière fois : +\(Format.kilos(previous.exercise.incrementGrams)) kg ?", systemImage: "star.fill")
                            .font(.fun(.subheadline, .black)).padding(10).frame(maxWidth: .infinity, alignment: .leading).sticker(.sun, radius: 14, depth: 3)
                    }
                    LoadArt(kind: kind, grams: draft.grams)
                        .frame(height: height < 700 ? 58 : 104)
                        .keyframeAnimator(initialValue: 0.0, trigger: logger.logged) { view, y in view.offset(y: y) } keyframes: { _ in
                            CubicKeyframe(-16, duration: 0.12)
                            SpringKeyframe(0, duration: 0.45, spring: .bouncy)
                        }
                    table(item)
                }
                .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 10)
            }
            .scrollIndicators(.hidden)
            // La série en cours reste visible, même sur un petit écran.
            .task(id: Spot(item: item.id, count: item.sets.count)) { withAnimation { proxy.scrollTo("now", anchor: .bottom) } }
        }
    }

    // MARK: Séries

    private func table(_ item: SessionExercise) -> some View {
        let previous = logger.previous, showsDonePanel = logger.showsDonePanel, editing = logger.editing
        let past = previous?.exercise.workingSets ?? []
        let working = item.workingSets.count
        let planned = max(item.plannedSets, working + (showsDonePanel || editing != nil ? 0 : 1))
        return VStack(spacing: 0) {
            line("Série", previous.map { Format.shortDay($0.session.day) } ?? "Avant", "Aujourd'hui").font(.fun(.caption, .bold)).padding(.vertical, 7)
            ForEach(Array(item.sets.enumerated()), id: \.element.id) { index, set in
                let rank = item.sets[...index].filter { !$0.isWarmup }.count
                Button { logger.toggleEdit(set) } label: {
                    line(set.isWarmup ? "Échauff." : "\(rank)",
                         set.isWarmup || rank > past.count ? "" : text(past[rank - 1]),
                         text(set) + (set.rir.map { "  RIR \($0 == 4 ? "4+" : "\($0)")" } ?? ""), strong: true)
                        .frame(minHeight: 40)
                        .background(editing == set.id ? Color.sun : .clear)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .overlay(alignment: .top) { Rectangle().fill(Color.ink.opacity(0.15)).frame(height: 2) }
                .accessibilityHint("Modifier cette série")
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            ForEach(Array(stride(from: working + 1, through: planned, by: 1)), id: \.self) { rank in
                let isNow = rank == working + 1 && editing == nil && !showsDonePanel
                line("\(rank)", rank > past.count ? "" : text(past[rank - 1]), isNow ? "À toi !" : "", strong: isNow)
                    .frame(minHeight: 40)
                    .background(isNow ? Color.sun.opacity(0.55) : .clear)
                    .overlay(alignment: .top) { Rectangle().fill(Color.ink.opacity(0.15)).frame(height: 2) }
                    .id(isNow ? "now" : "todo\(rank)")
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 17, style: .continuous))
        .padding(3)
        .sticker(.paper, radius: 20)
        .animation(.spring(response: 0.35, dampingFraction: 0.7), value: item.sets)
    }

    private func line(_ first: String, _ second: String, _ third: String, strong: Bool = false) -> some View {
        HStack(spacing: 6) {
            Text(first).frame(width: 74, alignment: .leading)
            Text(second).frame(maxWidth: .infinity, alignment: .leading)
            Text(third).fontWeight(strong ? .black : nil).frame(maxWidth: .infinity, alignment: .leading)
        }
        .font(.fun(.subheadline, .bold)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
        .padding(.horizontal, 13)
    }

    private func text(_ set: SetEntry) -> String { "\(Format.load(set.grams, kind)) × \(set.reps)" }

    // MARK: Saisie

    @ViewBuilder private func panel(_ item: SessionExercise, _ exercise: Exercise) -> some View {
        VStack(spacing: 8) {
            if logger.showsDonePanel { donePanel(item) } else { entryPanel(item, exercise) }
        }
        .padding(.horizontal, 14).padding(.top, 10).padding(.bottom, 6)
        .background {
            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous).fill(Color.paper)
                .overlay(alignment: .top) {
                    UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous).stroke(Color.ink, lineWidth: 3)
                }
                .padding(.horizontal, -2).padding(.bottom, -4)
                .ignoresSafeArea(edges: .bottom)
        }
    }

    private func entryPanel(_ item: SessionExercise, _ exercise: Exercise) -> some View {
        let range = Training.gramsRange(for: kind), editing = logger.editing
        return VStack(spacing: 8) {
            HStack {
                Text(editing != nil ? "Modifier" : draft.isWarmup ? "Échauffement" : "Série \(item.workingSets.count + 1)").font(.fun(.headline, .black))
                Spacer()
                if editing != nil {
                    Button("Supprimer") { withAnimation { logger.deleteEdited() } }.font(.fun(.subheadline, .black)).underline().buttonStyle(.plain).frame(minHeight: 40).padding(.trailing, 6)
                }
                Button { draft.isWarmup.toggle() } label: {
                    Label("Échauffement", systemImage: "flame.fill").font(.fun(.subheadline, .black)).padding(.horizontal, 10).frame(minHeight: 38)
                }
                .buttonStyle(ChunkyStyle(fill: draft.isWarmup ? .candy : .mist, radius: 13, depth: 3))
                .accessibilityAddTraits(draft.isWarmup ? .isSelected : [])
            }
            stepper(value: Format.load(draft.grams, kind), unit: "kg", label: "la charge",
                    down: range.contains(draft.grams - item.incrementGrams), up: range.contains(draft.grams + item.incrementGrams),
                    change: { draft.grams += $0 * item.incrementGrams }, open: { pad = .load })
            stepper(value: "\(draft.reps)", unit: draft.reps > 1 ? "reps" : "rep", label: "les reps",
                    down: draft.reps > 1, up: draft.reps < Training.repsRange.upperBound,
                    change: { draft.reps += $0 }, open: { pad = .reps })
            HStack(spacing: 7) {
                VStack(alignment: .leading, spacing: -2) {
                    Text("RIR").font(.fun(.subheadline, .black))
                    Text("en réserve").font(.fun(.caption2, .bold))
                }
                Spacer(minLength: 0)
                ForEach(0...4, id: \.self) { value in
                    Button { draft.rir = draft.rir == value ? nil : value } label: {
                        Text(value == 4 ? "4+" : "\(value)").font(.fun(.headline, .black)).frame(width: 46, height: 38)
                    }
                    .buttonStyle(ChunkyStyle(fill: draft.rir == value ? .grape : .mist, radius: 13, depth: 3))
                    .accessibilityLabel("\(value == 4 ? "4 ou plus" : "\(value)") reps en réserve")
                    .accessibilityAddTraits(draft.rir == value ? .isSelected : [])
                }
            }
            BigButton(title: editing != nil ? "Enregistrer" : "Série faite !", symbol: editing != nil ? "checkmark" : "bolt.fill", action: { withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { logger.validate() } })
        }
    }

    private func stepper(value: String, unit: String, label: String, down: Bool, up: Bool, change: @escaping (Int) -> Void, open: @escaping () -> Void) -> some View {
        HStack(spacing: 10) {
            step("minus", "Baisser \(label)", .candy, enabled: down) { change(-1) }
            Button(action: open) {
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text(value).font(.system(size: 42, weight: .black, design: .rounded)).monospacedDigit().contentTransition(.numericText())
                    Text(unit).font(.fun(.headline))
                }
                .lineLimit(1).minimumScaleFactor(0.6).frame(maxWidth: .infinity, minHeight: 54).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Ouvre le clavier pour saisir \(label)")
            step("plus", "Augmenter \(label)", .leaf, enabled: up) { change(1) }
        }
        .animation(.spring(response: 0.25, dampingFraction: 0.7), value: value)
    }

    private func step(_ symbol: String, _ label: String, _ color: Color, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: symbol).font(.system(size: 24, weight: .black)).frame(width: 68, height: 50) }
            .buttonStyle(ChunkyStyle(fill: color, radius: 18, depth: 5))
            .buttonRepeatBehavior(.enabled)
            .disabled(!enabled)
            .accessibilityLabel(label)
    }

    private func donePanel(_ item: SessionExercise) -> some View {
        let next = logger.nextIncomplete
        return VStack(spacing: 10) {
            HStack(spacing: 14) {
                Fonte(mood: next == nil ? .party : .strong, color: .tomato, size: 76)
                Text(next == nil ? "Tout est fait. T'es une machine." : "Exercice plié. On enchaîne ?").font(.fun(.title3, .black)).frame(maxWidth: .infinity, alignment: .leading)
            }
            if let next {
                BigButton(title: "Suivant : \(store.exercise(next.exerciseID)?.name ?? "")", symbol: "arrow.right") { unlocked { move(to: next.id) } }
            } else {
                BigButton(title: "Terminer la séance", symbol: "flag.checkered") { unlocked { askToFinish() } }
            }
            Button("Encore une série") { unlocked { logger.askForMore() } }
                .font(.fun(.headline, .black)).underline().buttonStyle(.plain).frame(minHeight: 40)
        }
    }

    private var empty: some View {
        VStack(spacing: 18) {
            Spacer()
            Fonte(mood: .strong, color: .sky, size: 170)
            Text("Séance libre !").font(.fun(.largeTitle, .black))
            Text("Ajoute ton premier exercice, on s'échauffe.").font(.fun(.body, .bold))
            Spacer()
            BigButton(title: "Ajouter un exercice", symbol: "plus") { picking = true }
        }
        .padding(16)
    }

    private func undoBar(_ undo: SetLogger.Undo) -> some View {
        let message = switch undo {
        case .added: "C'est noté"
        case .deleted: "Série supprimée"
        }
        return HStack {
            Text(message).font(.fun(.subheadline, .bold))
            Spacer()
            Button("Annuler") { showMilestone = false; withAnimation { logger.performUndo() } }.font(.fun(.subheadline, .black)).underline().buttonStyle(.plain).frame(minWidth: 70, minHeight: 40)
        }
        .foregroundStyle(Color.paper)
        .padding(.horizontal, 16)
        .background(Color.ink, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .padding(.horizontal, 16).padding(.bottom, 8)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    private var milestoneBanner: some View {
        VStack(spacing: 6) {
            Fonte(mood: .party, color: .tomato, size: 130)
            Text("PALIER !").font(.system(size: 52, weight: .black, design: .rounded)).minimumScaleFactor(0.6)
            Text("+\(Format.kilos(item?.incrementGrams ?? 0)) kg la prochaine fois").font(.fun(.title3, .black)).multilineTextAlignment(.center)
        }
        .padding(24).sticker(.sun, radius: 34, depth: 9)
        .rotationEffect(.degrees(-4))
        .padding(30)
        .transition(.scale(scale: 0.3).combined(with: .opacity))
        .onTapGesture { withAnimation { showMilestone = false } }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private func padSheet(_ pad: Pad) -> some View {
        switch pad {
        case .load:
            NumberPad(title: kind.hint, unit: "kg", decimals: true, signed: kind == .bodyweight, initial: Format.kilos(draft.grams),
                      isValid: { Training.gramsRange(for: kind).contains(Int(($0 * 1000).rounded())) },
                      onDone: { draft.grams = Int(($0 * 1000).rounded()) }).plainSheet(height: NumberPad.height)
        case .reps:
            NumberPad(title: "Combien de reps ?", unit: "reps", decimals: false, initial: "\(draft.reps)",
                      isValid: { Training.repsRange.contains(Int($0)) }, onDone: { draft.reps = Int($0) }).plainSheet(height: NumberPad.height)
        }
    }

    // MARK: Actions

    private var endTitle: String {
        guard let session, session.setCount > 0 else { return "Aucune série notée" }
        let left = session.exercises.reduce(0) { $0 + max(0, $1.plannedSets - $1.workingSets.count) }
        return left > 0 ? "Il reste \(Format.count(left, "série")) prévue\(left > 1 ? "s" : "")" : "Terminer la séance ?"
    }

    private func askToFinish() {
        if logger.canFinishWithoutAsking { finish() } else { confirmingEnd = true }
    }

    private func move(to id: UUID) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { logger.move(to: id) }
    }

    private func unlocked(_ action: () -> Void) {
        if logger.isUnlocked() { action() }
    }
}
