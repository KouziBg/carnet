import SwiftUI

/// Fonte, la kettlebell. Elle réagit à la journée.
struct Fonte: View {
    enum Mood: Equatable { case happy, sleepy, strong, party }

    var mood: Mood = .happy
    var color: Color = .tomato
    var size: CGFloat = 130
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hop = 0

    var body: some View {
        Button { hop += 1 } label: { figure }
            .buttonStyle(.plain)
            .sensoryFeedback(.impact(weight: .heavy), trigger: hop)
            .accessibilityLabel("Fonte, la kettlebell")
            .accessibilityHint("Touche-la pour la faire sauter")
    }

    @ViewBuilder private var figure: some View {
        if reduceMotion {
            FonteFigure(mood: mood, color: color, blink: false).frame(width: size, height: size)
        } else {
            TimelineView(.animation(minimumInterval: 1 / 30)) { context in
                let t = context.date.timeIntervalSinceReferenceDate
                let speed = mood == .party ? 7.0 : mood == .sleepy ? 1.4 : 2.6
                let breath = sin(t * speed)
                FonteFigure(mood: mood, color: color, blink: t.truncatingRemainder(dividingBy: 3.7) < 0.13)
                    .scaleEffect(x: 1 - breath * 0.015, y: 1 + breath * 0.025, anchor: .bottom)
                    .rotationEffect(.degrees(mood == .party ? sin(t * 5) * 7 : mood == .sleepy ? 5 : 0), anchor: .bottom)
            }
            .frame(width: size, height: size)
            .keyframeAnimator(initialValue: Hop(), trigger: hop) { view, value in
                view.scaleEffect(x: value.squash, y: 2 - value.squash, anchor: .bottom).offset(y: value.y)
            } keyframes: { _ in
                KeyframeTrack(\.squash) {
                    CubicKeyframe(1.18, duration: 0.09)
                    CubicKeyframe(0.9, duration: 0.16)
                    CubicKeyframe(1.14, duration: 0.2)
                    SpringKeyframe(1, duration: 0.3, spring: .bouncy)
                }
                KeyframeTrack(\.y) {
                    LinearKeyframe(0, duration: 0.09)
                    CubicKeyframe(-size * 0.3, duration: 0.17)
                    CubicKeyframe(0, duration: 0.17)
                }
            }
        }
    }

    private struct Hop {
        var squash: CGFloat = 1
        var y: CGFloat = 0
    }
}

private struct FonteFigure: View {
    let mood: Fonte.Mood
    let color: Color
    let blink: Bool

