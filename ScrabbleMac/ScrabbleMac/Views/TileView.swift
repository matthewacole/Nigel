import SwiftUI

struct TileView: View {
    let tile: Tile?
    var isHighlighted: Bool = false
    var isSelected: Bool = false
    var size: CGFloat = .tileSize

    var body: some View {
        Group {
            if let tile = tile {
                tileContent(for: tile)
            } else {
                emptyTile
            }
        }
        .frame(width: size, height: size)
    }

    private func tileContent(for tile: Tile) -> some View {
        let s = size / CGFloat.tileSize
        let letterFont = SwiftUI.Font.system(size: 16 * s, weight: .bold, design: .rounded)
        let scoreFont = SwiftUI.Font.system(size: 8 * s, weight: .medium, design: .rounded)
        let cornerRadius = AppTheme.tileCornerRadius * s

        return ZStack(alignment: .bottomTrailing) {
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(Color.tileBackground)
                .shadow(color: Color.black.opacity(0.15), radius: 2, y: 1)

            Text(String(tile.letter))
                .font(letterFont)
                .foregroundColor(Color.tileText)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            Text("\(tile.score)")
                .font(scoreFont)
                .foregroundColor(Color.tileText.opacity(0.7))
                .padding(.horizontal, 3 * s)
                .padding(.vertical, 2 * s)
        }
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius)
                .stroke(isSelected ? Color.aiPurple : (isHighlighted ? Color.aiBlue : Color.clear), lineWidth: isSelected ? 2.5 : 1.5)
        )
        .glowEffect(color: .aiPurple, radius: isSelected ? 8 : 0)
        .animation(AppTheme.animationSpring, value: isSelected)
    }

    private var emptyTile: some View {
        RoundedRectangle(cornerRadius: AppTheme.tileCornerRadius)
            .fill(Color.clear)
    }
}
