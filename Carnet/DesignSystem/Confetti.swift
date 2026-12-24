import SwiftUI

/// Pluie de petits disques. Change `trigger` pour la lancer.
struct Confetti: View {
    let trigger: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start: Date?

    private static let life = 2.6
    private static let colors: [Color] = [.sun, .tomato, .sky, .leaf, .grape, .candy]

    var body: some View {
        ZStack {
            if let start {
                TimelineView(.animation) { context in
                    let t = context.date.timeIntervalSince(start)
                    Canvas { canvas, size in
                        guard t < Self.life else { return }
                        for index in 0..<70 { draw(index, at: t, in: &canvas, size: size) }
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onChange(of: trigger) { if !reduceMotion { start = Date() } }
        .task(id: start) {
            guard start != nil else { return }
            try? await Task.sleep(for: .seconds(Self.life))
            if !Task.isCancelled { start = nil }
        }
    }

    private func draw(_ index: Int, at t: Double, in canvas: inout GraphicsContext, size: CGSize) {
        // Tirage stable : chaque confetti garde sa trajectoire d'une image à l'autre.
        func random(_ salt: Int) -> Double {
            let value = sin(Double(index * 127 + salt * 311)) * 43_758.5453
            return value - value.rounded(.down)
        }
        let angle = -Double.pi / 2 + (random(1) - 0.5) * 2.2
        let speed = 420 + random(2) * 520
        let x = size.width / 2 + cos(angle) * speed * t
        let y = size.height * 0.62 + sin(angle) * speed * t + 720 * t * t
        let radius = 6 + random(3) * 9
        let flip = abs(cos(t * (5 + random(4) * 6)))
        let rect = CGRect(x: x - radius, y: y - radius * flip, width: radius * 2, height: max(2, radius * 2 * flip))
        canvas.opacity = min(1, (Self.life - t) / 0.5)
        canvas.fill(Path(ellipseIn: rect), with: .color(Self.colors[index % Self.colors.count]))
        canvas.stroke(Path(ellipseIn: rect), with: .color(.ink), lineWidth: 2)
    }
}
