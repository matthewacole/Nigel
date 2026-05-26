import SwiftUI

struct TileBagView: View {
    let bag: TileBag

    private var remainingCounts: [(letter: String, remaining: Int, total: Int, score: Int)] {
        let bagLetters = bag.tiles.reduce(into: [Character: Int]()) { counts, tile in
            counts[tile.letter, default: 0] += 1
        }
        return Constants.tileDistribution.map { (letter, info) in
            let remaining = bagLetters[letter] ?? 0
            return (letter: String(letter), remaining: remaining, total: info.count, score: info.score)
        }.sorted { $0.letter < $1.letter }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Tile Bag")
                        .font(AppTheme.Font.title2)
                        .foregroundColor(Color.tileText)
                    Text("\(bag.count) tiles remaining")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(Color.aiPurple)
                }
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 14)

            // Tile grid
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 7), spacing: 14) {
                ForEach(remainingCounts, id: \.letter) { item in
                    tileCell(item: item)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .frame(width: 420)
        .background(Color.boardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: Color.black.opacity(0.25), radius: 24, x: 0, y: 12)
    }

    private func tileCell(item: (letter: String, remaining: Int, total: Int, score: Int)) -> some View {
        let isExhausted = item.remaining == 0
        let ratio = item.total > 0 ? Double(item.remaining) / Double(item.total) : 0

        return VStack(spacing: 4) {
            // Tile with letter and score
            ZStack(alignment: .bottomTrailing) {
                RoundedRectangle(cornerRadius: 6)
                    .fill(isExhausted ? Color.squareBackground : Color.tileBackground)
                    .frame(height: 44)
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(isExhausted ? Color.clear : Color.aiPurple.opacity(0.2), lineWidth: 1)
                    )

                Text(item.letter)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(isExhausted ? Color.tileText.opacity(0.25) : Color.tileText)
                    .strikethrough(isExhausted, color: Color.tripleWordColor.opacity(0.5))

                Text("\(item.score)")
                    .font(.system(size: 9, weight: .medium, design: .rounded))
                    .foregroundColor(isExhausted ? Color.tileText.opacity(0.15) : Color.tileText.opacity(0.5))
                    .padding(.trailing, 3)
                    .padding(.bottom, 2)
            }

            // Remaining / Total
            HStack(spacing: 1) {
                Text("\(item.remaining)")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundColor(item.remaining == 0 ? Color.tripleWordColor : (item.remaining <= 1 ? Color.orange : Color.tileText))
                Text("/\(item.total)")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundColor(Color.tileText.opacity(0.4))
            }

            // Availability bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.squareBackground)
                        .frame(height: 3)
                    RoundedRectangle(cornerRadius: 2)
                        .fill(item.remaining == 0 ? Color.tripleWordColor : Color.aiPurple.opacity(0.6))
                        .frame(width: geo.size.width * ratio, height: 3)
                }
            }
            .frame(height: 3)
        }
    }
}
