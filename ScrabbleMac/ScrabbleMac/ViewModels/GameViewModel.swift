import Foundation
import Combine
import SwiftUI

enum GameAction {
    case play
    case exchange([Tile])
    case pass
    case recall
    case shuffle
}

class GameViewModel: ObservableObject {
    @Published var gameState: GameState
    @Published var isAIThinking: Bool = false
    @Published var errorMessage: String?
    @Published var lastMoveDescription: String?
    @Published var showGameOver: Bool = false
    @Published var winners: [(player: Player, finalScore: Int)] = []
    @Published var isValidating: Bool = false
    @Published var serverStatus: ServerStatus = .starting
    @Published var showBingoConfetti: Bool = false
    @Published var bingoScore: Int = 0
    @Published var turnAnalyses: [Int: [AnalyzedMove]] = [:]
    @Published var aiThinkingPlayerIndex: Int? = nil
    @Published var aiPreviousScores: [Int: Int] = [:]
    @Published var lastHumanMoveTurnNumber: Int? = nil

    private let playerNameKey = "nigel_human_player_name"

    @Published var showGameLogPrompt: Bool = false
    @Published var savedReportURL: URL?

    private let pythonClient: PythonEngineClient
    private let previewEngine = GameEngine()
    private let dataManager: DataManager
    private let autosaveManager: AutosaveManager
    private var cancellables = Set<AnyCancellable>()
    private var analysisGroup = DispatchGroup()
    private var gameId = UUID()

    private var analysisLogURL: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            .appendingPathComponent("Nigel", isDirectory: true)
            .appendingPathComponent("analysis", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("\(gameId.uuidString).json")
    }

    init() {
        self.gameState = GameState()
        self.pythonClient = PythonEngineClient()
        self.dataManager = DataManager.shared
        self.autosaveManager = AutosaveManager.shared

        pythonClient.$serverStatus
            .receive(on: DispatchQueue.main)
            .assign(to: &$serverStatus)

        pythonClient.startServer()
        pythonClient.startBunAnalyzer()
    }

    func restartServer() {
        pythonClient.shutdownServer()
        serverStatus = .starting
        pythonClient.startServer()
        pythonClient.startBunAnalyzer()
    }

    deinit {
        pythonClient.shutdownServer()
    }

