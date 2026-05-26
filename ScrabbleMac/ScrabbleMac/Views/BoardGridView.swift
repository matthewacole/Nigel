import SwiftUI

struct BoardGridView: View {
    @Binding var board: [[BoardSquare]]
    @ObservedObject var boardViewModel: BoardViewModel
    @EnvironmentObject var gameViewModel: GameViewModel
    @EnvironmentObject var settings: GameSettings

    var body: some View {
        GeometryReader { geometry in
            let coordLabelW: CGFloat = settings.showBoardCoordinates ? 20 : 0
            let coordLabelH: CGFloat = settings.showBoardCoordinates ? 14 : 0
            let availW = geometry.size.width - coordLabelW
            let availH = geometry.size.height - coordLabelH
            let cellFromW = floor(availW / CGFloat(Constants.boardSize))
            let cellFromH = floor(availH / CGFloat(Constants.boardSize))
            let cellSize = max(22, min(cellFromW, cellFromH))

            let boardW = cellSize * CGFloat(Constants.boardSize) + coordLabelW
            let boardH = cellSize * CGFloat(Constants.boardSize) + coordLabelH

            VStack(spacing: 0) {
                Spacer()
                HStack(spacing: 0) {
                    Spacer()

                    VStack(spacing: 0) {
                        if settings.showBoardCoordinates {
                            HStack(spacing: 0) {
                                Spacer().frame(width: coordLabelW)
                                ForEach(0..<Constants.boardSize, id: \.self) { col in
                                    Text(String(col + 1))
                                        .font(.system(size: max(6, cellSize * 0.2), weight: .medium, design: .rounded))
                                        .foregroundColor(Color.tileText.opacity(0.5))
                                        .frame(width: cellSize, height: coordLabelH)
                                }
                            }
                        }

                        ForEach(0..<Constants.boardSize, id: \.self) { row in
                            HStack(spacing: 0) {
                                if settings.showBoardCoordinates {
                                    Text(String(row + 1))
                                        .font(.system(size: max(6, cellSize * 0.2), weight: .medium, design: .rounded))
                                        .foregroundColor(Color.tileText.opacity(0.5))
                                        .frame(width: coordLabelW, height: cellSize)
                                }

                                ForEach(0..<Constants.boardSize, id: \.self) { col in
                                    boardSquareView(row: row, col: col, cellSize: cellSize)
                                }
                            }
                        }
                    }
                    .frame(width: boardW, height: boardH)

                    Spacer()
                }
                Spacer()
            }
            .onAppear {
                boardViewModel.boardFrame = geometry.frame(in: .global)
                boardViewModel.cellSize = cellSize
                boardViewModel.boardFrameReady = true
            }
            .onChange(of: geometry.frame(in: .global)) { _, newFrame in
                boardViewModel.boardFrame = newFrame
            }
            .onChange(of: cellSize) { _, newSize in
                boardViewModel.cellSize = newSize
            }
            .onChange(of: boardViewModel.dragGlobalPosition) { _, newPosition in
                if let pos = newPosition, boardViewModel.isDragging {
                    boardViewModel.updateDragTarget(at: pos, board: board)
                }
            }
        }
    }

    private func boardSquareView(row: Int, col: Int, cellSize: CGFloat) -> some View {
        let square = board[row][col]
        let isHovered = boardViewModel.hoverSquare?.0 == row && boardViewModel.hoverSquare?.1 == col
        let isHumanTurn = gameViewModel.gameState.currentPlayer.isHuman
        let centerSquare = (row == Constants.startingSquare.row && col == Constants.startingSquare.col)
        let cornerRadius = min(6, cellSize * 0.15)

        return ZStack {
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(backgroundColor(for: square.bonus))

            if square.isEmpty {
                if centerSquare {
                    centerStarView(size: cellSize)
                } else {
                    bonusLabel(for: square.bonus, size: cellSize)
                }
            }

            if let tile = square.tile {
                let isTemporary = boardViewModel.isTileTemporarilyPlaced(tile.id)
                TileView(tile: tile, isSelected: boardViewModel.selectedTileId == tile.id, size: cellSize)
                    .transition(.scale.combined(with: .opacity))
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius)
                            .stroke(isTemporary ? Color.yellow.opacity(0.9) : Color.clear, lineWidth: 3)
                    )
                    .gesture(
                        isTemporary ?
                            DragGesture(minimumDistance: 5, coordinateSpace: .global)
                                .onChanged { value in
                                    boardViewModel.startDrag(tile: tile, fromRack: false, fromRow: row, fromCol: col, location: value.location)
                                    boardViewModel.dragGlobalPosition = value.location
                                }
                                .onEnded { value in
                                    handleDropFromBoard(tile: tile, at: value.location, fromRow: row, fromCol: col)
                                    boardViewModel.endDrag()
                                }
                            : nil
                    )
            }

