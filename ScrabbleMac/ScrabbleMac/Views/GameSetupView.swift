import SwiftUI

struct GameSetupView: View {
    @State private var humanName: String = "You"
    @State private var opponents: [OpponentConfig] = [OpponentConfig()]
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var gameViewModel: GameViewModel

    struct OpponentConfig: Identifiable {
        let id = UUID()
        var name: String
        var difficulty: Difficulty

        init(difficulty: Difficulty = .beginner) {
            self.difficulty = difficulty
            self.name = difficulty.aiName
        }
    }

    var body: some View {
        ZStack {
            Color.boardBackground.ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                HStack {
                    Button(action: { dismiss() }) {
                        HStack(spacing: 6) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 14, weight: .semibold))
                            Text("Back")
                                .font(AppTheme.Font.body)
                        }
                        .foregroundColor(Color.aiPurple)
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    HStack(spacing: 4) {
                        Text("N")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundColor(Color.aiPurple)
                        Text("|")
                            .font(.system(size: 14, weight: .light))
                            .foregroundColor(Color.tileText.opacity(0.3))
                        Text("New Game")
                            .font(AppTheme.Font.title3)
                            .foregroundColor(Color.tileText)
                    }

                    Spacer()

                    Button(action: startGame) {
                        Text("Play")
                            .font(AppTheme.Font.body.weight(.semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 8)
                            .background(LinearGradient.accentGradient)
                            .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadius))
                    }
                    .buttonStyle(.plain)
                    .disabled(opponents.isEmpty)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)

                Divider()

                ScrollView {
                    VStack(spacing: 16) {
                        // Player profile section
                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(LinearGradient.accentGradient.opacity(0.12))
                                    .frame(width: 44, height: 44)
                                Image(systemName: "person.fill")
                                    .font(.system(size: 18))
                                    .foregroundColor(Color.aiPurple)
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text("Your Name")
                                    .font(AppTheme.Font.body.weight(.semibold))
                                    .foregroundColor(Color.tileText)

                                TextField("You", text: $humanName)
                                    .textFieldStyle(.roundedBorder)
                                    .font(AppTheme.Font.body)
                                    .frame(width: 180)
                            }

                            Spacer()

                            Text("Human")
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                .foregroundColor(Color.aiGreen)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(Color.aiGreen.opacity(0.12))
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                        }
                        .cardStyle(padding: 14)

                        // AI Opponents section
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                HStack(spacing: 8) {
                                    Image(systemName: "circle.grid.2x2.fill")
                                        .font(.system(size: 14))
                                        .foregroundColor(Color.aiPurple)
                                    Text("Opponents")
                                        .font(AppTheme.Font.body.weight(.semibold))
                                        .foregroundColor(Color.tileText)
                                }

                                Spacer()

                                Button(action: addOpponent) {
                                    HStack(spacing: 4) {
                                        Image(systemName: "plus.circle.fill")
                                            .font(.system(size: 14))
                                        Text("Add")
                                            .font(AppTheme.Font.body.weight(.medium))
                                    }
                                    .foregroundColor(Color.aiPurple)
                                }
                                .buttonStyle(.plain)
                                .disabled(opponents.count >= 3)
                                .opacity(opponents.count >= 3 ? 0.4 : 1)
                            }
                            .padding(.bottom, 2)

                            if opponents.isEmpty {
                                HStack {
                                    Spacer()
                                    Text("Add up to 3 AI opponents")
                                        .font(AppTheme.Font.body)
                                        .foregroundColor(Color.tileText.opacity(0.4))
                                        .padding(.vertical, 20)
                                    Spacer()
                                }
                            }

                            ForEach($opponents) { $opponent in
                                opponentCard(opponent: $opponent)
                            }
                        }
                        .cardStyle(padding: 14)

                        // Game preview
                        HStack(spacing: 16) {
                            HStack(spacing: 6) {
                                Image(systemName: "person.fill")
                                    .font(.system(size: 10))
                                    .foregroundColor(Color.aiPurple)
                                Text("1 you")
                                    .font(.system(size: 11, weight: .regular, design: .rounded))
                                    .foregroundColor(Color.tileText.opacity(0.6))
                            }

                            Text("vs")
                                .font(.system(size: 10, weight: .light, design: .rounded))
                                .foregroundColor(Color.tileText.opacity(0.3))

                            HStack(spacing: 6) {
                                 Image(systemName: "circle.grid.2x2.fill")
                                    .font(.system(size: 10))
                                    .foregroundColor(Color.aiPurple)
                                Text("\(opponents.count) AI")
                                    .font(.system(size: 11, weight: .regular, design: .rounded))
                                    .foregroundColor(Color.tileText.opacity(0.6))
                            }

                            Spacer()

                            Text("CSW21 · 15×15")
                                .font(.system(size: 10, weight: .regular, design: .rounded))
                                .foregroundColor(Color.tileText.opacity(0.4))
                        }
                        .padding(.horizontal, 4)
                    }
                    .frame(maxWidth: 460)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                }
            }
        }
    }

    private func opponentCard(opponent: Binding<OpponentConfig>) -> some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                // Color indicator dot
                RoundedRectangle(cornerRadius: 4)
                    .fill(opponent.difficulty.wrappedValue.color)
                    .frame(width: 8, height: 32)

                VStack(alignment: .leading, spacing: 2) {
                    TextField("Name", text: opponent.name)
                        .textFieldStyle(.plain)
                        .font(AppTheme.Font.body.weight(.semibold))
                        .foregroundColor(Color.tileText)
                        .frame(width: 130)

                    Text(opponent.difficulty.wrappedValue.displayName)
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundColor(opponent.difficulty.wrappedValue.color.opacity(0.8))
                }

                Spacer()

                // Remove button
                Button(action: { removeOpponent(opponent.wrappedValue) }) {
                    Image(systemName: "trash")
                        .font(.system(size: 11))
                        .foregroundColor(Color.tripleWordColor.opacity(0.6))
                }
                .buttonStyle(.plain)
                .disabled(opponents.count <= 1)
                .opacity(opponents.count <= 1 ? 0.3 : 1)
            }

            // Full-width difficulty selector
            HStack(spacing: 6) {
                ForEach(Difficulty.allCases) { diff in
                    Button(action: { opponent.wrappedValue.difficulty = diff }) {
                        Text(diff.displayName)
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundColor(opponent.difficulty.wrappedValue == diff ? .white : diff.color)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                            .background(
                                opponent.difficulty.wrappedValue == diff ?
                                    diff.color :
                                    diff.color.opacity(0.1)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .onChange(of: opponent.wrappedValue.difficulty) { _, newDiff in
            opponent.wrappedValue.name = newDiff.aiName
        }
    }

    private func addOpponent() {
        guard opponents.count < 3 else { return }
        let difficulties: [Difficulty] = [.beginner, .intermediate, .expert]
        let nextDifficulty = difficulties[min(opponents.count, difficulties.count - 1)]
        opponents.append(OpponentConfig(difficulty: nextDifficulty))
    }

    private func removeOpponent(_ opponent: OpponentConfig) {
        guard opponents.count > 1 else { return }
        opponents.removeAll { $0.id == opponent.id }
    }

    private func startGame() {
        let humanPlayer = Player(name: humanName.isEmpty ? "You" : humanName, type: .human)
        let aiPlayers = opponents.map { config in
            Player(name: config.name, type: .computer, difficulty: config.difficulty)
        }
        gameViewModel.startNewGame(players: [humanPlayer] + aiPlayers)
        dismiss()
    }
}
