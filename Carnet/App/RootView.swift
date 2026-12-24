import SwiftUI

enum AppTab: CaseIterable {
    case today, workout, progress, settings

    var title: String {
        switch self {
        case .today: "Jour"
        case .workout: "Muscu"
        case .progress: "Progrès"
        case .settings: "Réglages"
        }
    }

    var symbol: String {
        switch self {
        case .today: "sun.max.fill"
        case .workout: "dumbbell.fill"
        case .progress: "chart.line.uptrend.xyaxis"
        case .settings: "gearshape.fill"
        }
    }

    var color: Color {
        switch self {
        case .today: .sun
        case .workout: .tomato
        case .progress: .sky
        case .settings: .grape
        }
    }
}

@MainActor
struct RootView: View {
    let store: Store
    let steps: StepCounter
    @State var tab: AppTab
    @State private var today = DayKey(Date())
    @State private var showRecovered: Bool
    @State private var showForgotten = false
    /// Bilan affiché à la fin d'une séance.
    @State private var summary: UUID?
    @Environment(\.scenePhase) private var phase

    init(store: Store, steps: StepCounter, recovered: Bool = false, tab: AppTab = .today) {
        self.store = store
        self.steps = steps
        _tab = State(initialValue: tab)
        _showRecovered = State(initialValue: recovered)
    }

    private var hidesBar: Bool { tab == .workout && (store.current != nil || summary != nil) }

    var body: some View {
        VStack(spacing: 0) {
            Group {
                switch tab {
                case .today: TodayView(today: today) { tab = .workout }
                case .workout: workout
                case .progress: ProgressScreen(today: today)
                case .settings: SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            if !hidesBar { bar }
        }
        .foregroundStyle(Color.ink)
        .background(Ground(color: tab.color))
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: tab)
        .environment(store)
        .environment(steps)
        .onChange(of: phase, initial: true) { _, phase in
            switch phase {
            case .active: wake()
            case .background: store.flush()
            default: break
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in today = DayKey(Date()) }
        .confirmationDialog("Séance non terminée", isPresented: $showForgotten, titleVisibility: .visible) {
            Button("Terminer à l'heure de la dernière série") { finish() }
            Button("Reprendre la séance") { tab = .workout }
        } message: {
            if let session = store.current, let last = session.lastSetAt {
                Text("\(session.title), \(Format.relativeDay(session.day, today: today).lowercased()). Dernière série à \(Format.clock(last)).")
            }
        }
        .alert("Copie de la veille utilisée", isPresented: $showRecovered) {
            Button("Compris") {}
        } message: {
            Text("Le dernier fichier était abîmé. Vérifie tes saisies les plus récentes.")
        }
        .alert("Enregistrement impossible", isPresented: Binding(get: { store.saveError != nil }, set: { if !$0 { store.clearSaveError() } })) {
            Button("Compris") {}
        } message: {
            Text("\(store.saveError ?? "") Exporte tes données depuis les réglages avant de fermer l'app.")
        }
    }

    @ViewBuilder private var workout: some View {
        if store.current != nil {
            LiveSessionView(store: store, finish: finish)
        } else if let id = summary, store.session(id) != nil {
            SummaryView(sessionID: id, resume: { summary = nil; store.reopen(id) }, close: { summary = nil })
        } else {
            WorkoutHomeView(today: today)
        }
    }

    private var bar: some View {
        HStack(spacing: 6) {
            ForEach(AppTab.allCases, id: \.self) { item in
                Button { tab = item } label: {
                    VStack(spacing: 2) {
                        Image(systemName: item.symbol).font(.system(size: 20, weight: .black))
                            .symbolEffect(.bounce, value: tab == item)
                        Text(item.title).font(.fun(.caption, .heavy)).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .foregroundStyle(Color.ink)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background {
                        if tab == item {
                            RoundedRectangle(cornerRadius: 16, style: .continuous).fill(item.color)
                                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.ink, lineWidth: 3))
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(tab == item ? .isSelected : [])
            }
        }
        .padding(6)
        .sticker(.paper, radius: 24, depth: 5)
        .padding(.horizontal, 14).padding(.top, 6)
        .sensoryFeedback(.selection, trigger: tab)
    }

    private func wake() {
        today = DayKey(Date())
        if store.checkForgotten() { showForgotten = true }
    }

    private func finish() {
        summary = store.finishCurrent()
        tab = .workout
    }
}
