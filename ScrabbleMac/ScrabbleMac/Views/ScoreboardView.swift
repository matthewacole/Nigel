import SwiftUI

struct ScoreboardView: View {
    @ObservedObject var gameViewModel: GameViewModel
    
    private var players: [Player] {
        gameViewModel.gameState.players
    }
    
    private var currentIndex: Int {
        gameViewModel.gameState.currentPlayerIndex
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Scoreboard")
                .font(AppTheme.Font.title3)
                .foregroundColor(Color.tileText)
                .padding(.bottom, 4)
            
            ForEach(Array(players.enumerated()), id: \.element.id) { index, player in
                playerRow(player: player, index: index)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.sidebarBackground)
    }
    
    private func playerRow(player: Player, index: Int) -> some View {
        let previousScore = gameViewModel.aiPreviousScores[index] ?? player.score
        let scoreChange = abs(player.score - previousScore)
        let countUpDuration = scoreChange >= 15 ? 1.5 : 0.75
        
        return HStack(spacing: 10) {
            Image(systemName: player.isHuman ? "person.fill" : (player.difficulty?.iconSymbol ?? "circle.grid.2x2.fill"))
                .foregroundColor(index == currentIndex ? Color.aiPurple : Color.tileText.opacity(0.6))
                .font(.system(size: 14))
            
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(player.name)
                        .font(AppTheme.Font.body)
                        .foregroundColor(index == currentIndex ? Color.aiPurple : Color.tileText)
                        .fontWeight(index == currentIndex ? .semibold : .regular)
                    
                    if player.isComputer, let difficulty = player.difficulty {
                        Text(difficulty.displayName)
                            .font(.system(size: 9, weight: .medium, design: .rounded))
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(difficultyColor(for: difficulty).opacity(0.2))
                            .foregroundColor(difficultyColor(for: difficulty))
                            .clipShape(Capsule())
                    }
                }
                
                Text("\(player.rackCount) tiles")
                    .font(.system(size: 11, weight: .regular, design: .rounded))
                    .foregroundColor(Color.tileText.opacity(0.5))
            }
            
            Spacer()
            
            ScoreView(
                score: player.score,
                isCurrent: index == currentIndex,
                countUpDuration: countUpDuration
            )
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 10)
        .background(
            index == currentIndex
                ? Color.aiPurple.opacity(0.08)
                : Color.clear
        )
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadius - 2))
    }
    
    private func difficultyColor(for difficulty: Difficulty) -> Color {
        switch difficulty {
        case .beginner: return Color.aiGreen
        case .intermediate: return Color.aiPurple
        case .expert: return Color.tripleWordColor
        }
    }
}

// MARK: - Score View with Numeric Animation

private struct ScoreView: View {
    let score: Int
    let isCurrent: Bool
    let countUpDuration: Double
    
    var body: some View {
        Text("\(score)")
            .font(AppTheme.Font.score)
            .foregroundColor(isCurrent ? Color.aiPurple : Color.tileText)
            .contentTransition(.numericText())
            .animation(.easeInOut(duration: countUpDuration).delay(0.1), value: score)
    }
}
