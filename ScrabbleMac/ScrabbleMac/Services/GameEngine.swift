import Foundation

class GameEngine {
    var state: GameState

    init() {
        self.state = GameState()
    }

    func newGame(players: [Player]) -> GameState {
        var state = GameState()
        state.players = players
        state.phase = .playing
        state.currentPlayerIndex = 0
        state.turnNumber = 1

        for index in state.players.indices {
            let drawn = state.bag.draw(count: Constants.rackSize)
            state.players[index].rack = drawn
        }

        self.state = state
        return state
    }

    func resumeGame(from state: GameState) {
        self.state = state
    }

    func placeTile(_ tile: Tile, at row: Int, col: Int) -> Bool {
        guard row >= 0, row < Constants.boardSize, col >= 0, col < Constants.boardSize else { return false }
        guard state.board[row][col].tile == nil else { return false }

        state.board[row][col].tile = tile
        if let rackIndex = state.players[state.currentPlayerIndex].rack.firstIndex(where: { $0.id == tile.id }) {
            state.players[state.currentPlayerIndex].rack.remove(at: rackIndex)
        }
        return true
    }

    func removeTile(at row: Int, col: Int) -> Tile? {
        guard row >= 0, row < Constants.boardSize, col >= 0, col < Constants.boardSize else { return nil }
        guard let tile = state.board[row][col].tile else { return nil }

        state.board[row][col].tile = nil
        state.players[state.currentPlayerIndex].rack.append(tile)
        return tile
    }

    func validatePlacement(of tiles: [(tile: Tile, row: Int, col: Int)], board: [[BoardSquare]]) -> MoveValidationResult {
        guard !tiles.isEmpty else {
            return MoveValidationResult(valid: false, error: "No tiles placed")
        }

        let placedPositions = Set(tiles.map { "\($0.row),\($0.col)" })
        let hasExistingTiles = board.enumerated().contains { (r, row) in
            row.enumerated().contains { (c, sq) in
                sq.tile != nil && !placedPositions.contains("\(r),\(c)")
            }
        }

        if !hasExistingTiles {
            let coversCenter = tiles.contains { $0.row == Constants.startingSquare.row && $0.col == Constants.startingSquare.col }
            if !coversCenter {
                return MoveValidationResult(valid: false, error: "First move must cover the center square")
            }
        } else {
            let touchesExisting = tiles.contains { placedTile in
                hasAdjacentPlacedTile(placedTile.row, placedTile.col, board: board, placedTiles: tiles.map { ($0.row, $0.col) })
            }
            if !touchesExisting {
                return MoveValidationResult(valid: false, error: "Tiles must connect to existing words on the board")
            }
        }

        let rows = Set(tiles.map(\.row))
        let cols = Set(tiles.map(\.col))

        var direction: MoveDirection
        if tiles.count == 1 {
            direction = .horizontal
        } else if rows.count == 1 {
            direction = .horizontal
        } else if cols.count == 1 {
            direction = .vertical
        } else {
            return MoveValidationResult(valid: false, error: "Tiles must be placed in a single row or column")
        }

        let sorted: [(tile: Tile, row: Int, col: Int)]
        if direction == .horizontal {
            sorted = tiles.sorted { $0.col < $1.col }
            for i in 0..<(sorted.count - 1) {
                var col = sorted[i].col + 1
                while col < sorted[i + 1].col {
                    if board[sorted[i].row][col].tile == nil {
                        return MoveValidationResult(valid: false, error: "Gaps are not allowed in a word")
                    }
                    col += 1
                }
            }
        } else {
            sorted = tiles.sorted { $0.row < $1.row }
            for i in 0..<(sorted.count - 1) {
                var row = sorted[i].row + 1
                while row < sorted[i + 1].row {
                    if board[row][sorted[i].col].tile == nil {
                        return MoveValidationResult(valid: false, error: "Gaps are not allowed in a word")
                    }
                    row += 1
                }
            }
        }

        let words = extractWords(from: sorted, direction: direction, board: board)

        return MoveValidationResult(valid: true, error: nil, words: words, direction: direction, placedTiles: sorted)
    }

