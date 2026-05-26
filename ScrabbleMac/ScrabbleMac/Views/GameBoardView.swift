import SwiftUI

struct GameBoardView: View {
    @EnvironmentObject var gameViewModel: GameViewModel
    @StateObject var boardViewModel = BoardViewModel()
    @EnvironmentObject var settings: GameSettings
    @State private var showExchange = false
    @State private var exchangeSelection: Set<UUID> = []
    @State private var showTileBag = false

    var body: some View {
        ZStack {
            Color.boardBackground.ignoresSafeArea()
            mainContent
        }
        .overlay(
            Group {
                if let draggedTile = boardViewModel.draggedTile,
                   let dragPos = boardViewModel.dragGlobalPosition {
                    GeometryReader { geo in
                        TileView(tile: draggedTile, isSelected: true)
                            .frame(width: .tileSize, height: .tileSize)
                            .position(
                                x: dragPos.x - geo.frame(in: .global).origin.x,
                                y: dragPos.y - geo.frame(in: .global).origin.y
                            )
                            .shadow(color: Color.black.opacity(0.4), radius: 12, x: 0, y: 8)
                            .scaleEffect(1.15)
                    }
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                }
            }
        )
        .animation(.none, value: boardViewModel.dragGlobalPosition)
        .overlay(
            Group {
                if gameViewModel.showBingoConfetti {
                    BingoConfettiView(score: gameViewModel.bingoScore)
                        .transition(.opacity)
                }
            }
        )
        .overlay(
            Group {
                if showTileBag {
                    ZStack {
                        Color.black.opacity(0.4)
                            .ignoresSafeArea()
                            .onTapGesture { showTileBag = false }

                        TileBagView(bag: gameViewModel.gameState.bag)
                            .padding(24)
                    }
                    .transition(.opacity)
                }
            }
        )
        .onKeyPress(.escape) {
            if boardViewModel.isDragging {
                boardViewModel.cancelDrag()
                return .handled
            }
            return .ignored
        }
        .toolbar {
            ToolbarItem(placement: .navigation) {
                Button(action: { gameViewModel.gameState = GameState(); gameViewModel.lastMoveDescription = nil; gameViewModel.errorMessage = nil }) {
                    Label("New Game", systemImage: "plus.square")
                }
            }
            ToolbarItem(placement: .automatic) {
                Button(action: {}) {
                    Label("Dictionary", systemImage: "book")
                }
            }
        }
    }

    private var mainContent: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                ScoreboardView(gameViewModel: gameViewModel)

                Divider()
                    .padding(.horizontal, 12)

                ScrollView {
                    moveLogView
                }
                .frame(maxWidth: .infinity)