    func startNewGame(players: [Player]) {
        DebugLogger.shared.clear()
        var state = GameState()
        state.players = players
        state.phase = .playing
        state.currentPlayerIndex = 0
        state.turnNumber = 1
        for index in state.players.indices {
            let drawn = state.bag.draw(count: Constants.rackSize)
            state.players[index].rack = drawn
        }
        gameState = state
        turnAnalyses = [:]
        gameId = UUID()
        cleanupAnalysisLog()
        logBoardSnapshot(label: "game_start")
        lastMoveDescription = nil
        errorMessage = nil
        
        // Save human player name for persistence
        if let humanPlayer = players.first(where: { $0.isHuman }) {
            UserDefaults.standard.set(humanPlayer.name, forKey: playerNameKey)
        }
        
        DebugLogger.shared.log(turnNumber: 1, playerName: players.first?.name ?? "Player", category: "STATE", message: "New game started with \(players.count) players", data: [
            "players": players.map { "\($0.name) (\($0.isHuman ? "Human" : "AI:\($0.difficulty?.displayName ?? "?"))")" },
            "bag_remaining": state.bag.count
        ])
        saveGame()
    }

    func getSavedPlayerName() -> String {
        return UserDefaults.standard.string(forKey: playerNameKey) ?? "You"
    }

    func attemptPlay(placedTiles: [(tile: Tile, row: Int, col: Int)], boardViewModel: BoardViewModel) {
        guard !placedTiles.isEmpty else {
            errorMessage = "Place at least one tile on the board"
            return
        }
        guard !isValidating else { return }
        isValidating = true
        errorMessage = nil

        let playerName = gameState.players[gameState.currentPlayerIndex].name
        let turnNum = gameState.turnNumber
        let tilesDescription = placedTiles.map { "\($0.tile.letter)@(\($0.row),\($0.col))" }.joined(separator: " ")

        DebugLogger.shared.log(turnNumber: turnNum, playerName: playerName, category: "PLAY", message: "Attempting to play: \(tilesDescription)")

        let validation = previewEngine.validatePlacement(of: placedTiles, board: gameState.board)
        guard validation.valid else {
            isValidating = false
            errorMessage = validation.error ?? "Invalid placement"
            DebugLogger.shared.log(turnNumber: turnNum, playerName: playerName, category: "VALIDATE", message: "Local validation FAILED: \(validation.error ?? "Unknown")")
            boardViewModel.recallAllPlaced(gameState: &gameState)
            return
        }

        let words = validation.words.map { wordString(from: $0.positions, board: gameState.board) }
        let placed = validation.placedTiles

        DebugLogger.shared.log(turnNumber: turnNum, playerName: playerName, category: "VALIDATE", message: "Local validation PASSED: words=\(words.joined(separator: ", ")), direction=\(validation.direction == .horizontal ? "H" : "V")")

        let mainWord = words.first ?? ""
        // Use the start position of the FULL word (including existing tiles),
        // not just the first newly-placed tile. Python's validate_move expects
        // the word to start at its natural position on the board.
        let wordPositions = validation.words.first?.positions ?? placed.map { ($0.row, $0.col) }
        let startRow = wordPositions.map(\.row).min() ?? 0
        let startCol = wordPositions.map(\.col).min() ?? 0
        // Determine actual direction from the word positions, not just from placement.
        // For single-tile placements, the placement direction defaults to horizontal,
        // but the actual word may be vertical if only vertical neighbors exist.
        let isHorizontal: Bool
        if wordPositions.count >= 2 {
            let uniqueRows = Set(wordPositions.map(\.row))
            isHorizontal = uniqueRows.count == 1
        } else {
            isHorizontal = validation.direction == .horizontal
        }

        var boardForPython = gameState.board
        for tileInfo in placed {
            boardForPython[tileInfo.row][tileInfo.col].tile = nil
        }

        DebugLogger.shared.log(turnNumber: turnNum, playerName: playerName, category: "VALIDATE", message: "Sending to Python: word=\"\(mainWord)\" row=\(startRow) col=\(startCol) \(isHorizontal ? "H" : "V")", data: [
            "word": mainWord,
            "row": startRow,
            "col": startCol,
            "horizontal": isHorizontal
        ])

        Task { @MainActor [weak self] in
            guard let self else { return }
            let result = await self.pythonClient.validateMove(
                board: boardForPython,
                word: mainWord,
                row: startRow,
                col: startCol,
                horizontal: isHorizontal
            )
            self.isValidating = false
            if result.valid {
                let score = result.score
                let isBingo = placed.count == Constants.rackSize
                let moveTiles = placed.map { PlacedTile(tile: $0.tile, row: $0.row, col: $0.col) }
                let move = Move(tiles: moveTiles, direction: isHorizontal ? .horizontal : .vertical, score: score, wordsFormed: words, isBingo: isBingo)
                DebugLogger.shared.log(turnNumber: self.gameState.turnNumber, playerName: playerName, category: "VALIDATE", message: "Python validation PASSED: score=\(score)", data: [
                    "score": score,
                    "explanation": result.explanation.joined(separator: "; ")
                ])
                self.commitMove(move: move)
                boardViewModel.commitPlacedTiles()
            } else {
                self.errorMessage = result.message
                DebugLogger.shared.log(turnNumber: self.gameState.turnNumber, playerName: playerName, category: "VALIDATE", message: "Python validation FAILED: \(result.message)")
                boardViewModel.recallAllPlaced(gameState: &self.gameState)
            }
        }
    }

    func exchange(tiles: [Tile]) {
        guard gameState.bag.count >= tiles.count else {
            errorMessage = "Not enough tiles in bag to exchange"
            return
        }
        let playerIndex = gameState.currentPlayerIndex
        let playerName = gameState.players[playerIndex].name
        let tileLetters = tiles.map { String($0.letter) }.joined()

        DebugLogger.shared.log(turnNumber: gameState.turnNumber, playerName: playerName, category: "EXCHANGE", message: "Exchanging \(tiles.count) tiles: \(tileLetters)")

        for tile in tiles {
            if let idx = gameState.players[playerIndex].rack.firstIndex(where: { $0.id == tile.id }) {
                gameState.players[playerIndex].rack.remove(at: idx)
            }
        }
        let drawn = gameState.bag.draw(count: tiles.count)
        gameState.players[playerIndex].rack.append(contentsOf: drawn)
        gameState.bag.returnTiles(tiles)

        DebugLogger.shared.log(turnNumber: gameState.turnNumber, playerName: playerName, category: "EXCHANGE", message: "Drew \(drawn.count) tiles from bag", data: [
            "drawn": drawn.map { String($0.letter) }.joined(),
            "bag_remaining": gameState.bag.count
        ])

        gameState.players[playerIndex].consecutivePasses = 0
        gameState.moveHistory.append(GameState.RecordedMove(
            playerIndex: playerIndex,
            action: .exchange(tileCount: tiles.count),
            scoreGained: 0,
            turnNumber: gameState.turnNumber
        ))

        lastMoveDescription = "\(playerName) exchanged \(tiles.count) tile(s)"
        errorMessage = nil
        advanceTurn()
        saveGame()
        handleAITurn()
    }

    func pass() {
        let playerIndex = gameState.currentPlayerIndex
        let playerName = gameState.players[playerIndex].name
        gameState.players[playerIndex].consecutivePasses += 1

        DebugLogger.shared.log(turnNumber: gameState.turnNumber, playerName: playerName, category: "PASS", message: "\(playerName) passed (consecutive: \(gameState.players[playerIndex].consecutivePasses))")

        gameState.moveHistory.append(GameState.RecordedMove(
            playerIndex: playerIndex,
            action: .pass,
            scoreGained: 0,
            turnNumber: gameState.turnNumber
        ))

        lastMoveDescription = "\(playerName) passed"
        errorMessage = nil
        advanceTurn()
        saveGame()
        if checkGameOver() {
            finishGame()
            return
        }
        handleAITurn()
    }

    func forfeit() {
        let playerName = gameState.players[gameState.currentPlayerIndex].name
        gameState.phase = .gameOver

        DebugLogger.shared.log(turnNumber: gameState.turnNumber, playerName: playerName, category: "FORFEIT", message: "\(playerName) forfeited the game")

        let endReason = "\(playerName) forfeited"
        let group = analysisGroup
        DispatchQueue.global(qos: .default).async { [weak self] in
            _ = group.wait(timeout: .now() + 5.0)
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.cleanupAnalysisLog()
                let reportURL = GameReportGenerator.saveReport(gameState: self.gameState, gameEndReason: endReason, turnAnalyses: self.turnAnalyses)
                self.savedReportURL = reportURL
                self.showGameLogPrompt = true
            }
        }

        let results = calculateFinalScores()
        winners = results.map { (player: $0.player, finalScore: $0.finalScore) }
            .sorted { $0.finalScore > $1.finalScore }
        showGameOver = true
        saveGame()
    }

    func shuffleRack() {
        gameState.players[gameState.currentPlayerIndex].rack.shuffle()
    }

    // MARK: - Private

    private func commitMove(move: Move, boardSnapshot: [[String?]]? = nil, rackSnapshot: [String]? = nil) {
        let playerIndex = gameState.currentPlayerIndex
        let playerName = gameState.players[playerIndex].name

        // Capture board + rack for analysis BEFORE any modifications
        let boardForAnalysis = gameState.board.map { $0.map { $0.tile.map { String($0.letter) } } }
        let rackForAnalysis = gameState.players[playerIndex].rack.map { String($0.letter) } + move.tiles.map { String($0.tile.letter) }

        for placed in move.tiles {
            if gameState.board[placed.row][placed.col].tile == nil {
                gameState.board[placed.row][placed.col].tile = placed.tile
            }
            if let idx = gameState.players[playerIndex].rack.firstIndex(where: { $0.id == placed.tile.id }) {
                gameState.players[playerIndex].rack.remove(at: idx)
            }
        }

        gameState.players[playerIndex].score += move.score
        gameState.players[playerIndex].consecutivePasses = 0

        let tilesUsed = move.tileCount
        let tilesToDraw = min(tilesUsed, gameState.bag.count)
        let drawn = gameState.bag.draw(count: tilesToDraw)
        gameState.players[playerIndex].rack.append(contentsOf: drawn)

        // Safety guard: ensure no player exceeds their rack capacity
        if gameState.players[playerIndex].rack.count > Constants.rackSize {
            let excess = gameState.players[playerIndex].rack.count - Constants.rackSize
            DebugLogger.shared.log(turnNumber: gameState.turnNumber, playerName: playerName, category: "ERROR", message: "Rack exceeded \(Constants.rackSize) tiles — \(excess) excess returned to bag")
            let removed = Array(gameState.players[playerIndex].rack.suffix(excess))
            gameState.players[playerIndex].rack.removeLast(excess)
            gameState.bag.returnTiles(removed)
        }

        if !drawn.isEmpty {
            DebugLogger.shared.log(turnNumber: gameState.turnNumber, playerName: playerName, category: "DRAW", message: "Drew \(drawn.count) tiles from bag", data: [
                "drawn": drawn.map { String($0.letter) }.joined(),
                "bag_remaining": gameState.bag.count
            ])
        }

        // Store board snapshot for interactive report
        gameState.boardSnapshots.append(gameState.board.map { $0.map { BoardSquare(row: $0.row, col: $0.col, bonus: $0.bonus, tile: $0.tile) } })

        gameState.moveHistory.append(GameState.RecordedMove(
            playerIndex: playerIndex,
            action: .play(word: move.wordsFormed.joined(separator: ", "), score: move.score),
            scoreGained: move.score,
            turnNumber: gameState.turnNumber
        ))
        
        // Track last human move for move log highlighting
        if gameState.players[playerIndex].isHuman {
            lastHumanMoveTurnNumber = gameState.turnNumber
        }

        DebugLogger.shared.log(turnNumber: gameState.turnNumber, playerName: playerName, category: "COMMIT", message: "\(playerName) committed \(move.wordsFormed.joined(separator: ", ")) for \(move.score) pts", data: [
            "words": move.wordsFormed.joined(separator: ", "),
            "score": move.score,
            "tiles_used": tilesUsed,
            "tiles_drawn": drawn.count,
            "player_score": gameState.players[playerIndex].score,
            "bag_remaining": gameState.bag.count
        ])

        if move.isBingo {
            showBingoConfetti = true
            bingoScore = move.score
            DebugLogger.shared.log(turnNumber: gameState.turnNumber, playerName: playerName, category: "BINGO", message: "\(playerName) scored a BINGO! +\(move.score) pts")
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) { [weak self] in
                self?.showBingoConfetti = false
            }
        }

        // Fire background analysis for ALL moves (detached so network request doesn't block main actor)
        let turnNum = gameState.turnNumber
        let client = pythonClient
        let tilesDescription = move.tiles.map { "\($0.tile.letter)@(\($0.row),\($0.col))" }.joined(separator: " ")
        print("[Analysis] T\(turnNum) \(playerName): \(tilesDescription)")
        analysisGroup.enter()
        Task.detached(priority: .background) { [weak self] in
            let moves = await client.analyzeMove(board: boardForAnalysis, rack: rackForAnalysis)
            let vm = self
            await MainActor.run {
                vm?.turnAnalyses[turnNum] = moves
                vm?.saveAnalysisToDisk(turn: turnNum, moves: moves)
                vm?.analysisGroup.leave()
            }
        }

        lastMoveDescription = formatMoveDescription(move: move, playerName: playerName)
        errorMessage = nil

        if checkGameOver() {
            finishGame()
            return
        }

        advanceTurn()
        saveGame()
        logBoardSnapshot(label: "after_commit_turn_\(gameState.turnNumber)")
        handleAITurn()
    }

    private func advanceTurn() {
        gameState.currentPlayerIndex = (gameState.currentPlayerIndex + 1) % gameState.players.count
        if gameState.currentPlayerIndex == 0 {
            gameState.turnNumber += 1
        }
    }

    private func handleAITurn() {
        guard gameState.currentPlayer.isComputer else { return }
        guard let difficulty = gameState.currentPlayer.difficulty else { return }

        // Set thinking indicator for this AI player
        aiThinkingPlayerIndex = gameState.currentPlayerIndex

        // Luxe feel: Fixed 6-second think time regardless of difficulty
        DispatchQueue.main.asyncAfter(deadline: .now() + 6.0) { [weak self] in
            guard let self else { return }
            Task { @MainActor in
                // Brief pause before placing tiles
                try? await Task.sleep(nanoseconds: UInt64(0.5 * 1_000_000_000))
                // Clear thinking indicator before animation starts
                self.aiThinkingPlayerIndex = nil
                await self.performAIMove(difficulty: difficulty)
            }
        }
    }

    private func performAIMove(difficulty: Difficulty) async {
        let currentPlayer = gameState.players[gameState.currentPlayerIndex]
        let turnNum = gameState.turnNumber
        let playerIndex = gameState.currentPlayerIndex
        
        aiPreviousScores[playerIndex] = currentPlayer.score
        
        // Endgame detection: reduce difficulty when bag is empty or low on tiles
        // This prevents AI from passing when it has valid but low-scoring moves
        let isEndgame = gameState.bag.count <= 6 || currentPlayer.rack.count <= 3
        let effectiveDifficulty: Difficulty
        if isEndgame && difficulty != .beginner {
            // Downgrade difficulty by one level at endgame
            switch difficulty {
            case .expert: effectiveDifficulty = .intermediate
            case .intermediate: effectiveDifficulty = .beginner
            case .beginner: effectiveDifficulty = .beginner
            }
            DebugLogger.shared.log(turnNumber: turnNum, playerName: currentPlayer.name, category: "AI", message: "Endgame detected — reducing difficulty from \(difficulty.displayName) to \(effectiveDifficulty.displayName)")
        } else {
            effectiveDifficulty = difficulty
        }

        DebugLogger.shared.log(turnNumber: turnNum, playerName: currentPlayer.name, category: "AI", message: "Requesting AI move for \(currentPlayer.name) (\(effectiveDifficulty.displayName))\(isEndgame ? " [ENDGAME]" : "")")

        let result = await pythonClient.getAIMove(
            board: gameState.board,
            rack: currentPlayer.rack,
            difficulty: effectiveDifficulty
        )

        guard result.found else {
            DebugLogger.shared.log(turnNumber: turnNum, playerName: currentPlayer.name, category: "AI", message: "AI found no valid moves at \(effectiveDifficulty.displayName) difficulty — passing (rack: \(currentPlayer.rack.map { String($0.letter) }.joined()))")
            pass()
            return
        }

        DebugLogger.shared.log(turnNumber: turnNum, playerName: currentPlayer.name, category: "AI", message: "AI chose: \(result.word) at (\(result.row),\(result.col)) \(result.horizontal ? "H" : "V") score=\(result.score)")

        // Phase 1: Compute all tile placements
        var placements: [(tile: Tile, row: Int, col: Int)] = []
        let chars = Array(result.word)
        for (i, char) in chars.enumerated() {
            let r = result.horizontal ? result.row : result.row + i
            let c = result.horizontal ? result.col + i : result.col

            if gameState.board[r][c].tile != nil { continue }

            let rack = gameState.players[gameState.currentPlayerIndex].rack
            guard let tileIndex = rack.firstIndex(where: { $0.letter == char }) else {
                DebugLogger.shared.log(turnNumber: turnNum, playerName: currentPlayer.name, category: "ERROR", message: "AI rack missing letter '\(char)' for word '\(result.word)'")
                pass()
                return
            }

            placements.append((tile: rack[tileIndex], row: r, col: c))
        }

        guard !placements.isEmpty else {
            pass()
            return
        }

        // Phase 2: Staggered tile placement animation (luxe feel: slower, more deliberate)
        let delayPerTile: Double = 0.4  // Slower placement for luxe feel
        for (index, placement) in placements.enumerated() {
            await MainActor.run {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                    gameState.board[placement.row][placement.col].tile = placement.tile
                    if let idx = gameState.players[gameState.currentPlayerIndex].rack.firstIndex(where: { $0.id == placement.tile.id }) {
                        gameState.players[gameState.currentPlayerIndex].rack.remove(at: idx)
                    }
                }
            }
            if index < placements.count - 1 {
                try? await Task.sleep(nanoseconds: UInt64(delayPerTile * 1_000_000_000))
            }
        }

        let capturedPlacements = placements
        await MainActor.run {
            // Phase 3: Commit the move
            let placedTiles = capturedPlacements.map { PlacedTile(tile: $0.tile, row: $0.row, col: $0.col) }
            let isBingo = placedTiles.count == Constants.rackSize
            let move = Move(
                tiles: placedTiles,
                direction: result.horizontal ? .horizontal : .vertical,
                score: result.score,
                wordsFormed: [result.word],
                isBingo: isBingo
            )
            commitMove(move: move)
        }
    }

    private func finishGame() {
        gameState.phase = .gameOver
        let results = calculateFinalScores()
        winners = results.map { (player: $0.player, finalScore: $0.finalScore) }
            .sorted { $0.finalScore > $1.finalScore }
        showGameOver = true

        // Log analysis data to debug logger for persistence in reports
        for (turn, moves) in turnAnalyses {
            if let record = gameState.moveHistory.first(where: { $0.turnNumber == turn && $0.playerIndex < gameState.players.count }), case .play(let word, let playerScore) = record.action {
                let bestScore = moves.last?.score ?? 0
                let rank = bestScore > 0 ? (moves.firstIndex(where: { $0.score >= playerScore }).map { $0 + 1 } ?? moves.count) : moves.count
                let pct = bestScore > 0 ? min(100, Int((Double(playerScore) / Double(bestScore)) * 100)) : 0
                let pName = record.playerIndex < gameState.players.count ? gameState.players[record.playerIndex].name : "?"
                DebugLogger.shared.log(turnNumber: turn, playerName: pName, category: "ANALYSIS", message: "Turn \(turn) analysis", data: [
                    "word": word, "score": playerScore, "bestWord": moves.last?.word ?? "—", "bestScore": bestScore,
                    "rank": rank, "totalMoves": moves.count, "effectiveness": pct
                ])
            }
        }

        let endReason = winners.first.map { "\($0.player.name) wins with \($0.finalScore) points" } ?? "Game Over"
        // Wait for analysis tasks with a timeout, then generate the report
        let group = analysisGroup
        DispatchQueue.global(qos: .default).async { [weak self] in
            _ = group.wait(timeout: .now() + 5.0)
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.cleanupAnalysisLog()
                let reportURL = GameReportGenerator.saveReport(gameState: self.gameState, gameEndReason: endReason, turnAnalyses: self.turnAnalyses)
                self.savedReportURL = reportURL
                self.showGameLogPrompt = true
                if reportURL != nil {
                    DebugLogger.shared.log(turnNumber: self.gameState.turnNumber, playerName: "System", category: "REPORT", message: "Game report written")
                }
                // Save per-play analysis to a separate text file for verification
                self.saveAnalysisTextFile(endReason: endReason)
            }
        }
    }

    func saveGameLog() {
        guard let url = savedReportURL else { return }
        print("📄 Game report saved: \(url.path)")
        savedReportURL = nil
        showGameLogPrompt = false
    }

    func dismissGameLogPrompt() {
        savedReportURL = nil
        showGameLogPrompt = false
    }

    private func saveAnalysisTextFile(endReason: String) {
        guard !turnAnalyses.isEmpty else { return }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        let timestamp = formatter.string(from: Date())

        let docDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let reportsDir = docDir.appendingPathComponent("Nigel Reports", isDirectory: true)
        try? FileManager.default.createDirectory(at: reportsDir, withIntermediateDirectories: true)
        let fileURL = reportsDir.appendingPathComponent("analysis_\(timestamp).txt")

        var text = "--- Game Analysis ---\n"
        text += "Result: \(endReason)\n\n"

        for (turn, moves) in turnAnalyses.sorted(by: { $0.key < $1.key }) {
            guard let record = gameState.moveHistory.first(where: { $0.turnNumber == turn && $0.playerIndex < gameState.players.count }),
                  case .play(let word, let playerScore) = record.action else { continue }
            let pName = record.playerIndex < gameState.players.count ? gameState.players[record.playerIndex].name : "?"
            let bestScore = moves.last?.score ?? 0
            let rank = bestScore > 0 ? (moves.firstIndex(where: { $0.score >= playerScore }).map { $0 + 1 } ?? moves.count) : moves.count
            let pct = bestScore > 0 ? min(100, Int((Double(playerScore) / Double(bestScore)) * 100)) : 0
            let bestWord = moves.last?.word ?? "—"
            let runnerUp = moves.count >= 2 ? moves[moves.count - 2] : nil

            text += "Turn \(turn) (\(pName)): played \(word) for \(playerScore) pts\n"
            text += "  Best: \(bestWord) \(bestScore)pts\n"
            if let ru = runnerUp {
                text += "  2nd best: \(ru.word) \(ru.score)pts\n"
            }
            text += "  Rank: #\(rank) of \(moves.count) | \(pct)% effective\n\n"
        }

        do {
            try text.write(to: fileURL, atomically: true, encoding: .utf8)
            print("📄 Analysis text saved to: \(fileURL.path)")
        } catch {
            print("⚠️ Could not save analysis text: \(error)")
        }
    }

    // MARK: - Persistent Analysis Log

    private func saveAnalysisToDisk(turn: Int, moves: [AnalyzedMove]) {
        let url = analysisLogURL
        var allData: [String: [[String: Any]]] = [:]
        if let existing = try? Data(contentsOf: url),
           let decoded = try? JSONSerialization.jsonObject(with: existing) as? [String: [[String: Any]]] {
            allData = decoded
        }
        allData["\(turn)"] = moves.map { ["word": $0.word, "score": $0.score] }

        if let data = try? JSONSerialization.data(withJSONObject: allData, options: []) {
            try? data.write(to: url)
        }
    }

    private func loadAnalysisFromDisk() -> [Int: [AnalyzedMove]] {
        let url = analysisLogURL
        guard let data = try? Data(contentsOf: url),
              let decoded = try? JSONSerialization.jsonObject(with: data) as? [String: [[String: Any]]] else {
            return [:]
        }
        var result: [Int: [AnalyzedMove]] = [:]
        for (key, moves) in decoded {
            if let turn = Int(key) {
                result[turn] = moves.map {
                    AnalyzedMove(word: $0["word"] as? String ?? "", score: $0["score"] as? Int ?? 0)
                }
            }
        }
        return result
    }

    private func cleanupAnalysisLog() {
        try? FileManager.default.removeItem(at: analysisLogURL)
    }

    private func checkGameOver() -> Bool {
        for player in gameState.players {
            if player.rack.isEmpty && gameState.bag.isEmpty {
                return true
            }
        }

        let allPassedConsecutively = gameState.players.allSatisfy { $0.consecutivePasses >= 1 }
        if allPassedConsecutively {
            return true
        }

        return false
    }

    private func calculateFinalScores() -> [(player: Player, finalScore: Int, adjustment: Int)] {
        var results: [(player: Player, finalScore: Int, adjustment: Int)] = []
        let playerWhoFinished = gameState.players.first { $0.rack.isEmpty }

        for player in gameState.players {
            let rackValue = player.rack.reduce(0) { $0 + $1.score }
            var adjustment = 0

            if let finisher = playerWhoFinished {
                if player.id == finisher.id {
                    for other in gameState.players where other.id != player.id {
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

    private func formatMoveDescription(move: Move, playerName: String) -> String {
        if move.isBingo {
            return "\(playerName) played a BINGO! \(move.wordsFormed.joined(separator: ", ")) for \(move.score) points (+50 bonus)"
        }
        return "\(playerName) played \(move.wordsFormed.joined(separator: ", ")) for \(move.score) points"
    }

    private func wordString(from positions: [(row: Int, col: Int)], board: [[BoardSquare]]) -> String {
        positions.map { (row, col) in
            if let tile = board[row][col].tile {
                return String(tile.letter)
            }
            return ""
        }.joined()
    }

    private func logBoardSnapshot(label: String) {
        var rows: [String] = []
        for row in gameState.board {
            let rowStr = row.map { sq in sq.tile.map { String($0.letter) } ?? "." }.joined()
            rows.append(rowStr)
        }
        let grid = rows.joined(separator: "\n")
        DebugLogger.shared.log(turnNumber: gameState.turnNumber, playerName: gameState.currentPlayer.name, category: "STATE", message: "\(label)\n\(grid)")
    }

    private func saveGame() {
        if gameState.phase == .playing {
            try? AutosaveManager.shared.saveGame(gameState)
        } else if gameState.phase == .gameOver {
            try? AutosaveManager.shared.deleteSavedGame()
        }
    }

    func loadSavedGame() -> Bool {
        if let saved = try? AutosaveManager.shared.loadGame() {
            gameState = saved
            if gameState.currentPlayer.isComputer {
                handleAITurn()
            }
            return true
        }
        return false
    }
}
