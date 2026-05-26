import SwiftUI

struct RackView: View {
    @EnvironmentObject var gameViewModel: GameViewModel
    @ObservedObject var boardViewModel: BoardViewModel

    /// Always show the human player's rack, never the AI's
    private var humanPlayer: Player? {
        gameViewModel.gameState.players.first { $0.isHuman }
    }

    private var isHumanTurn: Bool {
        gameViewModel.gameState.currentPlayer.isHuman
    }

    var body: some View {
        HStack(spacing: AppTheme.rackSpacing) {
            if let human = humanPlayer, isHumanTurn {
                ForEach(human.rack) { tile in
                    rackTileView(tile: tile)
                }
            } else {
                // Show placeholder during AI turn
                Text("Opponent's turn...")
                    .font(AppTheme.Font.body)
                    .foregroundColor(Color.tileText.opacity(0.5))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 8)
            }

            Spacer(minLength: 16)

            rackActions
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .glassPanel()
    }

    private func rackTileView(tile: Tile) -> some View {
        let isSelected = boardViewModel.selectedTileId == tile.id
        return TileView(tile: tile, isSelected: isSelected, size: boardViewModel.cellSize)
            .onTapGesture {
                if boardViewModel.selectedTileId == tile.id {
                    boardViewModel.deselectTile()
                } else {
                    boardViewModel.selectTile(tile)
                }
            }
            .gesture(
                DragGesture(minimumDistance: 10, coordinateSpace: .global)
                    .onChanged { value in
                        guard boardViewModel.boardFrameReady else {
                            boardViewModel.dropFeedbackMessage = "Board not ready"
                            return
                        }
                        guard case .idle = boardViewModel.dragState else {
                            DebugLogger.shared.log(turnNumber: gameViewModel.gameState.turnNumber, playerName: gameViewModel.gameState.currentPlayer.name, category: "DRAG", message: "Drag blocked: state not idle", data: ["dragState": String(describing: boardViewModel.dragState)])
                            return
                        }
                        
                        boardViewModel.startDrag(tile: tile, fromRack: true, location: value.location)
                        updateHoverSquare(at: value.location)
                        boardViewModel.updateDragTarget(at: value.location, board: gameViewModel.gameState.board)
                    }
                    .onEnded { value in
                        guard boardViewModel.boardFrameReady else {
                            boardViewModel.dropFeedbackMessage = nil
                            boardViewModel.endDrag()
                            boardViewModel.resetDragTargets()
                            return
                        }
                        
                        handleDrop(tile: tile, at: value.location)
                        boardViewModel.endDrag()
                        boardViewModel.resetDragTargets()
                        boardViewModel.hoverSquare = nil
                        boardViewModel.dropFeedbackMessage = nil
                    }
            )
            .onKeyPress(.escape) {
                if boardViewModel.isDragging {
                    boardViewModel.cancelDrag()
                    return .handled
                }
                return .ignored
            }
            .transaction { transaction in
                transaction.animation = .spring(response: 0.15, dampingFraction: 0.8)
            }
            .animation(AppTheme.animationSpring, value: boardViewModel.selectedTileId)
    }

    private func updateHoverSquare(at location: CGPoint) {
        let frame = boardViewModel.boardFrame
        guard frame.width > 0, frame.height > 0 else { return }

        let localX = location.x - frame.origin.x
        let localY = location.y - frame.origin.y
        let squareSize = boardViewModel.cellSize
        let totalSize = squareSize * CGFloat(Constants.boardSize)

        guard localX >= 0, localX < totalSize, localY >= 0, localY < totalSize else {
            boardViewModel.hoverSquare = nil
            return
        }

        let col = Int(localX / squareSize)
        let row = Int(localY / squareSize)
        if row >= 0 && row < Constants.boardSize && col >= 0 && col < Constants.boardSize {
            boardViewModel.hoverSquare = (row, col)
        } else {
            boardViewModel.hoverSquare = nil
        }
    }