                tileBagButton
            }
            .frame(minWidth: 280, idealWidth: 310, maxWidth: 350)

            Divider()

            gameBoardCenter
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var gameBoardCenter: some View {
        ZStack {
            VStack(spacing: 0) {
                if let error = gameViewModel.errorMessage {
                    errorBanner(error)
                }

                ZStack {
                    BoardGridView(
                        board: $gameViewModel.gameState.board,
                        boardViewModel: boardViewModel
                    )
                    .environmentObject(gameViewModel)
                    .environmentObject(settings)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    
                    // Apple Intelligence-style glowing border during AI thinking
                    if gameViewModel.aiThinkingPlayerIndex != nil {
                        AppleIntelligenceBorderView(isBingoMode: gameViewModel.showBingoConfetti)
                            .allowsHitTesting(false)
                    }
                }

                if showExchange {
                    exchangeView
                } else {
                    previewView

                    RackView(boardViewModel: boardViewModel)
                        .environmentObject(gameViewModel)
                        .environmentObject(settings)

                    actionButtons
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func errorBanner(_ message: String) -> some View {
        Text(message)
            .font(AppTheme.Font.body)
            .foregroundColor(Color.tripleWordColor)
            .padding(.vertical, 6)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity)
            .background(Color.tripleWordColor.opacity(0.1))
    }

    @ViewBuilder
    private var previewView: some View {
        if boardViewModel.hasPlacedTiles() {
            VStack(alignment: .leading, spacing: 4) {
                if boardViewModel.previewValid, let score = boardViewModel.previewScore, let words = boardViewModel.previewWords {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(Color.green)
                        Text("Valid play: \(words.map { $0.word }.joined(separator: ", "))")
                            .font(AppTheme.Font.body)
                            .foregroundColor(Color.tileText)
                        Spacer()
                        Text("\(score) pts")
                            .font(AppTheme.Font.title3)
                            .foregroundColor(Color.aiPurple)
                    }
                } else if let error = boardViewModel.previewError {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(Color.orange)
                        Text(error)
                            .font(AppTheme.Font.body)
                            .foregroundColor(Color.tileText.opacity(0.8))
                    }
                }
            }
            .padding(.vertical, 6)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                (boardViewModel.previewValid ? Color.green : Color.orange)
                    .opacity(0.08)
            )
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadius))
            .padding(.horizontal, 16)
            .padding(.top, 4)
        }
    }

    private var actionButtons: some View {
        HStack(spacing: 12) {
            Button(action: {
                let placed = boardViewModel.getPlacedTilesList()
                gameViewModel.attemptPlay(placedTiles: placed, boardViewModel: boardViewModel)
            }) {
                Text("Play")
                    .font(AppTheme.Font.title3)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(LinearGradient.accentGradient)
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadius))
            }
            .buttonStyle(.borderless)
            .disabled(!boardViewModel.hasPlacedTiles() || gameViewModel.isAIThinking)

            Button(action: {
                showExchange = true
                exchangeSelection.removeAll()
            }) {
                Text("Exchange")
                    .font(AppTheme.Font.body)
                    .foregroundColor(Color.aiBlue)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.aiBlue.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadius))
            }
            .buttonStyle(.borderless)
            .disabled(gameViewModel.isAIThinking)

            Button(action: {
                gameViewModel.pass()
            }) {
                Text("Pass")
                    .font(AppTheme.Font.body)
                    .foregroundColor(Color.tileText.opacity(0.7))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.squareBackground)
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadius))
            }
            .buttonStyle(.borderless)
            .disabled(gameViewModel.isAIThinking)

            Button(action: {
                gameViewModel.forfeit()
            }) {
                Text("Forfeit")
                    .font(AppTheme.Font.body)
                    .foregroundColor(Color.tripleWordColor.opacity(0.8))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.tripleWordColor.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadius))
            }
            .buttonStyle(.borderless)
            .disabled(gameViewModel.isAIThinking)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private var exchangeView: some View {
        VStack(spacing: 12) {
            Text("Select tiles to exchange:")
                .font(AppTheme.Font.title3)
                .foregroundColor(Color.tileText)

            HStack(spacing: 8) {
                ForEach(gameViewModel.gameState.players[gameViewModel.gameState.currentPlayerIndex].rack) { tile in
                    TileView(tile: tile, isSelected: exchangeSelection.contains(tile.id))
                        .onTapGesture {
                            if exchangeSelection.contains(tile.id) {
                                exchangeSelection.remove(tile.id)
                            } else {
                                exchangeSelection.insert(tile.id)
                            }
                        }
                }
            }

            HStack(spacing: 12) {
                Button(action: {
                    let tiles = gameViewModel.gameState.players[gameViewModel.gameState.currentPlayerIndex].rack.filter { exchangeSelection.contains($0.id) }
                    if !tiles.isEmpty {
                        gameViewModel.exchange(tiles: tiles)
                    }
                    showExchange = false
                    exchangeSelection.removeAll()
                }) {
                    Text("Confirm Exchange")
                        .font(AppTheme.Font.body)
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(LinearGradient.accentGradient)
                        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadius))
                }
                .buttonStyle(.borderless)
                .disabled(exchangeSelection.isEmpty)

                Button(action: {
                    showExchange = false
                    exchangeSelection.removeAll()
                }) {
                    Text("Cancel")
                        .font(AppTheme.Font.body)
                        .foregroundColor(Color.tileText.opacity(0.7))
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(Color.squareBackground)
                        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadius))
                }
                .buttonStyle(.borderless)
            }
        }
        .padding(16)
    }

    // MARK: - Move Log

    private var moveLogView: some View {
        let moves = gameViewModel.gameState.moveHistory
        let moveCount = gameViewModel.gameState.moveHistory.count

        return VStack(alignment: .leading, spacing: 8) {
            Text("Move Log")
                .font(AppTheme.Font.title3)
                .foregroundColor(Color.tileText)

            if moves.isEmpty {
                Text("No moves yet")
                    .font(.system(size: 11, weight: .regular, design: .rounded))
                    .foregroundColor(Color.tileText.opacity(0.5))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
            } else {
                ForEach(Array(moves.enumerated().reversed()), id: \.offset) { offset, record in
                    moveLogRow(record: record, isNewest: offset == 0)
                        .transition(.asymmetric(
                            insertion: .move(edge: .top).combined(with: .opacity),
                            removal: .identity
                        ))
                }
                .animation(.spring(response: 0.35, dampingFraction: 0.8), value: moveCount)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.sidebarBackground)
    }

    private func moveLogRow(record: GameState.RecordedMove, isNewest: Bool) -> some View {
        let rowData = moveLogRowData(record: record)
        return VStack(spacing: 1) {
            HStack(spacing: 4) {
                Image(systemName: rowData.iconSymbol)
                    .font(.system(size: 11))
                    .foregroundColor(rowData.isHuman && rowData.isCurrent ? Color.aiPurple : Color.tileText.opacity(0.4))
                    .frame(width: 16)

                Text(rowData.pName)
                    .font(.system(size: 12, weight: rowData.isCurrent ? .semibold : .regular, design: .rounded))
                    .foregroundColor(rowData.isCurrent ? Color.aiPurple : Color.tileText.opacity(0.65))
                    .frame(minWidth: 85, maxWidth: 110, alignment: .leading)
                    .lineLimit(1)

                Spacer()

                Text(rowData.actionLabel)
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(rowData.actionColor)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            }
            .padding(.horizontal, 10)
            .padding(.top, 8)

            HStack(spacing: 4) {
                Text(rowData.actionText)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundColor(rowData.actionColor)
                    .lineLimit(1)
                    .padding(.leading, 20)

                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.bottom, 8)
        }
        .background(
            rowData.isPlay && record.turnNumber == gameViewModel.lastHumanMoveTurnNumber
                ? rowData.actionColor.opacity(0.18)
                : Color.clear
        )
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadius - 2))
    }

    private struct MoveLogRowData {
        let pName: String; let isHuman: Bool; let isCurrent: Bool
        let iconSymbol: String
        let actionColor: Color; let actionLabel: String; let actionText: String
        let isPlay: Bool
    }

    private func moveLogRowData(record: GameState.RecordedMove) -> MoveLogRowData {
        let player = record.playerIndex < gameViewModel.gameState.players.count ? gameViewModel.gameState.players[record.playerIndex] : nil
        let pName = player?.name ?? "?"
        let isHuman = player?.isHuman ?? false
        let isCurrent = record.playerIndex == gameViewModel.gameState.currentPlayerIndex
        let iconSymbol = player?.isHuman == true ? "person.fill" : (player?.difficulty?.iconSymbol ?? "circle.grid.2x2.fill")
        var actionColor = Color.tileText.opacity(0.4)
        var actionLabel = "PASS"
        var actionText = ""
        var isPlay = false
        if case .play(let w, let s) = record.action {
            actionColor = .aiGreen; actionLabel = "PLAY"; actionText = "\(w) +\(s)"; isPlay = true
        } else if case .exchange(let c) = record.action {
            actionColor = .aiBlue; actionLabel = "EXCH"; actionText = "\(c) tiles"
        }
        return MoveLogRowData(pName: pName, isHuman: isHuman, isCurrent: isCurrent, iconSymbol: iconSymbol, actionColor: actionColor, actionLabel: actionLabel, actionText: actionText, isPlay: isPlay)
    }

    private var tileBagButton: some View {
        Button(action: { showTileBag = true }) {
            HStack {
                Image(systemName: "cube.fill")
                    .font(.system(size: 12))
                Text("Tile Bag: \(gameViewModel.gameState.bag.count)")
                    .font(AppTheme.Font.body)
                Spacer()
            }
            .foregroundColor(Color.tileText)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color.sidebarBackground)
        }
        .buttonStyle(.plain)
    }
}