            if isHovered && (boardViewModel.selectedTileId != nil || boardViewModel.isDragging) && square.isEmpty && isHumanTurn {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(Color.aiPurple.opacity(0.3))
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius)
                            .stroke(Color.aiPurple, lineWidth: 2)
                    )
            }
            
            // Red highlight for invalid drop target during drag
            if isHovered && boardViewModel.dragOverInvalidTarget && boardViewModel.isDragging {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(Color.red.opacity(0.3))
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius)
                            .stroke(Color.red, lineWidth: 2)
                    )
            }
            
            if let dropSuccess = boardViewModel.dropSuccess {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(dropSuccess ? Color.green.opacity(0.3) : Color.red.opacity(0.3))
                    .transition(.opacity)
            }
        }
        .frame(width: cellSize, height: cellSize)
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius)
                .stroke(centerSquare && square.isEmpty ? Color.centerStarColor.opacity(0.5) : Color.squareBorder, lineWidth: centerSquare && square.isEmpty ? 1.5 : 0.5)
        )
        .onTapGesture {
            handleTap(row: row, col: col)
        }
        .onHover { hovering in
            if hovering {
                boardViewModel.hoverSquare = (row, col)
            } else if boardViewModel.hoverSquare?.0 == row && boardViewModel.hoverSquare?.1 == col {
                boardViewModel.hoverSquare = nil
            }
        }
        .onKeyPress(.escape) {
            if boardViewModel.isDragging {
                boardViewModel.cancelDrag()
                return .handled
            }
            return .ignored
        }
    }

    private func centerStarView(size: CGFloat) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: min(6, size * 0.15))
                .fill(Color.centerStarColor.opacity(0.15))
            Image(systemName: "star.fill")
                .font(.system(size: max(10, size * 0.4), weight: .medium))
                .foregroundColor(Color.centerStarColor.opacity(0.7))
        }
    }

    private func backgroundColor(for bonus: BonusType) -> Color {
        switch bonus {
        case .tripleWord: return Color.tripleWordColor
        case .doubleWord: return Color.doubleWordColor
        case .tripleLetter: return Color.tripleLetterColor
        case .doubleLetter: return Color.doubleLetterColor
        case .center: return Color.centerStarColor.opacity(0.3)
        case .normal: return Color.squareBackground
        }
    }

    private func bonusLabel(for bonus: BonusType, size: CGFloat) -> some View {
        Group {
            if bonus != .normal && bonus != .center {
                Text(bonus.displayText)
                    .font(.system(size: max(5, size * 0.2), weight: .heavy, design: .rounded))
                    .foregroundColor(.white.opacity(0.9))
            }
        }
    }

    private func handleTap(row: Int, col: Int) {
        let square = board[row][col]

        if let tile = square.tile {
            if boardViewModel.isTileTemporarilyPlaced(tile.id) {
                _ = boardViewModel.removeTileFromBoard(at: row, col: col, gameState: &gameViewModel.gameState)
            }
            boardViewModel.deselectTile()
            return
        }

        guard let selectedId = boardViewModel.selectedTileId,
              let tileIndex = gameViewModel.gameState.players[gameViewModel.gameState.currentPlayerIndex].rack.firstIndex(where: { $0.id == selectedId }) else {
            return
        }

        let tile = gameViewModel.gameState.players[gameViewModel.gameState.currentPlayerIndex].rack[tileIndex]
        _ = boardViewModel.placeTileOnBoard(tile: tile, row: row, col: col, gameState: &gameViewModel.gameState)
    }

    private func handleDropFromBoard(tile: Tile, at location: CGPoint, fromRow: Int, fromCol: Int) {
        let frame = boardViewModel.boardFrame
        guard frame.width > 0 else {
            _ = boardViewModel.removeTileFromBoard(at: fromRow, col: fromCol, gameState: &gameViewModel.gameState)
            boardViewModel.completeDrag(success: false)
            return
        }

        let localX = location.x - frame.origin.x
        let localY = location.y - frame.origin.y
        let squareSize = boardViewModel.cellSize
        let totalSize = squareSize * CGFloat(Constants.boardSize)

        guard localX >= 0, localX < totalSize, localY >= 0, localY < totalSize else {
            _ = boardViewModel.removeTileFromBoard(at: fromRow, col: fromCol, gameState: &gameViewModel.gameState)
            boardViewModel.completeDrag(success: false)
            return
        }

        let col = Int(localX / squareSize)
        let row = Int(localY / squareSize)
        guard row >= 0, row < Constants.boardSize, col >= 0, col < Constants.boardSize else {
            _ = boardViewModel.removeTileFromBoard(at: fromRow, col: fromCol, gameState: &gameViewModel.gameState)
            boardViewModel.completeDrag(success: false)
            return
        }

        guard !(row == fromRow && col == fromCol) else {
            boardViewModel.completeDrag(success: false)
            return
        }

        let square = gameViewModel.gameState.board[row][col]
        if square.tile == nil {
            _ = boardViewModel.removeTileFromBoard(at: fromRow, col: fromCol, gameState: &gameViewModel.gameState)
            _ = boardViewModel.placeTileOnBoard(tile: tile, row: row, col: col, gameState: &gameViewModel.gameState)
            boardViewModel.completeDrag(success: true)
        } else {
            _ = boardViewModel.removeTileFromBoard(at: fromRow, col: fromCol, gameState: &gameViewModel.gameState)
            boardViewModel.completeDrag(success: false)
        }
    }
}
