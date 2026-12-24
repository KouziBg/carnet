import SwiftUI

/// Dessin de la charge en cours : barre et disques, haltère, colonne de poids ou lest.
struct LoadArt: View {
    let kind: LoadKind
    let grams: Int

    var body: some View {
        Group {
            switch kind {
            case .barbell: BarbellArt(grams: grams)
            case .dumbbell: DumbbellArt(grams: grams)
            case .machine: StackArt(grams: grams)
            case .bodyweight: HangingArt(grams: grams)
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.55), value: grams)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(description)
    }

    private var description: String {
        guard kind == .barbell else { return "\(Format.load(grams, kind)) kilos" }
        let plates = Plates.perSide(total: grams).plates
        return plates.isEmpty ? "Barre seule" : "De chaque côté : " + plates.map { Format.kilos($0) }.joined(separator: ", ")
    }
}

/// Couleurs des disques olympiques.
struct PlateLook {
    let color: Color
    let height: CGFloat
    let width: CGFloat

    init(grams: Int) {
        switch grams {
        case 25_000: (color, height, width) = (Color(hex: 0xF0383B), 1, 20)
        case 20_000: (color, height, width) = (Color(hex: 0x2F6BFF), 1, 18)
        case 15_000: (color, height, width) = (Color(hex: 0xFFCB2E), 0.9, 17)
        case 10_000: (color, height, width) = (Color(hex: 0x35C46F), 0.76, 16)
        case 5_000: (color, height, width) = (.white, 0.6, 14)
        case 2_500: (color, height, width) = (Color(hex: 0x4A4058), 0.48, 12)
        default: (color, height, width) = (Color(hex: 0xC9C2D6), 0.38, 10)
        }
    }
}

private struct BarbellArt: View {
    let grams: Int

    var body: some View {
        GeometryReader { geo in
            let plates = Plates.perSide(total: grams).plates
            let room = geo.size.width / 2 - 62
            let natural = plates.reduce(CGFloat(0)) { $0 + PlateLook(grams: $1).width + 2 }
            let squeeze = min(1, room / max(natural, 1))
            ZStack {
                Capsule().fill(Color(hex: 0xE4DFEE)).overlay(Capsule().strokeBorder(Color.ink, lineWidth: 3))
                    .frame(height: 13)
                HStack(spacing: 0) {
                    side(plates.reversed(), height: geo.size.height, squeeze: squeeze, alignment: .trailing)
                    Color.clear.frame(width: 86)
                    side(plates, height: geo.size.height, squeeze: squeeze, alignment: .leading)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    private func side(_ plates: [Int], height: CGFloat, squeeze: CGFloat, alignment: Alignment) -> some View {
        HStack(spacing: 2 * squeeze) {
            if alignment == .leading { collar }
            ForEach(Array(plates.enumerated()), id: \.offset) { _, grams in
                let look = PlateLook(grams: grams)
                RoundedRectangle(cornerRadius: 6 * squeeze, style: .continuous).fill(look.color)
                    .overlay(RoundedRectangle(cornerRadius: 6 * squeeze, style: .continuous).strokeBorder(Color.ink, lineWidth: 3 * max(0.6, squeeze)))
                    .frame(width: look.width * squeeze, height: height * look.height)
                    .transition(.scale(scale: 0.2).combined(with: .offset(x: alignment == .leading ? 70 : -70)).combined(with: .opacity))
            }
            if alignment == .trailing { collar }
        }
        .frame(maxWidth: .infinity, alignment: alignment)
    }

    private var collar: some View {
        RoundedRectangle(cornerRadius: 3).fill(Color.ink).frame(width: 8, height: 26)
    }
}

private struct DumbbellArt: View {
    let grams: Int

    var body: some View {
        GeometryReader { geo in
            // De 1 à 50 kg, la tête grossit à vue d'œil.
            let scale = 0.42 + 0.58 * min(1, max(0, Double(grams) / 50_000)).squareRoot()
            let head = geo.size.height * scale
            HStack(spacing: -4) {
                hex(head)
                Capsule().fill(Color(hex: 0xE4DFEE)).overlay(Capsule().strokeBorder(Color.ink, lineWidth: 3)).frame(width: 74, height: 20)
                    .zIndex(-1)
                hex(head)
            }
            .rotationEffect(.degrees(-7))
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    private func hex(_ height: CGFloat) -> some View {
        HStack(spacing: -3) {
            RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color.grape)
                .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(Color.ink, lineWidth: 3))
                .frame(width: height * 0.5, height: height)
        }
    }
}

private struct StackArt: View {
    let grams: Int
    private let slabs = 9

    var body: some View {
        GeometryReader { geo in
            let selected = min(slabs, max(0, Int((Double(grams) / 10_000).rounded(.up))))
            let slab = geo.size.height / CGFloat(slabs + 1)
            VStack(spacing: 0) {
                Rectangle().fill(Color.ink).frame(width: 6, height: slab)
                ForEach(1...slabs, id: \.self) { index in
                    let lifted = index <= selected
                    RoundedRectangle(cornerRadius: 4).fill(lifted ? Color.leaf : Color.white)
                        .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Color.ink, lineWidth: 2.5))
                        .overlay(alignment: .trailing) {
                            if index == selected {
                                Capsule().fill(Color.sun).overlay(Capsule().strokeBorder(Color.ink, lineWidth: 2.5))
                                    .frame(width: 34, height: max(9, slab * 0.8)).offset(x: 22)
                            }
                        }
                        .frame(width: 128, height: slab)
                        .offset(y: lifted ? -3 : 0)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }
}

private struct HangingArt: View {
    let grams: Int

    var body: some View {
        GeometryReader { geo in
            let h = geo.size.height
            HStack(alignment: .center, spacing: 14) {
                Fonte(mood: .strong, color: .sky, size: h)
                if grams > 0 {
                    let look = PlateLook(grams: Plates.sizes.last { $0 >= grams } ?? 25_000)
                    Circle().fill(look.color).overlay(Circle().strokeBorder(Color.ink, lineWidth: 3))
                        .overlay(Circle().fill(Color.ink).frame(width: 12))
                        .frame(width: h * max(0.5, look.height * 0.85))
                        .transition(.scale)
                } else if grams < 0 {
                    // Une assistance allège : un ballon.
                    VStack(spacing: 0) {
                        Ellipse().fill(Color.candy).overlay(Ellipse().strokeBorder(Color.ink, lineWidth: 3)).frame(width: h * 0.5, height: h * 0.6)
                        Rectangle().fill(Color.ink).frame(width: 2.5, height: h * 0.3)
                    }
                    .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .frame(width: geo.size.width, height: h)
        }
    }
}
