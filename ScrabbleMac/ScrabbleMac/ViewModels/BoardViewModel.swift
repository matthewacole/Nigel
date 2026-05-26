import SwiftUI
import Combine

class BoardViewModel: ObservableObject {
    @Published var selectedTileId: UUID?
    @Published var hoverSquare: (row: Int, col: Int)?
    @Published var isDragging: Bool = false
    @Published var dragOffset: CGSize = .zero
    @Published var draggedTile: Tile?
    @Published var dragGlobalPosition: CGPoint?
    @Published var boardFrameReady: Bool = false
    @Published var dropFeedbackMessage: String?
    @Published var dragState: DragState = .idle
    @Published var dragStartLocation: CGPoint?
    @Published var dropSuccess: Bool?
    @Published var dragOverValidTarget: Bool = false
    @Published var dragOverInvalidTarget: Bool = false
    @Published var dragCancelled: Bool = false

    enum DragState {
        case idle
        case dragging(tile: Tile, fromRack: Bool, fromRow: Int?, fromCol: Int?)
        case returning
    }

    // Board frame + cell size for drag-and-drop coordinate conversion
    var boardFrame: CGRect = .zero
    var cellSize: CGFloat = CGFloat.boardSquareSize
    
    func updateDragTarget(at location: CGPoint, board: [[BoardSquare]]) {
        let frame = boardFrame
        guard frame.width > 0, frame.height > 0 else {
            dragOverValidTarget = false
            dragOverInvalidTarget = false
            return
        }
        
        let localX = location.x - frame.origin.x
        let localY = location.y - frame.origin.y
        let squareSize = cellSize
        let totalSize = squareSize * CGFloat(Constants.boardSize)
        
        guard localX >= 0, localX < totalSize, localY >= 0, localY < totalSize else {
            dragOverValidTarget = false
            dragOverInvalidTarget = false
            return
        }
        
        let col = Int(localX / squareSize)
        let row = Int(localY / squareSize)
        guard row >= 0, row < Constants.boardSize, col >= 0, col < Constants.boardSize else {
            dragOverValidTarget = false
            dragOverInvalidTarget = false
            return
        }
        
        // Check if square is empty or occupied
        if board[row][col].tile == nil {
            dragOverValidTarget = true
            dragOverInvalidTarget = false
        } else {
            dragOverValidTarget = false
            dragOverInvalidTarget = true
        }
    }
    
    func resetDragTargets() {
        dragOverValidTarget = false
        dragOverInvalidTarget = false
    }

    // Preview of current placement score and words
    @Published var previewScore: Int?
    @Published var previewWords: [(word: String, score: Int)]?
    @Published var previewValid: Bool = false
    @Published var previewError: String?

    private var temporarilyPlacedTiles: [UUID: (tile: Tile, row: Int, col: Int)] = [:]
    private let previewEngine = GameEngine()
    private var wordValidator: WordValidator = {
        let v = WordValidator()
        try? v.loadWordsSynchronously()
        return v
    }()

    func selectTile(_ tile: Tile) {
        selectedTileId = tile.id
    }

    func deselectTile() {
        selectedTileId = nil
    }

    var selectedTileIdValue: UUID? {
        selectedTileId
    }

    func placeTileOnBoard(tile: Tile, row: Int, col: Int, gameState: inout GameState) -> Bool {
        guard row >= 0, row < Constants.boardSize, col >= 0, col < Constants.boardSize else { return false }
        guard gameState.board[row][col].tile == nil else { return false }

        guard let rackIndex = gameState.players[gameState.currentPlayerIndex].rack.firstIndex(where: { $0.id == tile.id }) else { return false }

        gameState.players[gameState.currentPlayerIndex].rack.remove(at: rackIndex)
        gameState.board[row][col].tile = tile
        temporarilyPlacedTiles[tile.id] = (tile: tile, row: row, col: col)
        updatePreview(gameState: gameState)
        DebugLogger.shared.log(turnNumber: gameState.turnNumber, playerName: gameState.players[gameState.currentPlayerIndex].name, category: "PLACE", message: "Placed \(tile.letter)(\(tile.score)) at (\(row),\(col))")
        return true
    }