    func calculateScore(for tiles: [(tile: Tile, row: Int, col: Int)], direction: MoveDirection, board: [[BoardSquare]]) -> (score: Int, isBingo: Bool, words: [(word: String, score: Int)]) {
        let words = extractWords(from: tiles, direction: direction, board: board)
        var totalScore = 0
        var scoredWords: [(word: String, score: Int)] = []
        let placedPositions = Set(tiles.map { "\($0.row),\($0.col)" })

        for (_, positions) in words {
            var wordMultiplier = 1
            var wordScore = 0

            for (row, col) in positions {
                let square = board[row][col]
                if let tile = square.tile {
                    let isNewlyPlaced = placedPositions.contains("\(row),\(col)")
                    if isNewlyPlaced {
                        let letterMultiplier = square.bonus.scoreMultiplier.letter
                        let wMultiplier = square.bonus.scoreMultiplier.word
                        wordMultiplier *= wMultiplier
                        wordScore += tile.score * letterMultiplier
                    } else {
                        wordScore += tile.score
                    }
                }
            }

            wordScore *= wordMultiplier
            totalScore += wordScore
            scoredWords.append((wordString(from: positions, board: board), wordScore))
        }

        let isBingo = tiles.count == Constants.rackSize
        if isBingo {
            totalScore += Constants.bingoBonus
        }

        return (totalScore, isBingo, scoredWords)
    }

    func commitMove(_ move: Move) {
        let playerIndex = state.currentPlayerIndex
        state.players[playerIndex].score += move.score
        state.players[playerIndex].consecutivePasses = 0

        let tilesUsed = move.tileCount
        let tilesToDraw = min(tilesUsed, state.bag.count)
        let drawn = state.bag.draw(count: tilesToDraw)
        state.players[playerIndex].rack.append(contentsOf: drawn)

        state.moveHistory.append(GameState.RecordedMove(
            playerIndex: playerIndex,
            action: .play(word: move.wordsFormed.joined(separator: ", "), score: move.score),
            scoreGained: move.score,
            turnNumber: state.turnNumber
        ))

        advanceTurn()
    }

    func exchangeTiles(_ tiles: [Tile]) {
        let playerIndex = state.currentPlayerIndex
        guard tiles.count <= 7 else { return }

        for tile in tiles {
            if let idx = state.players[playerIndex].rack.firstIndex(where: { $0.id == tile.id }) {
                state.players[playerIndex].rack.remove(at: idx)
            }
        }

        let drawn = state.bag.draw(count: tiles.count)
        state.players[playerIndex].rack.append(contentsOf: drawn)
        state.bag.returnTiles(tiles)

        state.players[playerIndex].consecutivePasses = 0

        state.moveHistory.append(GameState.RecordedMove(
            playerIndex: playerIndex,
            action: .exchange(tileCount: tiles.count),
            scoreGained: 0,
            turnNumber: state.turnNumber
        ))

        advanceTurn()
    }

    func pass() {
        let playerIndex = state.currentPlayerIndex
        state.players[playerIndex].consecutivePasses += 1

        state.moveHistory.append(GameState.RecordedMove(
            playerIndex: playerIndex,
            action: .pass,
            scoreGained: 0,
            turnNumber: state.turnNumber
        ))

        advanceTurn()
    }

    func checkGameOver() -> Bool {
        for player in state.players {
            if player.rack.isEmpty && state.bag.isEmpty {
                return true
            }
        }

        let allPassedConsecutively = state.players.allSatisfy { $0.consecutivePasses >= 1 }
        if allPassedConsecutively {
            return true
        }

        return false
    }

    func calculateFinalScores() -> [(player: Player, finalScore: Int, adjustment: Int)] {
        var results: [(player: Player, finalScore: Int, adjustment: Int)] = []
        let playerWhoFinished = state.players.first { $0.rack.isEmpty }

        for player in state.players {
            let rackValue = player.rack.reduce(0) { $0 + $1.score }
            var adjustment = 0

            if let finisher = playerWhoFinished {
                if player.id == finisher.id {
                    for other in state.players where other.id != player.id {
                        adjustment += other.rack.reduce(0) { $0 + $1.score }
                    }
                } else {
                    adjustment = -rackValue
                }
            } else {
                adjustment = -rackValue
            }

            results.append((player: player, finalScore: player.score + adjustment, adjustment: adjustment))
        }

        return results
    }

