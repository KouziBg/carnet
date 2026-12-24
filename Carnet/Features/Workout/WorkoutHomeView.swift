import SwiftUI

@MainActor
struct WorkoutHomeView: View {
    let today: DayKey
    @Environment(Store.self) private var store
    @State private var selected: UUID?
    @State private var editing: WorkoutTemplate?

    private var templates: [WorkoutTemplate] { store.journal.templates }
    private var choice: WorkoutTemplate? {
        templates.first { $0.id == selected } ?? Training.suggestedTemplate(templates, sessions: store.journal.sessions)
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 12) {
                    HStack {
                        ScreenTitle(text: "Muscu")
                        IconButton(symbol: "plus", label: "Nouveau modèle") { editing = WorkoutTemplate(name: "") }
                    }
                    .padding(.top, 6)
                    if templates.isEmpty {
                        HStack(spacing: 14) {
                            Fonte(mood: .happy, color: .sky, size: 100)
                            SpeechBubble(text: "Crée ton premier modèle avec le bouton +, ou lance une séance libre.")
                        }
                    }
                    ForEach(templates) { card($0) }
                }
                .padding(.horizontal, 16).padding(.bottom, 12)
            }
            .scrollIndicators(.hidden)
            VStack(spacing: 8) {
                if let choice {
                    BigButton(title: "Go : \(choice.name)", symbol: "bolt.fill") { store.start(choice) }
                        .disabled(choice.items.isEmpty)
                }
                Button("Séance libre") { store.start(nil) }
                    .font(.fun(.headline, .black)).underline().buttonStyle(.plain).frame(minHeight: 36)
            }
            .padding(.horizontal, 16)
        }
        .sheet(item: $editing) { TemplateEditor(template: $0).environment(store).plainSheet() }
    }

    private func card(_ template: WorkoutTemplate) -> some View {
        let isChosen = choice?.id == template.id
        let last = Training.lastUse(of: template, in: store.journal.sessions)
        let sets = template.items.reduce(0) { $0 + $1.sets }
        return HStack(spacing: 10) {
            Button { selected = template.id } label: {
                VStack(alignment: .leading, spacing: 6) {
                    Text(template.name).font(.fun(.title3, .black)).lineLimit(1).minimumScaleFactor(0.7)
                    HStack(spacing: 5) {
                        ForEach(template.items) { item in
                            Circle().fill(store.exercise(item.exerciseID)?.group.color ?? .mist)
                                .overlay(Circle().strokeBorder(Color.ink, lineWidth: 2.5)).frame(width: 18, height: 18)
                        }
                    }
                    .accessibilityHidden(true)
                    Text("\(Format.count(template.items.count, "exercice")), \(Format.count(sets, "série"))").font(.fun(.subheadline, .bold))
                    Text(last == .distantPast ? "Jamais fait" : "Dernière fois : \(Format.relativeDay(DayKey(last), today: today).lowercased())")
                        .font(.fun(.subheadline, .semibold)).lineLimit(1).minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(isChosen ? .isSelected : [])
            IconButton(symbol: "pencil", label: "Modifier \(template.name)", fill: .mist) { editing = template }
        }
        .padding(16)
        .sticker(isChosen ? .sun : .paper, radius: 24)
        .scaleEffect(isChosen ? 1 : 0.97)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isChosen)
    }
}
