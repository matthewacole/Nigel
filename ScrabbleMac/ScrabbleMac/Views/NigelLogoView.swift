import SwiftUI

struct NigelLogoView: View {
    var tileSize: CGFloat = 72
    var spacing: CGFloat = 5

    private let tiles: [(letter: Character, score: Int, isGlowing: Bool)] = [
        ("N", 1, false),
        ("I", 1, false),
        ("G", 2, false),
        ("E", 1, false),
        ("L", 1, true)
    ]

    var body: some View {
        HStack(spacing: spacing) {
            ForEach(tiles, id: \.letter) { tile in
                nigelTile(letter: tile.letter, score: tile.score, isGlowing: tile.isGlowing)
            }
        }
    }

    private func nigelTile(letter: Character, score: Int, isGlowing: Bool) -> some View {
        ZStack(alignment: .bottomTrailing) {
            RoundedRectangle(cornerRadius: tileSize / 6.5)
                .fill(Color.tileBackground)
                .shadow(color: Color.black.opacity(isGlowing ? 0.25 : 0.12), radius: isGlowing ? 6 : 2, y: isGlowing ? 3 : 1)

            VStack(spacing: 0) {
                Text(String(letter))
                    .font(.system(size: tileSize * 0.48, weight: .bold, design: .rounded))
                    .foregroundColor(Color.tileText)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Text("\(score)")
                .font(.system(size: tileSize * 0.22, weight: .semibold, design: .rounded))
                .foregroundColor(Color.tileText.opacity(0.65))
                .padding(.trailing, tileSize * 0.06)
                .padding(.bottom, tileSize * 0.04)
        }
        .frame(width: tileSize, height: tileSize)
        .overlay(
            RoundedRectangle(cornerRadius: tileSize / 6.5)
                .stroke(isGlowing ? Color.aiPurple : Color.tileBackground, lineWidth: isGlowing ? 2.5 : 0)
        )
        .glowEffect(color: .aiPurple, radius: isGlowing ? 12 : 0)
    }
}