    private func advanceTurn() {
        state.currentPlayerIndex = (state.currentPlayerIndex + 1) % state.players.count
        if state.currentPlayerIndex == 0 {
            state.turnNumber += 1
        }
    }

    private func hasAdjacentPlacedTile(_ row: Int, _ col: Int, board: [[BoardSquare]], placedTiles: [(Int, Int)]) -> Bool {
        let directions = [(-1, 0), (1, 0), (0, -1), (0, 1)]
        for (dr, dc) in directions {
            let nr = row + dr
            let nc = col + dc
            guard nr >= 0, nr < Constants.boardSize, nc >= 0, nc < Constants.boardSize else { continue }
            if board[nr][nc].tile != nil && !placedTiles.contains(where: { $0 == nr && $1 == nc }) {
                return true
            }
        }
        return false
    }

    private func extractWords(from tiles: [(tile: Tile, row: Int, col: Int)], direction: MoveDirection, board: [[BoardSquare]]) -> [(word: String, positions: [(row: Int, col: Int)])] {
        var words: [(String, [(Int, Int)])] = []

        if direction == .horizontal {
            guard let firstTile = tiles.first else { return words }
            let row = firstTile.row
            var startCol = firstTile.col
            while startCol > 0 && board[row][startCol - 1].tile != nil {
                startCol -= 1
            }
            var positions: [(Int, Int)] = []
            var col = startCol
            var word = ""
            while col < Constants.boardSize {
                if let tile = board[row][col].tile {
                    word += String(tile.letter)
                    positions.append((row, col))
                    col += 1
                } else {
                    break
                }
            }
            if word.count >= 2 {
                words.append((word, positions))
            }
        } else {
            guard let firstTile = tiles.first else { return words }
            let col = firstTile.col
            var startRow = firstTile.row
            while startRow > 0 && board[startRow - 1][col].tile != nil {
                startRow -= 1
            }
            var positions: [(Int, Int)] = []
            var row = startRow
            var word = ""
            while row < Constants.boardSize {
                if let tile = board[row][col].tile {
                    word += String(tile.letter)
                    positions.append((row, col))
                    row += 1
                } else {
                    break
                }
            }
            if word.count >= 2 {
                words.append((word, positions))
            }
        }

        for placedTile in tiles {
            let crossWord = extractCrossWord(at: placedTile.row, col: placedTile.col, direction: direction == .horizontal ? .vertical : .horizontal, board: board)
            if let cross = crossWord {
                words.append(cross)
            }
        }

        return words
    }

    private func extractCrossWord(at row: Int, col: Int, direction: MoveDirection, board: [[BoardSquare]]) -> (word: String, positions: [(row: Int, col: Int)])? {
        var positions: [(Int, Int)] = []
        var word = ""

        if direction == .vertical {
            var startRow = row
            while startRow > 0 && board[startRow - 1][col].tile != nil {
                startRow -= 1
            }
            var r = startRow
            while r < Constants.boardSize {
                if let tile = board[r][col].tile {
                    word += String(tile.letter)
                    positions.append((r, col))
                    r += 1
                } else {
                    break
                }
            }
        } else {
            var startCol = col
            while startCol > 0 && board[row][startCol - 1].tile != nil {
                startCol -= 1
            }
            var c = startCol
            while c < Constants.boardSize {
                if let tile = board[row][c].tile {
                    word += String(tile.letter)
                    positions.append((row, c))
                    c += 1
                } else {
                    break
                }
            }
        }

        if word.count >= 2 {
            return (word, positions)
        }
        return nil
    }

    private func wordString(from positions: [(Int, Int)], board: [[BoardSquare]]) -> String {
        positions.map { (row, col) in
            if let tile = board[row][col].tile {
                return String(tile.letter)
            }
            return ""
        }.joined()
    }
}

struct MoveValidationResult {
    let valid: Bool
    let error: String?
    let words: [(word: String, positions: [(row: Int, col: Int)])]
    let direction: MoveDirection
    let placedTiles: [(tile: Tile, row: Int, col: Int)]

    init(valid: Bool, error: String? = nil, words: [(word: String, positions: [(row: Int, col: Int)])] = [], direction: MoveDirection = .horizontal, placedTiles: [(tile: Tile, row: Int, col: Int)] = []) {
        self.valid = valid
        self.error = error
        self.words = words
        self.direction = direction
        self.placedTiles = placedTiles
    }
}