    private func handleDrop(tile: Tile, at location: CGPoint) {
        // Compute drop square directly from board frame, independent of onHover
        let frame = boardViewModel.boardFrame
        guard frame.width > 0 else {
            DebugLogger.shared.log(turnNumber: gameViewModel.gameState.turnNumber, playerName: gameViewModel.gameState.currentPlayer.name, category: "DRAG", message: "Drop failed: board frame not ready", data: ["frame": frame.debugDescription])
            boardViewModel.completeDrag(success: false)
            boardViewModel.deselectTile()
            return
        }

        let localX = location.x - frame.origin.x
        let localY = location.y - frame.origin.y
        let squareSize = boardViewModel.cellSize
        let totalSize = squareSize * CGFloat(Constants.boardSize)

        guard localX >= 0, localX < totalSize, localY >= 0, localY < totalSize else {
            DebugLogger.shared.log(turnNumber: gameViewModel.gameState.turnNumber, playerName: gameViewModel.gameState.currentPlayer.name, category: "DRAG", message: "Drop failed: outside board bounds", data: ["location": "\(location.x),\(location.y)", "local": "\(localX),\(localY)", "totalSize": totalSize])
            boardViewModel.completeDrag(success: false)
            boardViewModel.deselectTile()
            return
        }

        let col = Int(localX / squareSize)
        let row = Int(localY / squareSize)
        guard row >= 0, row < Constants.boardSize, col >= 0, col < Constants.boardSize else {
            DebugLogger.shared.log(turnNumber: gameViewModel.gameState.turnNumber, playerName: gameViewModel.gameState.currentPlayer.name, category: "DRAG", message: "Drop failed: invalid row/col", data: ["row": row, "col": col])
            boardViewModel.completeDrag(success: false)
            boardViewModel.deselectTile()
            return
        }

        guard let tileIndex = gameViewModel.gameState.players[gameViewModel.gameState.currentPlayerIndex].rack.firstIndex(where: { $0.id == tile.id }) else {
            DebugLogger.shared.log(turnNumber: gameViewModel.gameState.turnNumber, playerName: gameViewModel.gameState.currentPlayer.name, category: "DRAG", message: "Drop failed: tile not in rack", data: ["tileId": tile.id.uuidString, "rackCount": gameViewModel.gameState.players[gameViewModel.gameState.currentPlayerIndex].rack.count])
            boardViewModel.completeDrag(success: false)
            boardViewModel.deselectTile()
            return
        }

        let tileToPlace = gameViewModel.gameState.players[gameViewModel.gameState.currentPlayerIndex].rack[tileIndex]
        let square = gameViewModel.gameState.board[row][col]
        if square.tile == nil {
            let placed = boardViewModel.placeTileOnBoard(tile: tileToPlace, row: row, col: col, gameState: &gameViewModel.gameState)
            if placed {
                DebugLogger.shared.log(turnNumber: gameViewModel.gameState.turnNumber, playerName: gameViewModel.gameState.currentPlayer.name, category: "DRAG", message: "Drop succeeded: \(tile.letter) at (\(row),\(col))", data: ["tile": String(tile.letter), "row": row, "col": col])
                boardViewModel.completeDrag(success: true)
                boardViewModel.deselectTile()
            } else {
                DebugLogger.shared.log(turnNumber: gameViewModel.gameState.turnNumber, playerName: gameViewModel.gameState.currentPlayer.name, category: "DRAG", message: "Drop failed: placeTileOnBoard returned false", data: ["tile": String(tile.letter)])
                boardViewModel.completeDrag(success: false)
            }
        } else {
            DebugLogger.shared.log(turnNumber: gameViewModel.gameState.turnNumber, playerName: gameViewModel.gameState.currentPlayer.name, category: "DRAG", message: "Drop failed: square occupied", data: ["row": row, "col": col, "occupant": square.tile.map { String($0.letter) } ?? "nil"])
            boardViewModel.completeDrag(success: false)
            boardViewModel.deselectTile()
        }
    }

    private var rackActions: some View {
        HStack(spacing: 8) {
            Button(action: {
                gameViewModel.shuffleRack()
            }) {
                Label("Shuffle", systemImage: "arrow.triangle.2.circlepath")
                    .font(AppTheme.Font.body)
            }
            .buttonStyle(.borderless)
            .foregroundColor(Color.aiPurple)

            Button(action: {
                boardViewModel.recallAllPlaced(gameState: &gameViewModel.gameState)
            }) {
                Label("Recall", systemImage: "arrow.uturn.backward")
                    .font(AppTheme.Font.body)
            }
            .buttonStyle(.borderless)
            .foregroundColor(Color.aiBlue)
        }
    }
}
