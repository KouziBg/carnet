import SwiftUI

/// Clavier numérique maison : grosses touches, virgule française, signe pour l'assistance.
struct NumberPad: View {
    let title: String
    let unit: String
    let decimals: Bool
    var signed = false
    let initial: String
    let isValid: (Double) -> Bool
    var onErase: (() -> Void)?
    let onDone: (Double) -> Void

    @State private var text = ""
    @State private var untouched = true
    @State private var taps = 0
    @Environment(\.dismiss) private var dismiss

    static let height: CGFloat = 520

    private var shown: String { untouched ? initial : text }
    private var value: Double? { Self.parse(shown) }

    static func parse(_ text: String) -> Double? {
        Double(text.replacingOccurrences(of: "−", with: "-").replacingOccurrences(of: ",", with: "."))
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text(title).font(.fun(.title3, .black))
                Spacer()
                if let onErase {
                    Button("Effacer la valeur") { onErase(); dismiss() }.font(.fun(.subheadline, .bold)).foregroundStyle(Color.ink).underline()
                }
            }
            .frame(minHeight: 44)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(shown.isEmpty ? "0" : shown).font(.system(size: 56, weight: .black, design: .rounded)).monospacedDigit()
                    .contentTransition(.numericText()).lineLimit(1).minimumScaleFactor(0.5)
                    .opacity(untouched || shown.isEmpty ? 0.45 : 1)
                Text(unit).font(.fun(.title3))
            }
            .animation(.snappy(duration: 0.15), value: shown)
            .accessibilityElement(children: .combine)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 8) {
                ForEach(["1", "2", "3", "4", "5", "6", "7", "8", "9", signed ? "−" : ",", "0", "⌫"], id: \.self) { key in
                    Button { press(key) } label: {
                        Group { if key == "⌫" { Image(systemName: "delete.left.fill") } else { Text(key == "−" ? "+/−" : key) } }
                            .font(.fun(.title2, .black)).frame(maxWidth: .infinity, minHeight: 50)
                    }
                    .buttonStyle(ChunkyStyle(fill: key == "⌫" ? .candy : .mist, radius: 16, depth: 4))
                    .disabled(key == "," && !decimals)
                    .accessibilityLabel(key == "⌫" ? "Effacer un chiffre" : key == "−" ? "Changer de signe" : key)
                }
            }
            HStack(spacing: 10) {
                if signed && decimals {
                    Button { press(",") } label: { Text(",").font(.fun(.title2, .black)).frame(width: 64, height: 56) }
                        .buttonStyle(ChunkyStyle(fill: .mist)).accessibilityLabel("Virgule")
                }
                BigButton(title: "C'est noté", symbol: "checkmark") {
                    if let value, isValid(value) { onDone(value); dismiss() }
                }
                .disabled(!(value.map(isValid) ?? false))
            }
        }
        .foregroundStyle(Color.ink)
        .padding(.horizontal, 18).padding(.top, 18).padding(.bottom, 8)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color.paper)
        .sensoryFeedback(.impact(weight: .light), trigger: taps)
    }

    private func press(_ key: String) {
        taps += 1
        if untouched {
            // Le premier chiffre remplace la valeur ; le signe et l'effacement la modifient.
            text = key == "−" || key == "⌫" ? initial : ""
            untouched = false
        }
        switch key {
        case "⌫": text = String(text.dropLast())
        case "−": text = text.hasPrefix("−") ? String(text.dropFirst()) : "−" + text
        case ",":
            guard decimals, !text.contains(",") else { return }
            text += text.isEmpty || text == "−" ? "0," : ","
        default:
            let parts = text.split(separator: ",", omittingEmptySubsequences: false)
            guard parts.count < 2 || parts[1].count < 2, text.filter(\.isNumber).count < 6 else { return }
            text += key
        }
    }
}
