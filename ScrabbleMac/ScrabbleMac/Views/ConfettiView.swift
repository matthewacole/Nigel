import SwiftUI

struct BingoConfettiView: View {
    let score: Int
    @State private var startTime = Date()

    private let colors: [Color] = [
        .aiPurple, .aiBlue, .aiPink, .aiGreen,
        Color(red: 1.0, green: 0.84, blue: 0.0),
        Color(red: 1.0, green: 0.6, blue: 0.2),
        Color(red: 0.35, green: 0.85, blue: 0.55),
    ]

    var body: some View {
        TimelineView(.animation) { timeline in
            let elapsed = startTime.distance(to: timeline.date)

            ZStack {
                Color.black.opacity(min(1.0, elapsed * 2) * 0.35)
                    .ignoresSafeArea()

                Canvas { ctx, size in
                    for i in 0..<400 {
                        let p = particle(index: i, time: elapsed, canvasSize: size)
                        guard p.opacity > 0.01 else { continue }
                        ctx.opacity = p.opacity
                        ctx.fill(
                            Path(ellipseIn: p.rect),
                            with: .color(p.color)
                        )
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                VStack(spacing: 8) {
                    Text("BINGO!")
                        .font(.system(size: 56, weight: .black, design: .rounded))
                        .foregroundStyle(LinearGradient.accentGradient)
                        .shadow(color: .aiPurple.opacity(0.6), radius: 12)
                        .scaleEffect(min(1.0, elapsed / 0.3), anchor: .center)
                        .opacity(elapsed < 3.5 ? 1.0 : max(0, 1.0 - (elapsed - 3.5) * 2))

                    Text("+\(score) pts")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .shadow(color: .black.opacity(0.4), radius: 6)
                        .scaleEffect(min(1.0, elapsed / 0.3), anchor: .center)
                        .opacity(elapsed < 3.5 ? 1.0 : max(0, 1.0 - (elapsed - 3.5) * 2))
                }
            }
            .opacity(elapsed < 4.5 ? 1.0 : 0.0)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .onAppear {
            startTime = Date()
        }
    }

    private func particle(index: Int, time: Double, canvasSize: CGSize) -> (rect: CGRect, color: Color, opacity: Double) {
        let hash = Double(index) * 0.618033988749895
        let xStart = (hash.truncatingRemainder(dividingBy: 1.0)) * canvasSize.width
        let delay = (hash * 2.0).truncatingRemainder(dividingBy: 1.0)
        let speed = 180.0 + (hash * 100.0).truncatingRemainder(dividingBy: 150.0)
        let drift = (hash * 400.0).truncatingRemainder(dividingBy: 120.0) - 60.0
        let adjustedTime = time - delay
        guard adjustedTime > 0 else { return (.zero, .clear, 0) }

        let y = -30.0 + adjustedTime * speed
        let xPos = xStart + drift * sin(adjustedTime * 2.5)
        let particleSize: CGFloat = 3.0 + (hash * 5.0).truncatingRemainder(dividingBy: 10.0)
        let colorIndex = Int((hash * 100.0).truncatingRemainder(dividingBy: Double(colors.count)))

        let opacity: Double
        if y > canvasSize.height + 50 {
            opacity = 0
        } else if y > canvasSize.height - 50 {
            opacity = (canvasSize.height + 50 - y) / 100.0
        } else {
            opacity = 1.0
        }

        return (
            CGRect(x: xPos, y: y, width: particleSize, height: particleSize * 0.6),
            colors[colorIndex % colors.count],
            opacity
        )
    }
}
