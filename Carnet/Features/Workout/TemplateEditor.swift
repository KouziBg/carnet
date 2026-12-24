import SwiftUI

@MainActor
struct TemplateEditor: View {
    @State var template: WorkoutTemplate
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var picking = false
    @State private var confirming = false

    private var isNew: Bool { !store.journal.templates.contains { $0.id == template.id } }
    private var cleanName: String { template.name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                ScreenTitle(text: isNew ? "Nouveau modèle" : "Modèle")
                IconButton(symbol: "xmark", label: "Fermer sans enregistrer") { dismiss() }
            }
            TextField("Nom, par exemple Jambes", text: $template.name)
                .textFieldStyle(.plain).font(.fun(.title3, .black))
                .padding(.horizontal, 14).frame(minHeight: 54).sticker(.paper, radius: 18, depth: 4)
            ScrollView {
                VStack(spacing: 10) {
                    ForEach(Array(template.items.enumerated()), id: \.element.id) { index, item in row(index, item) }
                    Button { picking = true } label: {
                        Label("Ajouter un exercice", systemImage: "plus").font(.fun(.headline, .black)).frame(maxWidth: .infinity, minHeight: 52)
                    }
                    .buttonStyle(ChunkyStyle(fill: .sky, radius: 18, depth: 4))
                    if !isNew {
                        Button("Supprimer ce modèle") { confirming = true }.font(.fun(.headline, .bold)).underline().buttonStyle(.plain).frame(minHeight: 44)
                    }
                }
                .padding(.bottom, 8)
            }
            .scrollIndicators(.hidden)
            BigButton(title: "Enregistrer", symbol: "checkmark") {
                template.name = cleanName
                store.save(template)
                dismiss()
            }
            .disabled(cleanName.isEmpty || template.items.isEmpty)
        }
        .foregroundStyle(Color.ink)
        .padding(16)
        .background(Ground(color: .tomato))
        .animation(.spring(response: 0.35, dampingFraction: 0.75), value: template.items)
        .sheet(isPresented: $picking) {
            ExercisePicker(purpose: .choose(excluding: Set(template.items.map(\.exerciseID))) { template.items.append(TemplateItem(exerciseID: $0.id)) })
                .environment(store).plainSheet()
        }
        .confirmationDialog("Supprimer « \(template.name) » ?", isPresented: $confirming, titleVisibility: .visible) {
            Button("Supprimer", role: .destructive) { store.remove(template: template.id); dismiss() }
        } message: {
            Text("Tes séances passées ne changent pas.")
        }
    }

    private func row(_ index: Int, _ item: TemplateItem) -> some View {
        let exercise = store.exercise(item.exerciseID)
        return VStack(spacing: 8) {
            HStack(spacing: 8) {
                Circle().fill(exercise?.group.color ?? .mist).overlay(Circle().strokeBorder(Color.ink, lineWidth: 2.5)).frame(width: 20, height: 20)
                Text(exercise?.name ?? "").font(.fun(.headline)).frame(maxWidth: .infinity, alignment: .leading)
                small("arrow.up", "Monter \(exercise?.name ?? "")") { template.items.swapAt(index, index - 1) }.disabled(index == 0)
                small("arrow.down", "Descendre \(exercise?.name ?? "")") { template.items.swapAt(index, index + 1) }.disabled(index == template.items.count - 1)
                small("trash.fill", "Retirer \(exercise?.name ?? "")") { template.items.removeAll { $0.id == item.id } }
            }
            ValueStepper(label: "Séries", text: "\(item.sets)", canLower: item.sets > 1, canRaise: item.sets < 12) { template.items[index].sets += $0 }
        }
        .padding(12).sticker(.paper, radius: 20, depth: 4)
    }

    private func small(_ symbol: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: symbol).font(.fun(.subheadline, .black)).frame(width: 36, height: 44).contentShape(Rectangle()) }
            .buttonStyle(.plain).accessibilityLabel(label)
    }
}
