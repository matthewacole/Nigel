import SwiftUI

struct TutorialView: View {
    @State private var currentPage = 0
    @Environment(\.dismiss) private var dismiss

    private let pages: [TutorialPage] = [
        TutorialPage(
            title: "Welcome to Nigel",
            subtitle: "The classic word game",
            icon: "text.bubble.fill",
            content: "Nigel is a word game where players take turns forming words on a game board using letter tiles. Each letter has a point value, and the goal is to score the most points by creating words that connect to tiles already on the board."
        ),
        TutorialPage(
            title: "The Board",
            subtitle: "Bonus squares multiply your score",
            icon: "grid.fill",
            content: "The board is a 15x15 grid with special bonus squares:\n\n- DL (Double Letter): doubles a letter's value\n- TL (Triple Letter): triples a letter's value\n- DW (Double Word): doubles the whole word\n- TW (Triple Word): triples the whole word\n- Star (Center): acts as a Double Word and is the starting square"
        ),
        TutorialPage(
            title: "Your Rack",
            subtitle: "Place tiles to form words",
            icon: "rectangle.grid.1x2.fill",
            content: "Each player starts with 7 tiles on their rack. Select a tile from your rack, then click an empty board square to place it. You can also drag tiles directly onto the board. When you've placed all the tiles for your word, press Play to submit your move."
        ),
        TutorialPage(
            title: "Scoring",
            subtitle: "Maximize every move",
            icon: "star.fill",
            content: "Each letter tile has a point value (common letters like A, E are worth 1; rare letters like Q, Z are worth 10). Bonus squares on the board multiply your score. If you use all 7 tiles in a single turn, you earn a 50-point BINGO bonus!"
        ),
        TutorialPage(
            title: "Playing Words",
            subtitle: "Rules for valid moves",
            icon: "text.append.fill",
            content: "Words must be placed in a single horizontal or vertical line. Every new word must connect to at least one tile already on the board. The first move must cover the center star. All words formed by your placement must be valid dictionary words."
        ),
        TutorialPage(
            title: "Tips & Strategy",
            subtitle: "Master the game",
            icon: "lightbulb.fill",
            content: "- Save high-value tiles (J, Q, X, Z) for bonus squares\n- Look for prefixes and suffixes to extend existing words\n- Balance your rack — keep a mix of vowels and consonants\n- Use the S tile strategically to pluralize words\n- Block opponents from reaching Triple Word squares\n- If stuck, exchange tiles rather than passing"
        )
    ]

    var body: some View {
        ZStack {
            Color.boardBackground.ignoresSafeArea()

            VStack(spacing: 24) {
                Spacer()

                pageView(for: pages[currentPage])
                    .id(currentPage)
                    .transition(.slide)

                Spacer()

                pageIndicator

                HStack(spacing: 16) {
                    if currentPage > 0 {
                        Button("Back") {
                            withAnimation(.easeInOut) { currentPage -= 1 }
                        }
                        .font(AppTheme.Font.body)
                        .foregroundColor(Color.aiPurple)
                    }

                    Spacer()

                    if currentPage < pages.count - 1 {
                        Button("Skip") {
                            dismiss()
                        }
                        .font(AppTheme.Font.body)
                        .foregroundColor(Color.tileText.opacity(0.5))

                        Button("Next") {
                            withAnimation(.easeInOut) { currentPage += 1 }
                        }
                        .font(AppTheme.Font.body)
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 8)
                        .background(LinearGradient.accentGradient)
                        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadius))
                    } else {
                        Button("Done") {
                            dismiss()
                        }
                        .font(AppTheme.Font.body)
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 8)
                        .background(LinearGradient.accentGradient)
                        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadius))
                    }
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 24)
            }
        }
        .frame(minWidth: 500, minHeight: 400)
    }

    private var pageIndicator: some View {
        HStack(spacing: 6) {
            ForEach(0..<pages.count, id: \.self) { index in
                Circle()
                    .fill(index == currentPage ? Color.aiPurple : Color.tileText.opacity(0.3))
                    .frame(width: 8, height: 8)
            }
        }
    }

    private func pageView(for page: TutorialPage) -> some View {
        VStack(spacing: 20) {
            Image(systemName: page.icon)
                .font(.system(size: 48))
                .foregroundStyle(LinearGradient.accentGradient)

            VStack(spacing: 6) {
                Text(page.title)
                    .font(AppTheme.Font.title)
                    .foregroundColor(Color.tileText)

                Text(page.subtitle)
                    .font(AppTheme.Font.body)
                    .foregroundColor(Color.tileText.opacity(0.6))
            }

            Text(page.content)
                .font(AppTheme.Font.body)
                .foregroundColor(Color.tileText)
                .lineSpacing(4)
                .padding(.horizontal, 40)
        }
        .cardStyle(padding: 24)
        .padding(.horizontal, 80)
    }
}

private struct TutorialPage {
    let title: String
    let subtitle: String
    let icon: String
    let content: String
}