    func updatePreview(gameState: GameState) {
        let placed = getPlacedTilesList()
        guard !placed.isEmpty else {
            previewScore = nil
            previewWords = nil
            previewValid = false
            previewError = nil
            return
        }

        // Match the exact validation sequence from GameViewModel.attemptPlay()
        let result = previewEngine.validatePlacement(of: placed, board: gameState.board)

        if !result.valid {
            previewScore = nil
            previewWords = nil
            previewValid = false
            previewError = result.error ?? "Invalid placement"
            return
        }

        // Extract words and validate against dictionary
        let words = result.words.map { positions -> String in
            positions.positions.map { (row, col) in
                if let tile = gameState.board[row][col].tile {
                    return String(tile.letter)
                }
                return ""
            }.joined()
        }

        let (dictValid, invalidWords) = wordValidator.validateWords(words)
        if !dictValid {
            previewScore = nil
            previewWords = nil
            previewValid = false
            previewError = "Not in dictionary: \(invalidWords.joined(separator: ", "))"
            return
        }

        let (score, _, scoredWords) = previewEngine.calculateScore(for: result.placedTiles, direction: result.direction, board: gameState.board)
        previewScore = score
        previewWords = scoredWords
        previewValid = true
        previewError = nil
    }

    func removeTileFromBoard(at row: Int, col: Int, gameState: inout GameState) -> Tile? {
        guard row >= 0, row < Constants.boardSize, col >= 0, col < Constants.boardSize else { return nil }
        guard let tile = gameState.board[row][col].tile else { return nil }
        guard temporarilyPlacedTiles[tile.id] != nil else { return nil }

        gameState.board[row][col].tile = nil
        temporarilyPlacedTiles.removeValue(forKey: tile.id)
        gameState.players[gameState.currentPlayerIndex].rack.append(tile)
        updatePreview(gameState: gameState)
        DebugLogger.shared.log(turnNumber: gameState.turnNumber, playerName: gameState.players[gameState.currentPlayerIndex].name, category: "REMOVE", message: "Removed \(tile.letter)(\(tile.score)) from (\(row),\(col))")
        return tile
    }

    func recallAllPlaced(gameState: inout GameState) {
        let currentPlayerIndex = gameState.currentPlayerIndex
        let count = temporarilyPlacedTiles.count
        for (_, info) in temporarilyPlacedTiles {
            gameState.board[info.row][info.col].tile = nil
            gameState.players[currentPlayerIndex].rack.append(info.tile)
        }
        temporarilyPlacedTiles.removeAll()
        selectedTileId = nil
        previewScore = nil
        previewWords = nil
        previewValid = false
        previewError = nil
        objectWillChange.send()
        DebugLogger.shared.log(turnNumber: gameState.turnNumber, playerName: gameState.players[currentPlayerIndex].name, category: "RECALL", message: "Recalled \(count) tile(s) to rack")
    }

    func commitPlacedTiles() {
        temporarilyPlacedTiles.removeAll()
        selectedTileId = nil
        previewScore = nil
        previewWords = nil
        previewValid = false
        previewError = nil
    }

    func getPlacedTilesList() -> [(tile: Tile, row: Int, col: Int)] {
        temporarilyPlacedTiles.values.map { ($0.tile, $0.row, $0.col) }
    }

    func hasPlacedTiles() -> Bool {
        !temporarilyPlacedTiles.isEmpty
    }

    func isSelected(_ tileId: UUID) -> Bool {
        selectedTileId == tileId
    }

    func isSquareOccupiedByPlacedTile(squareId: UUID) -> Bool {
        temporarilyPlacedTiles.values.contains { _ in false }
    }

    func isTileTemporarilyPlaced(_ tileId: UUID) -> Bool {
        temporarilyPlacedTiles[tileId] != nil
    }

    func clearSelection() {
        selectedTileId = nil
    }
    
    func cancelDrag() {
        dragCancelled = true
        dragState = .returning
        isDragging = false
    }
    
    func completeDrag(success: Bool) {
        dropSuccess = success
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            self?.dropSuccess = nil
        }
    }
    
    func startDrag(tile: Tile, fromRack: Bool, fromRow: Int? = nil, fromCol: Int? = nil, location: CGPoint) {
        dragState = .dragging(tile: tile, fromRack: fromRack, fromRow: fromRow, fromCol: fromCol)
        dragStartLocation = location
        isDragging = true
        draggedTile = tile
        dragGlobalPosition = location
    }
    
    func endDrag() {
        dragState = .idle
        isDragging = false
        draggedTile = nil
        dragGlobalPosition = nil
        dragCancelled = false
    }
}
