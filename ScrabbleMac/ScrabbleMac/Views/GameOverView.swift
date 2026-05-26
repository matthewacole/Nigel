import SwiftUI

struct GameOverView: View {
    @EnvironmentObject var gameViewModel: GameViewModel
    @Environment(\.dismiss) private var dismiss

    private var sortedResults: [(player: Player, finalScore: Int)] {
        gameViewModel.winners.sorted { $0.finalScore > $1.finalScore }
    }

    var body: some View {
        ZStack {
            Color.boardBackground.ignoresSafeArea()

            VStack(spacing: 28) {
                Text("Game Over")
                    .font(AppTheme.Font.largeTitle)
                    .foregroundStyle(LinearGradient.accentGradient)

                if let winner = sortedResults.first {
                    VStack(spacing: 6) {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 36))
                            .foregroundColor(Color.aiPurple)
                            .glowEffect(color: .aiPurple, radius: 12)

                        Text(winner.player.name)
                            .font(AppTheme.Font.title)
                            .foregroundColor(Color.tileText)

                        Text("\(winner.finalScore) points")
                            .font(AppTheme.Font.score)
                            .foregroundColor(Color.aiPurple)
                    }
                }

                VStack(spacing: 10) {
                    ForEach(Array(sortedResults.enumerated()), id: \.element.player.id) { index, result in
                        HStack(spacing: 12) {
                            Text("\(index + 1)")
                                .font(AppTheme.Font.body)
                                .foregroundColor(Color.tileText.opacity(0.5))
                                .frame(width: 24)

                            Image(systemName: result.player.isHuman ? "person.fill" : (result.player.difficulty?.iconSymbol ?? "circle.grid.2x2.fill"))
                                .foregroundColor(index == 0 ? Color.aiPurple : Color.tileText.opacity(0.6))

                            VStack(alignment: .leading, spacing: 2) {
                                Text(result.player.name)
                                    .font(AppTheme.Font.body)
                                    .foregroundColor(index == 0 ? Color.aiPurple : Color.tileText)

                                if !result.player.rack.isEmpty {
                                    Text("Rack penalty: -\(result.player.rackValue())")
                                        .font(.system(size: 11, weight: .regular, design: .rounded))
                                        .foregroundColor(Color.tripleWordColor.opacity(0.8))
                                }
                            }

                            Spacer()

                            Text("\(result.finalScore)")
                                .font(AppTheme.Font.score)
                                .foregroundColor(index == 0 ? Color.aiPurple : Color.tileText)
                        }
                        .padding(.vertical, 10)
                        .padding(.horizontal, 14)
                        .cardStyle()
                    }
                }
                .padding(.horizontal, 200)

                Spacer()

                VStack(spacing: 12) {
                    Button(action: { gameViewModel.gameState = GameState() }) {
                        Text("New Game")
                            .font(AppTheme.Font.title3)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(LinearGradient.accentGradient)
                            .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadius))
                    }
                    .buttonStyle(.plain)

                    Button(action: { gameViewModel.gameState = GameState() }) {
                        Text("Main Menu")
                            .font(AppTheme.Font.body)
                            .foregroundColor(Color.tileText.opacity(0.7))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Color.squareBackground)
                            .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadius))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 200)
                .padding(.bottom, 24)
            }
            .padding(.vertical, 40)

            // Save game log prompt
            if gameViewModel.showGameLogPrompt {
                Color.black.opacity(0.4)
                    .ignoresSafeArea()

                VStack(spacing: 20) {
                    Text("Save Game Log?")
                        .font(AppTheme.Font.title2)
                        .foregroundColor(Color.tileText)

                    Text("A detailed game report with play analysis is available.")
                        .font(AppTheme.Font.body)
                        .foregroundColor(Color.tileText.opacity(0.7))
                        .multilineTextAlignment(.center)

                    HStack(spacing: 16) {
                        Button(action: { gameViewModel.dismissGameLogPrompt() }) {
                            Text("Don't Save")
                                .font(AppTheme.Font.body)
                                .foregroundColor(Color.tileText.opacity(0.7))
                                .padding(.horizontal, 24)
                                .padding(.vertical, 10)
                                .background(Color.squareBackground)
                                .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadius))
                        }
                        .buttonStyle(.plain)

                        Button(action: { gameViewModel.saveGameLog() }) {
                            Text("Save Game Log")
                                .font(AppTheme.Font.body.weight(.semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 24)
                                .padding(.vertical, 10)
                                .background(LinearGradient.accentGradient)
                                .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadius))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(24)
                .background(Color.tileBackground)
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadius))
                .shadow(color: Color.black.opacity(0.15), radius: 16)
            }
        }
    }
}
