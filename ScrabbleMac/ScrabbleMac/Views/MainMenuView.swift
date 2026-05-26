import SwiftUI

struct MainMenuView: View {
    @Binding var showDictionary: Bool
    @Binding var showTutorial: Bool
    @State private var hasSavedGame = false
    @State private var showNewGame = false
    @State private var currentTagline: String = ""
    @EnvironmentObject var gameViewModel: GameViewModel

    private static let taglines: [String] = [
        "It's not about the words you know, it's about the ones you can fake",
        "Making your vocabulary seem bigger than it is since 1938",
        "Where Q is a queen and nobody talks about U",
        "The only place where X, Z, and J are your best friends",
        "Turning letters into points since before it was cool",
        "Rack 'em, stack 'em, play 'em",
        "If you can't spell, just play parallel",
        "Seven tiles, infinite possibilities",
        "The original word game, now with more smarm",
        "Bingo! (That means 50 extra points, not a game of chance)",
        "Where your vocabulary is tested and your friendships are too",
        "Building words, crushing dreams",
        "Your rack is full of vowels again, isn't it",
        "Expert Nigel is judging your word choices",
        "Triple word score: where dreams go to die",
        "It's called a rack, not a suggestion",
        "The only game where having all consonants is a personality trait",
        "Stop trying to make 'qi' happen. Actually no, keep doing that.",
        "Letter distribution carefully balanced for maximum frustration",
        "We put the 'scrab' in scrabble, whatever that means",
        "Fifty points for using all seven tiles, zero for humility",
        "Where 'za' is a word and that's fine",
        "Premium squares not included in your vocabulary",
        "The game that separates the lexicographers from the pretenders",
        "Challenge accepted. Your move.",
        "Parallel play sounds dirty but it's just good strategy",
        "If at first you don't succeed, play a bingo",
        "Your move is valid. Barely.",
        "Some people play for fun. You play to win. We respect that.",
        "The dictionary is law. We wrote it down.",
        "Strategic tile placement since the Roosevelt administration",
        "C-S-W-2-1. You're welcome.",
        "Yes, 'qat' is a word. Yes, we're sure.",
        "Where the only thing sharper than your mind is the tile corners",
        "Vowels are temporary, triple word scores are forever",
        "Not all who wander are lost, but you might want to check your rack",
        "Playing the board, not the person. Unless they deserve it.",
        "The word is 'quixotic'. Good luck.",
        "Sometimes the best play is passing. This is not one of those times.",
        "Blank tiles? We don't need no stinking blank tiles.",
        "Seven tiles. One board. Infinite shame.",
        "Your Scrabble vocabulary is showing, and it looks great",
        "Letter multipliers: because 1 point for A is just insulting",
        "Expert mode: where even your best word gets a 'meh'",
        "The tile bag giveth and the tile bag taketh away",
        "Building words one vowel-heavy rack at a time",
        "Strategy: place word, get points, look smug",
        "The only game where four-letter words are encouraged",
        "Dictionaries consulted, arguments settled, fun had",
        "Play the word, not the player. That's what the timer is for.",
    ]

    var body: some View {
        ZStack {
            Color.boardBackground.ignoresSafeArea()

            FallingTilesView()
                .blur(radius: 4)
                .opacity(0.18)
                .allowsHitTesting(false)

            VStack(spacing: 24) {
                Spacer()

                NigelLogoView(tileSize: 64)

                Text(currentTagline)
                    .font(AppTheme.Font.body)
                    .foregroundColor(Color.tileText.opacity(0.6))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 60)

                VStack(spacing: 14) {
                    if hasSavedGame {
                        menuCard(
                            icon: "play.circle.fill",
                            title: "Resume Game",
                            subtitle: "Continue your last game",
                            color: Color.aiGreen,
                            action: { _ = gameViewModel.loadSavedGame() }
                        )
                    }

                    menuCard(
                        icon: "plus.square.fill",
                        title: "New Game",
                        subtitle: "Start a fresh game",
                        color: Color.aiPurple,
                        action: { showNewGame = true }
                    )

                    menuCard(
                        icon: "book.fill",
                        title: "Dictionary",
                        subtitle: "Look up valid words",
                        color: Color.aiBlue,
                        action: { showDictionary = true }
                    )

                    menuCard(
                        icon: "lightbulb.fill",
                        title: "Tutorial",
                        subtitle: "Learn how to play",
                        color: Color.aiPink,
                        action: { showTutorial = true }
                    )
                }
                .padding(.horizontal, 240)

                Spacer()
            }
        }
        .onAppear {
            hasSavedGame = AutosaveManager.shared.hasSavedGame()
            currentTagline = Self.taglines.randomElement() ?? Self.taglines[0]
        }
        .sheet(isPresented: $showNewGame) {
            GameSetupView()
        }
    }

    private func menuCard(icon: String, title: String, subtitle: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 24))
                    .foregroundColor(color)
                    .frame(width: 44, height: 44)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(AppTheme.Font.title2)
                        .foregroundColor(Color.tileText)
                    Text(subtitle)
                        .font(AppTheme.Font.body)
                        .foregroundColor(Color.tileText.opacity(0.6))
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .foregroundColor(Color.tileText.opacity(0.3))
            }
            .cardStyle()
        }
        .buttonStyle(.plain)
    }
}

private struct FallingTilesView: View {
    private let colors: [Color] = [.aiPurple, .aiBlue, .aiPink, .aiGreen, Color(red: 1.0, green: 0.84, blue: 0.0)]
    @State private var startTime = Date()

    var body: some View {
        TimelineView(.animation) { timeline in
            let elapsed = startTime.distance(to: timeline.date)
            Canvas { ctx, size in
                for i in 0..<30 {
                    let p = particle(index: i, time: elapsed, canvasSize: size)
                    guard p.opacity > 0.01 else { continue }
                    ctx.opacity = p.opacity
                    ctx.fill(Path(roundedRect: p.rect, cornerRadius: p.rect.width * 0.15), with: .color(p.color))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .ignoresSafeArea()
    }

    private func particle(index: Int, time: Double, canvasSize: CGSize) -> (rect: CGRect, color: Color, opacity: Double) {
        let hash = Double(index) * 0.381966011250105
        let xStart = (hash.truncatingRemainder(dividingBy: 1.0)) * canvasSize.width
        let speed = 25.0 + (hash * 30.0).truncatingRemainder(dividingBy: 35.0)
        let drift = (hash * 200.0).truncatingRemainder(dividingBy: 40.0) - 20.0
        let period = (hash * 20.0).truncatingRemainder(dividingBy: 10.0) + 8.0

        let wrappedY = (time * speed).truncatingRemainder(dividingBy: canvasSize.height + 80) - 40
        let xPos = xStart + drift * sin(time * 2.0 * .pi / period)

        let particleSize: CGFloat = 50.0 + (hash * 20.0).truncatingRemainder(dividingBy: 30.0)
        let colorIndex = Int((hash * 100.0).truncatingRemainder(dividingBy: Double(colors.count)))

        return (
            CGRect(x: xPos, y: wrappedY, width: particleSize, height: particleSize),
            colors[colorIndex % colors.count],
            0.6
        )
    }
}
