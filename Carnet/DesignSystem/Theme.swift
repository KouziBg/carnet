import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }

    static let ink = Color(hex: 0x1B1429)
    static let paper = Color(hex: 0xFFFFFF)
    static let sun = Color(hex: 0xFFCB2E)
    static let tomato = Color(hex: 0xFF6242)
    static let sky = Color(hex: 0x5C9DFF)
    static let leaf = Color(hex: 0x4FD68A)
    static let grape = Color(hex: 0xA685FF)
    static let candy = Color(hex: 0xFF9CC8)
    static let mist = Color(hex: 0xF0ECF7)
}

extension Font {
    static func fun(_ style: Font.TextStyle, _ weight: Font.Weight = .heavy) -> Font {
        .system(style, design: .rounded, weight: weight)
    }
}

/// Fond autocollant : contour épais et ombre nette.
struct Sticker: ViewModifier {
    var fill: Color
    var radius: CGFloat = 22
    var depth: CGFloat = 5
    var dashed = false

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .background {
                ZStack {
                    if !dashed { shape.fill(Color.ink).offset(y: depth) }
                    shape.fill(fill)
                    shape.strokeBorder(Color.ink, style: StrokeStyle(lineWidth: 3, dash: dashed ? [8, 6] : []))
                }
            }
            .padding(.bottom, dashed ? 0 : depth)
    }
}

extension View {
    func sticker(_ fill: Color, radius: CGFloat = 22, depth: CGFloat = 5, dashed: Bool = false) -> some View {
        modifier(Sticker(fill: fill, radius: radius, depth: depth, dashed: dashed))
    }

    /// Feuille du bas, à hauteur fixe ou pleine hauteur.
    @ViewBuilder func plainSheet(height: CGFloat? = nil) -> some View {
        if let height {
            presentationDetents([.height(height)]).presentationDragIndicator(.visible)
        } else {
            presentationDetents([.large]).presentationDragIndicator(.visible)
        }
    }
}

/// Bouton qui s'enfonce vraiment.
struct ChunkyStyle: ButtonStyle {
    var fill: Color = .sun
    var radius: CGFloat = 20
    var depth: CGFloat = 6
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let pressed = configuration.isPressed
        configuration.label
            .foregroundStyle(Color.ink)
            .background {
                shape.fill(isEnabled ? fill : Color(hex: 0xD9D3E3))
                shape.strokeBorder(Color.ink, lineWidth: 3)
            }
            .offset(y: pressed ? depth : 0)
            .background(alignment: .top) { shape.fill(Color.ink).offset(y: depth) }
            .padding(.bottom, depth)
            .contentShape(shape)
            .animation(.spring(response: 0.18, dampingFraction: 0.55), value: pressed)
    }
}

/// Grand bouton pleine largeur.
struct BigButton: View {
    let title: String
    var symbol: String?
    var fill: Color = .sun
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if let symbol { Image(systemName: symbol) }
                Text(title).lineLimit(1).minimumScaleFactor(0.7)
            }
            .font(.fun(.title3, .black))
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, minHeight: 56)
        }
        .buttonStyle(ChunkyStyle(fill: fill))
    }
}

/// Petit bouton rond avec un symbole.
struct IconButton: View {
    let symbol: String
    let label: String
    var fill: Color = .paper
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).font(.fun(.headline, .black)).frame(width: 44, height: 44)
        }
        .buttonStyle(ChunkyStyle(fill: fill, radius: 16, depth: 4))
        .accessibilityLabel(label)
    }
}

/// Fond d'écran : couleur pleine et grosses pastilles, comme des disques posés au sol.
struct Ground: View {
    let color: Color

    var body: some View {
        color.overlay {
            GeometryReader { geo in
                Circle().stroke(Color.white.opacity(0.22), lineWidth: 34)
                    .frame(width: 300, height: 300).position(x: geo.size.width - 20, y: 60)
                Circle().stroke(Color.white.opacity(0.16), lineWidth: 26)
                    .frame(width: 220, height: 220).position(x: 10, y: geo.size.height * 0.62)
            }
        }
        .clipped()
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

struct ScreenTitle: View {
    let text: String
    var body: some View {
        Text(text).font(.fun(.largeTitle, .black)).foregroundStyle(Color.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Valeur avec boutons − et + , pour les réglages.
struct ValueStepper: View {
    let label: String
    let text: String
    let canLower: Bool
    let canRaise: Bool
    let change: (Int) -> Void

    var body: some View {
        HStack(spacing: 10) {
            Text(label).font(.fun(.body, .bold)).frame(maxWidth: .infinity, alignment: .leading)
            IconButton(symbol: "minus", label: "Baisser : \(label)", fill: .mist) { change(-1) }.disabled(!canLower)
            Text(text).font(.fun(.headline, .black)).monospacedDigit().frame(minWidth: 62).lineLimit(1).minimumScaleFactor(0.7)
            IconButton(symbol: "plus", label: "Augmenter : \(label)", fill: .mist) { change(1) }.disabled(!canRaise)
        }
    }
}