    var body: some View {
        Canvas { context, size in
            let s = min(size.width, size.height) / 100
            context.scaleBy(x: s, y: s)
            let line = StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)
            func fill(_ path: Path, _ color: Color) { context.fill(path, with: .color(color)) }
            func ink(_ path: Path, _ style: StrokeStyle? = nil) { context.stroke(path, with: .color(.ink), style: style ?? line) }

            fill(Path(ellipseIn: CGRect(x: 20, y: 92, width: 60, height: 7)), .ink.opacity(0.18))

            // Bras
            var arms = Path()
            if mood == .strong || mood == .party {
                arms.move(to: CGPoint(x: 22, y: 64)); arms.addQuadCurve(to: CGPoint(x: 8, y: 40), control: CGPoint(x: 2, y: 62))
                arms.move(to: CGPoint(x: 78, y: 64)); arms.addQuadCurve(to: CGPoint(x: 92, y: 40), control: CGPoint(x: 98, y: 62))
            } else {
                arms.move(to: CGPoint(x: 21, y: 66)); arms.addQuadCurve(to: CGPoint(x: 9, y: 82), control: CGPoint(x: 10, y: 70))
                arms.move(to: CGPoint(x: 79, y: 66)); arms.addQuadCurve(to: CGPoint(x: 91, y: 82), control: CGPoint(x: 90, y: 70))
            }
            ink(arms, StrokeStyle(lineWidth: 6, lineCap: .round))

            // Anse
            var handle = Path()
            handle.move(to: CGPoint(x: 31, y: 44))
            handle.addCurve(to: CGPoint(x: 69, y: 44), control1: CGPoint(x: 16, y: 2), control2: CGPoint(x: 84, y: 2))
            ink(handle, StrokeStyle(lineWidth: 17, lineCap: .round))
            context.stroke(handle, with: .color(color), style: StrokeStyle(lineWidth: 9, lineCap: .round))

            // Corps
            var body = Path()
            body.move(to: CGPoint(x: 34, y: 94))
            body.addCurve(to: CGPoint(x: 50, y: 32), control1: CGPoint(x: 4, y: 82), control2: CGPoint(x: 14, y: 32))
            body.addCurve(to: CGPoint(x: 66, y: 94), control1: CGPoint(x: 86, y: 32), control2: CGPoint(x: 96, y: 82))
            body.closeSubpath()
            fill(body, color)
            var shine = Path()
            shine.move(to: CGPoint(x: 27, y: 60)); shine.addQuadCurve(to: CGPoint(x: 37, y: 43), control: CGPoint(x: 28, y: 48))
            context.stroke(shine, with: .color(.white.opacity(0.75)), style: StrokeStyle(lineWidth: 5, lineCap: .round))
            ink(body)

            // Joues
            for x in [27.0, 64.0] { fill(Path(ellipseIn: CGRect(x: x, y: 69, width: 9, height: 6)), .candy) }

            // Yeux
            for x in [39.0, 61.0] {
                if mood == .sleepy || blink {
                    var lid = Path()
                    lid.move(to: CGPoint(x: x - 5, y: 62)); lid.addQuadCurve(to: CGPoint(x: x + 5, y: 62), control: CGPoint(x: x, y: 66))
                    ink(lid)
                } else if mood == .party {
                    var arc = Path()
                    arc.move(to: CGPoint(x: x - 5, y: 64)); arc.addQuadCurve(to: CGPoint(x: x + 5, y: 64), control: CGPoint(x: x, y: 54))
                    ink(arc)
                } else {
                    fill(Path(ellipseIn: CGRect(x: x - 5, y: 55, width: 10, height: 13)), .ink)
                    fill(Path(ellipseIn: CGRect(x: x - 1, y: 57, width: 4, height: 4)), .white)
                }
            }
            if mood == .strong {
                var brows = Path()
                brows.move(to: CGPoint(x: 32, y: 49)); brows.addLine(to: CGPoint(x: 44, y: 53))
                brows.move(to: CGPoint(x: 68, y: 49)); brows.addLine(to: CGPoint(x: 56, y: 53))
                ink(brows)
            }

            // Bouche
            var mouth = Path()
            switch mood {
            case .sleepy:
                mouth.addEllipse(in: CGRect(x: 47, y: 72, width: 6, height: 7))
                fill(mouth, .ink)
            case .happy:
                mouth.move(to: CGPoint(x: 43, y: 73)); mouth.addQuadCurve(to: CGPoint(x: 57, y: 73), control: CGPoint(x: 50, y: 82))
                ink(mouth)
            case .strong, .party:
                mouth.move(to: CGPoint(x: 40, y: 72)); mouth.addLine(to: CGPoint(x: 60, y: 72))
                mouth.addQuadCurve(to: CGPoint(x: 40, y: 72), control: CGPoint(x: 50, y: 92)); mouth.closeSubpath()
                fill(mouth, .white)
                ink(mouth, StrokeStyle(lineWidth: 3.5, lineJoin: .round))
            }

            if mood == .sleepy {
                for (index, point) in [CGPoint(x: 80, y: 30), CGPoint(x: 90, y: 16)].enumerated() {
                    context.draw(Text("z").font(.system(size: index == 0 ? 14 : 19, weight: .black, design: .rounded)).foregroundStyle(Color.ink), at: point)
                }
            }
        }
    }
}

/// Bulle de Fonte.
struct SpeechBubble: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.fun(.body, .bold))
            .foregroundStyle(Color.ink)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 14).padding(.vertical, 11)
            .frame(maxWidth: .infinity, alignment: .leading)
            .sticker(.paper, radius: 18, depth: 4)
            .background(alignment: .leading) {
                Tail().fill(Color.ink).frame(width: 18, height: 22).offset(x: -13)
            }
            .overlay(alignment: .leading) {
                Tail().fill(Color.paper).frame(width: 13, height: 13).offset(x: -8)
            }
    }

    private struct Tail: Shape {
        func path(in rect: CGRect) -> Path {
            Path { path in
                path.move(to: CGPoint(x: rect.maxX, y: rect.minY))
                path.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
                path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
                path.closeSubpath()
            }
        }
    }
}
