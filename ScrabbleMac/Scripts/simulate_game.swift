#!/usr/bin/env swift
import Foundation

// ============================================================
// SIMULATION TEST HARNESS
// Directly tests GameEngine, WordValidator, and AI move-finding
// ============================================================

// MARK: - Inline copies of essential types (no SwiftUI dependency)

enum Constants {
    static let boardSize = 15
    static let rackSize = 7
    static let bingoBonus = 50
    static let startingSquare = (row: 7, col: 7)
    static let tileDistribution: [Character: (count: Int, score: Int)] = [
        "A": (9, 1),  "B": (2, 3),  "C": (2, 3),  "D": (4, 2),
        "E": (12, 1), "F": (2, 4),  "G": (3, 2),  "H": (2, 4),
        "I": (9, 1),  "J": (1, 8),  "K": (1, 5),  "L": (4, 1),
        "M": (2, 3),  "N": (6, 1),  "O": (8, 1),  "P": (2, 3),
        "Q": (1, 10), "R": (6, 1),  "S": (4, 1),  "T": (6, 1),
        "U": (4, 1),  "V": (2, 4),  "W": (2, 4),  "X": (1, 8),
        "Y": (2, 4),  "Z": (1, 10)
    ]

    static func bonusTypeFor(row: Int, col: Int) -> String {
        if row == 7 && col == 7 { return "center" }
        let tw: Set<String> = ["0,0","0,7","0,14","7,0","7,14","14,0","14,7","14,14"]
        if tw.contains("\(row),\(col)") { return "tw" }
        let dw: Set<String> = ["1,1","2,2","3,3","4,4","10,10","11,11","12,12","13,13","1,13","2,12","3,11","4,10","10,4","11,3","12,2","13,1"]
        if dw.contains("\(row),\(col)") { return "dw" }
        let tl: Set<String> = ["1,5","1,9","5,1","5,5","5,9","5,13","9,1","9,5","9,9","9,13","13,5","13,9"]
        if tl.contains("\(row),\(col)") { return "tl" }
        let dl: Set<String> = ["0,3","0,11","2,6","2,8","3,0","3,7","3,14","6,2","6,6","6,8","6,12","7,3","7,11","8,2","8,6","8,8","8,12","11,0","11,7","11,14","12,6","12,8","14,3","14,11"]
        if dl.contains("\(row),\(col)") { return "dl" }
        return "normal"
    }
}

struct Tile: Identifiable, Equatable, Hashable {
    let id: UUID
    let letter: Character
    let score: Int
    var isBlank: Bool { false }
    init(letter: Character, id: UUID = UUID()) {
        self.id = id
        self.letter = letter
        self.score = Constants.tileDistribution[letter]?.score ?? 0
    }
    static func == (lhs: Tile, rhs: Tile) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

enum BonusType: String, CaseIterable {
    case normal, doubleLetter, doubleWord, tripleLetter, tripleWord, center
}

struct BoardSquare: Identifiable {
    let id = UUID()
    let row: Int
    let col: Int
    let bonus: BonusType
    var tile: Tile?
    var isEmpty: Bool { tile == nil }
}

enum MoveDirection: String, CaseIterable {
    case horizontal, vertical
}

struct PlacedTile: Equatable {
    let tile: Tile
    let row: Int
    let col: Int
}

struct Move: Equatable {
    let tiles: [PlacedTile]
    let direction: MoveDirection
    let score: Int
    let wordsFormed: [String]
    let isBingo: Bool
    var tileCount: Int { tiles.count }
}

enum Difficulty: Int, CaseIterable, Identifiable {
    case novice=1, casual=2, intermediate=3, advanced=4, expert=5
    var id: Int { rawValue }
    var displayName: String { "\(self)" }
}

struct Player: Identifiable {
    let id: UUID
    var name: String
    let type: PlayerType
    let difficulty: Difficulty?
    var score: Int
    var rack: [Tile]
    var consecutivePasses: Int
    init(name: String, type: PlayerType, difficulty: Difficulty? = nil) {
        self.id = UUID()
        self.name = name
        self.type = type
        self.difficulty = difficulty
        self.score = 0
        self.rack = []
        self.consecutivePasses = 0
    }
    var isHuman: Bool { type == .human }
    var isComputer: Bool { type == .computer }
}

enum PlayerType: String {
    case human, computer
}

struct MoveValidationResult {
    let valid: Bool
    let error: String?
    let words: [(word: String, positions: [(row: Int, col: Int)])]
    let direction: MoveDirection
    let placedTiles: [(tile: Tile, row: Int, col: Int)]
}

// MARK: - Board creation

func createStandardBoard() -> [[BoardSquare]] {
    var board: [[BoardSquare]] = []
    for row in 0..<15 {
        var rowSquares: [BoardSquare] = []
        for col in 0..<15 {
            let bonusStr = Constants.bonusTypeFor(row: row, col: col)
            let bonus: BonusType
            switch bonusStr {
            case "tw": bonus = .tripleWord
            case "dw": bonus = .doubleWord
            case "tl": bonus = .tripleLetter
            case "dl": bonus = .doubleLetter
            case "center": bonus = .center
            default: bonus = .normal
            }
            rowSquares.append(BoardSquare(row: row, col: col, bonus: bonus))
        }
        board.append(rowSquares)
    }
    return board
}

// MARK: - Word Validator (inline)

class WordValidator {
    private var wordSet: Set<String> = []
    private var isLoaded = false

    func loadWordsSynchronously(from filename: String = "CSW21_words") throws {
        let possiblePaths = [
            "/Volumes/SKEPTA/Swift UI Scrabble Game/ScrabbleMac/ScrabbleMac/Data/\(filename).txt",
            "/Volumes/SKEPTA/Swift UI Scrabble Game/ScrabbleMac/build/Nigel.app/Contents/Resources/Data/\(filename).txt",
        ]
        for path in possiblePaths {
            if FileManager.default.fileExists(atPath: path) {
                let text = try String(contentsOfFile: path, encoding: .utf8)
                wordSet = Set(text.components(separatedBy: .newlines).map { $0.uppercased().trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty && $0.allSatisfy { $0.isLetter } })
                isLoaded = true
                print("Loaded \(wordSet.count) words from \(path)")
                return
            }
        }
        // Fallback: try Bundle
        if let url = Bundle.main.url(forResource: filename, withExtension: "txt") {
            let text = try String(contentsOf: url, encoding: .utf8)
            wordSet = Set(text.components(separatedBy: .newlines).map { $0.uppercased().trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty && $0.allSatisfy { $0.isLetter } })
            isLoaded = true
            print("Loaded \(wordSet.count) words from bundle")
            return
        }
        throw NSError(domain: "WordValidator", code: 1, userInfo: [NSLocalizedDescriptionKey: "Dictionary file not found"])
    }

    func isValidWord(_ word: String) -> Bool {
        guard isLoaded else { return true }
        return wordSet.contains(word.uppercased())
    }

    func validateWords(_ words: [String]) -> (valid: Bool, invalidWords: [String]) {
        let invalid = words.filter { !isValidWord($0) }
        return (invalid.isEmpty, invalid)
    }
}

// MARK: - Game Engine (inline)

class GameEngine {
    var state: GameState

    struct GameState {
        var board: [[BoardSquare]]
        var players: [Player]
        var currentPlayerIndex: Int
        var bag: [Tile]
        var moveHistory: [(playerIndex: Int, action: String, scoreGained: Int, turnNumber: Int)]
        var phase: String
        var turnNumber: Int

        var isFirstMove: Bool {
            board[7][7].tile == nil
        }

        var currentPlayer: Player {
            get { players[currentPlayerIndex] }
            set { players[currentPlayerIndex] = newValue }
        }
    }

    init() {
        self.state = GameState(board: createStandardBoard(), players: [], currentPlayerIndex: 0, bag: [], moveHistory: [], phase: "setup", turnNumber: 0)
    }

    func newGame(players: [Player]) -> GameState {
        var state = GameState(board: createStandardBoard(), players: players, currentPlayerIndex: 0, bag: [], moveHistory: [], phase: "playing", turnNumber: 1)
        var allTiles: [Tile] = []
        for (letter, info) in Constants.tileDistribution {
            for _ in 0..<info.count {
                allTiles.append(Tile(letter: letter))
            }
        }
        state.bag = allTiles.shuffled()
        for i in state.players.indices {
            let drawCount = min(7, state.bag.count)
            let drawn = Array(state.bag.prefix(drawCount))
            state.bag.removeFirst(drawCount)
            state.players[i].rack = drawn
        }
        self.state = state
        return state
    }

    func validatePlacement(of tiles: [(tile: Tile, row: Int, col: Int)], board: [[BoardSquare]]) -> MoveValidationResult {
        guard !tiles.isEmpty else {
            return MoveValidationResult(valid: false, error: "No tiles placed", words: [], direction: .horizontal, placedTiles: [])
        }

        // Determine if this is the first move by checking if board has tiles other than the newly placed ones
        let placedPositions = Set(tiles.map { "\($0.row),\($0.col)" })
        let hasExistingTiles = board.enumerated().contains { (r, row) in
            row.enumerated().contains { (c, sq) in
                sq.tile != nil && !placedPositions.contains("\(r),\(c)")
            }
        }

        if !hasExistingTiles {
            let coversCenter = tiles.contains { $0.row == 7 && $0.col == 7 }
            if !coversCenter {
                return MoveValidationResult(valid: false, error: "First move must cover the center square", words: [], direction: .horizontal, placedTiles: [])
            }
        } else {
            let touchesExisting = tiles.contains { placedTile in
                hasAdjacentPlacedTile(placedTile.row, placedTile.col, board: board, placedTiles: tiles.map { ($0.row, $0.col) })
            }
            if !touchesExisting {
                return MoveValidationResult(valid: false, error: "Tiles must connect to existing words", words: [], direction: .horizontal, placedTiles: [])
            }
        }

        let rows = Set(tiles.map(\.row))
        let cols = Set(tiles.map(\.col))
        var direction: MoveDirection
        if tiles.count == 1 { direction = .horizontal }
        else if rows.count == 1 { direction = .horizontal }
        else if cols.count == 1 { direction = .vertical }
        else { return MoveValidationResult(valid: false, error: "Tiles must be in a single row or column", words: [], direction: .horizontal, placedTiles: []) }

        let sorted = direction == .horizontal ? tiles.sorted { $0.col < $1.col } : tiles.sorted { $0.row < $1.row }

        if direction == .horizontal {
            for i in 0..<(sorted.count - 1) {
                var col = sorted[i].col + 1
                while col < sorted[i + 1].col {
                    if board[sorted[i].row][col].tile == nil {
                        return MoveValidationResult(valid: false, error: "Gaps not allowed", words: [], direction: .horizontal, placedTiles: [])
                    }
                    col += 1
                }
            }
        } else {
            for i in 0..<(sorted.count - 1) {
                var row = sorted[i].row + 1
                while row < sorted[i + 1].row {
                    if board[row][sorted[i].col].tile == nil {
                        return MoveValidationResult(valid: false, error: "Gaps not allowed", words: [], direction: .vertical, placedTiles: [])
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
                        let (letterMult, wordMult) = bonusMultiplier(for: square.bonus)
                        wordMultiplier *= wordMult
                        wordScore += tile.score * letterMult
                    } else {
                        wordScore += tile.score
                    }
                }
            }
            wordScore *= wordMultiplier
            totalScore += wordScore
            let wordStr = positions.map { (r, c) in
                if let t = board[r][c].tile { return String(t.letter) }
                return "?"
            }.joined()
            scoredWords.append((wordStr, wordScore))
        }

        let isBingo = tiles.count == 7
        if isBingo { totalScore += 50 }
        return (totalScore, isBingo, scoredWords)
    }

    func bonusMultiplier(for bonus: BonusType) -> (letter: Int, word: Int) {
        switch bonus {
        case .normal: return (1, 1)
        case .doubleLetter: return (2, 1)
        case .doubleWord: return (1, 2)
        case .tripleLetter: return (3, 1)
        case .tripleWord: return (1, 3)
        case .center: return (1, 2)
        }
    }

    func commitMove(_ move: Move, into state: inout GameState) {
        let playerIndex = state.currentPlayerIndex
        state.players[playerIndex].score += move.score
        state.players[playerIndex].consecutivePasses = 0
        let tilesToDraw = min(move.tileCount, state.bag.count)
        let drawn = Array(state.bag.prefix(tilesToDraw))
        state.bag.removeFirst(tilesToDraw)
        state.players[playerIndex].rack.append(contentsOf: drawn)
        // Remove used tiles from rack
        for placedTile in move.tiles {
            if let idx = state.players[playerIndex].rack.firstIndex(where: { $0.id == placedTile.tile.id }) {
                state.players[playerIndex].rack.remove(at: idx)
            }
        }
        state.moveHistory.append((playerIndex: playerIndex, action: "play", scoreGained: move.score, turnNumber: state.turnNumber))
        state.currentPlayerIndex = (state.currentPlayerIndex + 1) % state.players.count
        if state.currentPlayerIndex == 0 { state.turnNumber += 1 }
    }

    func placeTilesOnBoard(_ tiles: [PlacedTile], into state: inout GameState) {
        for placed in tiles {
            state.board[placed.row][placed.col].tile = placed.tile
        }
    }

    func removeTilesFromRack(_ tiles: [PlacedTile], from state: inout GameState) {
        let playerIndex = state.currentPlayerIndex
        for placed in tiles {
            if let idx = state.players[playerIndex].rack.firstIndex(where: { $0.id == placed.tile.id }) {
                state.players[playerIndex].rack.remove(at: idx)
            }
        }
    }

    func exchange(tiles: [Tile], from state: inout GameState) {
        let playerIndex = state.currentPlayerIndex
        for tile in tiles {
            if let idx = state.players[playerIndex].rack.firstIndex(where: { $0.id == tile.id }) {
                state.players[playerIndex].rack.remove(at: idx)
            }
        }
        let drawCount = min(tiles.count, state.bag.count)
        let drawn = Array(state.bag.prefix(drawCount))
        state.bag.removeFirst(drawCount)
        state.players[playerIndex].rack.append(contentsOf: drawn)
        state.bag.append(contentsOf: tiles)
        state.bag.shuffle()
        state.players[playerIndex].consecutivePasses = 0
        state.moveHistory.append((playerIndex: playerIndex, action: "exchange", scoreGained: 0, turnNumber: state.turnNumber))
        state.currentPlayerIndex = (state.currentPlayerIndex + 1) % state.players.count
        if state.currentPlayerIndex == 0 { state.turnNumber += 1 }
    }

    func pass(into state: inout GameState) {
        let playerIndex = state.currentPlayerIndex
        state.players[playerIndex].consecutivePasses += 1
        state.moveHistory.append((playerIndex: playerIndex, action: "pass", scoreGained: 0, turnNumber: state.turnNumber))
        state.currentPlayerIndex = (state.currentPlayerIndex + 1) % state.players.count
        if state.currentPlayerIndex == 0 { state.turnNumber += 1 }
    }

    func checkGameOver(_ state: GameState) -> Bool {
        for player in state.players {
            if player.rack.isEmpty && state.bag.isEmpty { return true }
        }
        let allPassed = state.players.allSatisfy { $0.consecutivePasses >= 1 }
        if allPassed { return true }
        return false
    }

    // MARK: - Word extraction

    private func hasAdjacentPlacedTile(_ row: Int, _ col: Int, board: [[BoardSquare]], placedTiles: [(Int, Int)]) -> Bool {
        let dirs = [(-1,0),(1,0),(0,-1),(0,1)]
        for (dr, dc) in dirs {
            let nr = row+dr, nc = col+dc
            guard nr >= 0, nr < 15, nc >= 0, nc < 15 else { continue }
            if board[nr][nc].tile != nil && !placedTiles.contains(where: { $0 == nr && $1 == nc }) { return true }
        }
        return false
    }

    private func extractWords(from tiles: [(tile: Tile, row: Int, col: Int)], direction: MoveDirection, board: [[BoardSquare]]) -> [(word: String, positions: [(row: Int, col: Int)])] {
        var words: [(String, [(Int, Int)])] = []
        // Main word
        if direction == .horizontal {
            guard let first = tiles.first else { return words }
            let row = first.row
            var startCol = first.col
            while startCol > 0, board[row][startCol-1].tile != nil { startCol -= 1 }
            var positions: [(Int, Int)] = []
            var word = ""
            var col = startCol
            while col < 15 {
                if let t = board[row][col].tile { word += String(t.letter); positions.append((row, col)); col += 1 }
                else { break }
            }
            if word.count >= 2 { words.append((word, positions)) }
        } else {
            guard let first = tiles.first else { return words }
            let col = first.col
            var startRow = first.row
            while startRow > 0, board[startRow-1][col].tile != nil { startRow -= 1 }
            var positions: [(Int, Int)] = []
            var word = ""
            var row = startRow
            while row < 15 {
                if let t = board[row][col].tile { word += String(t.letter); positions.append((row, col)); row += 1 }
                else { break }
            }
            if word.count >= 2 { words.append((word, positions)) }
        }
        // Cross words
        for placed in tiles {
            if let cross = extractCrossWord(at: placed.row, col: placed.col, direction: direction == .horizontal ? .vertical : .horizontal, board: board) {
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
            while startRow > 0, board[startRow-1][col].tile != nil { startRow -= 1 }
            var r = startRow
            while r < 15 {
                if let t = board[r][col].tile { word += String(t.letter); positions.append((r, col)); r += 1 }
                else { break }
            }
        } else {
            var startCol = col
            while startCol > 0, board[row][startCol-1].tile != nil { startCol -= 1 }
            var c = startCol
            while c < 15 {
                if let t = board[row][c].tile { word += String(t.letter); positions.append((row, c)); c += 1 }
                else { break }
            }
        }
        if word.count >= 2 { return (word, positions) }
        return nil
    }
}

// MARK: - AI Move Finder

class AIMoveFinder {
    let wordValidator: WordValidator
    let engine: GameEngine

    init(wordValidator: WordValidator, engine: GameEngine) {
        self.wordValidator = wordValidator
        self.engine = engine
    }

    func findBestMove(rack: [Tile], state: GameEngine.GameState, difficulty: Difficulty) -> (selected: (tiles: [PlacedTile], score: Int, words: [String])?, candidates: [(tiles: [PlacedTile], score: Int, words: [String])]) {
        let moves = findPossibleMoves(rack: rack, state: state, difficulty: difficulty)
        if moves.isEmpty { return (nil, []) }
        let sorted = moves.sorted { $0.score > $1.score }
        let idx: Int
        switch difficulty {
        case .novice: idx = Int.random(in: 0..<max(1, sorted.count/3))
        case .casual: idx = Int.random(in: 0..<max(1, sorted.count/2))
        case .intermediate: idx = min(sorted.count-1, max(0, sorted.count - 3))
        case .advanced, .expert: idx = 0
        }
        return (sorted[min(idx, sorted.count-1)], sorted)
    }

    func findPossibleMoves(rack: [Tile], state: GameEngine.GameState, difficulty: Difficulty) -> [(tiles: [PlacedTile], score: Int, words: [String])] {
        var moves: [(tiles: [PlacedTile], score: Int, words: [String])] = []

        var letterPool: [Character: Int] = [:]
        for tile in rack {
            let key = tile.isBlank ? "?" as Character : tile.letter
            letterPool[key, default: 0] += 1
        }

        var validWords: [String] = []

        // Generate anagram subsets and check dictionary
        var candidates = Set<String>()
        let maxLen = min(rack.count, 7)
        if maxLen >= 2 {
            for length in 2...maxLen {
                generateAnagrams(pool: letterPool, current: "", length: length, prefix: "", into: &candidates)
            }
        }

        for word in candidates {
            if wordValidator.isValidWord(word) {
                validWords.append(word)
            }
        }

        // Filter words by difficulty to keep lower difficulties playing more common words
        validWords = filterWordsForDifficulty(validWords, difficulty: difficulty)

        if state.isFirstMove {
            for word in validWords.prefix(200) {
                let chars = Array(word)
                for direction in [MoveDirection.horizontal, .vertical] {
                    for offset in 0..<chars.count {
                        if let result = tryPlace(word: chars, row: 7, col: 7, offset: offset, direction: direction, rack: rack, state: state, mustCoverCenter: true) {
                            moves.append(result)
                        }
                    }
                }
            }
        } else {
            let anchors = findAnchors(state: state)
            let limitedAnchors = Array(anchors.prefix(25))
            for word in validWords.prefix(500) {
                let chars = Array(word)
                for anchor in limitedAnchors {
                    for direction in [MoveDirection.horizontal, .vertical] {
                        for offset in 0..<chars.count {
                            if let result = tryPlaceNearAnchor(word: chars, anchor: anchor, offset: offset, direction: direction, rack: rack, state: state) {
                                moves.append(result)
                            }
                        }
                    }
                }
            }
        }

        return moves.sorted { $0.score > $1.score }
    }

    private func filterWordsForDifficulty(_ words: [String], difficulty: Difficulty) -> [String] {
        // Letter commonness weights (higher = more common in everyday English)
        let commonness: [Character: Int] = [
            "E": 10, "T": 10, "A": 10, "O": 9, "I": 9, "N": 9, "S": 9, "R": 9,
            "H": 8, "L": 8, "D": 8, "U": 8, "C": 7, "M": 7, "F": 7, "W": 7,
            "G": 6, "Y": 6, "P": 6, "B": 6, "V": 5, "K": 4, "J": 3, "X": 2, "Q": 2, "Z": 2
        ]
        func score(_ word: String) -> Int {
            return word.reduce(0) { $0 + (commonness[$1] ?? 5) }
        }
        switch difficulty {
        case .novice:
            // Novice: short, very common words only (no rare letters)
            let filtered = words.filter { word in
                word.count >= 3 && word.count <= 4 && !word.contains(where: { "QZXJK".contains($0) })
            }
            // Sort by commonness score descending so novices pick words with common letters
            return filtered.sorted { score($0) > score($1) }
        case .casual:
            // Casual: short-to-medium words, avoid very rare letters
            let filtered = words.filter { word in
                word.count >= 3 && word.count <= 5 && !word.contains(where: { "QZX".contains($0) })
            }
            return filtered.sorted { score($0) > score($1) }
        case .intermediate:
            // Intermediate: medium length, no Q/Z restriction
            let filtered = words.filter { word in
                word.count >= 2 && word.count <= 6
            }
            return filtered
        case .advanced, .expert:
            // Advanced/Expert: full dictionary
            return words.filter { $0.count >= 2 && $0.count <= 7 }
        }
    }

    private func generateAnagrams(pool: [Character: Int], current: String, length: Int, prefix: String, into results: inout Set<String>) {
        if current.count == length {
            results.insert(current)
            return
        }
        guard results.count < 5000 else { return }
        for (char, count) in pool where count > 0 {
            var newPool = pool
            newPool[char]! -= 1
            if newPool[char] == 0 { newPool.removeValue(forKey: char) }
            generateAnagrams(pool: newPool, current: current + String(char), length: length, prefix: prefix, into: &results)
        }
    }

    private func tryPlace(word: [Character], row: Int, col: Int, offset: Int, direction: MoveDirection, rack: [Tile], state: GameEngine.GameState, mustCoverCenter: Bool) -> (tiles: [PlacedTile], score: Int, words: [String])? {
        var placed: [PlacedTile] = []
        var availableRack = rack
        var coversCenter = false

        for (i, char) in word.enumerated() {
            let r = direction == .vertical ? row - offset + i : row
            let c = direction == .horizontal ? col - offset + i : col
            guard r >= 0, r < 15, c >= 0, c < 15 else { return nil }
            if r == 7 && c == 7 { coversCenter = true }

            if let existing = state.board[r][c].tile {
                let existingLetter = existing.isBlank ? existing.letter : existing.letter
                if existingLetter != char { return nil }
                continue
            }

            // Try exact letter match first
            if let rackIdx = availableRack.firstIndex(where: { !$0.isBlank && $0.letter == char }) {
                let tile = availableRack[rackIdx]
                placed.append(PlacedTile(tile: tile, row: r, col: c))
                availableRack.remove(at: rackIdx)
            } else if let blankIdx = availableRack.firstIndex(where: { $0.isBlank }) {
                let blankTile = availableRack[blankIdx]
                // For blanks in the word, they represent any letter
                // But in dict lookup, we used the actual letter
                placed.append(PlacedTile(tile: blankTile, row: r, col: c))
                availableRack.remove(at: blankIdx)
            } else {
                return nil
            }
        }

        if mustCoverCenter && !coversCenter { return nil }
        if placed.isEmpty { return nil }

        // Place tiles on a copy of the board for validation
        var boardCopy = state.board
        for p in placed {
            boardCopy[p.row][p.col].tile = p.tile
        }

        let tileList = placed.map { (tile: $0.tile, row: $0.row, col: $0.col) }
        let validation = engine.validatePlacement(of: tileList, board: boardCopy)
        guard validation.valid else { return nil }

        let (score, _, scoredWords) = engine.calculateScore(for: validation.placedTiles, direction: validation.direction, board: boardCopy)
        let words = scoredWords.map { $0.0 }

        // Validate all words are in dictionary
        let (validWords, _) = wordValidator.validateWords(words)
        guard validWords else { return nil }

        return (placed, score, words)
    }

    private func tryPlaceNearAnchor(word: [Character], anchor: (row: Int, col: Int), offset: Int, direction: MoveDirection, rack: [Tile], state: GameEngine.GameState) -> (tiles: [PlacedTile], score: Int, words: [String])? {
        var placed: [PlacedTile] = []
        var availableRack = rack
        var touchesExisting = false

        for (i, char) in word.enumerated() {
            let r = direction == .vertical ? anchor.row - offset + i : anchor.row
            let c = direction == .horizontal ? anchor.col - offset + i : anchor.col
            guard r >= 0, r < 15, c >= 0, c < 15 else { return nil }
            if r == anchor.row && c == anchor.col { touchesExisting = true }

            if let existing = state.board[r][c].tile {
                let existingLetter = existing.isBlank ? existing.letter : existing.letter
                if existingLetter != char { return nil }
                continue
            }

            if let rackIdx = availableRack.firstIndex(where: { !$0.isBlank && $0.letter == char }) {
                let tile = availableRack[rackIdx]
                placed.append(PlacedTile(tile: tile, row: r, col: c))
                availableRack.remove(at: rackIdx)
            } else if let blankIdx = availableRack.firstIndex(where: { $0.isBlank }) {
                let tile = availableRack[blankIdx]
                placed.append(PlacedTile(tile: tile, row: r, col: c))
                availableRack.remove(at: blankIdx)
            } else {
                return nil
            }
        }

        if placed.isEmpty { return nil }
        guard touchesExisting else { return nil }

        var boardCopy = state.board
        for p in placed { boardCopy[p.row][p.col].tile = p.tile }

        let tileList = placed.map { (tile: $0.tile, row: $0.row, col: $0.col) }
        let validation = engine.validatePlacement(of: tileList, board: boardCopy)
        guard validation.valid else { return nil }

        let (score, _, scoredWords) = engine.calculateScore(for: validation.placedTiles, direction: validation.direction, board: boardCopy)
        let words = scoredWords.map { $0.0 }

        let (validWords, _) = wordValidator.validateWords(words)
        guard validWords else { return nil }

        return (placed, score, words)
    }

    private func findAnchors(state: GameEngine.GameState) -> [(row: Int, col: Int)] {
        var anchors: [(row: Int, col: Int)] = []
        let dirs = [(-1,0),(1,0),(0,-1),(0,1)]
        for row in 0..<15 {
            for col in 0..<15 {
                if state.board[row][col].tile != nil { continue }
                for (dr, dc) in dirs {
                    let nr = row+dr, nc = col+dc
                    if nr >= 0, nr < 15, nc >= 0, nc < 15, state.board[nr][nc].tile != nil {
                        anchors.append((row, col))
                        break
                    }
                }
            }
        }
        return anchors
    }
}

// MARK: - Multi-Game Simulation Report

struct GameResult {
    let gameNumber: Int
    let finalScores: [(name: String, score: Int, rack: Int)]
    let winner: String
    let totalTurns: Int
    let invalidWords: Int
    let highestPlay: (word: String, score: Int, player: String)
    let bingos: Int
    let endReason: String
}

func simulateMultipleGames(count: Int) {
    print("DEBUG: simulateMultipleGames started")
    fflush(stdout)
    let wordValidator = WordValidator()
    print("DEBUG: created WordValidator")
    fflush(stdout)
    do {
        try wordValidator.loadWordsSynchronously()
    } catch {
        print("FATAL: Could not load dictionary: \(error)")
        return
    }
    print("DEBUG: dictionary loaded")
    fflush(stdout)

    let engine = GameEngine()
    print("DEBUG: created GameEngine")
    fflush(stdout)
    let aiFinder = AIMoveFinder(wordValidator: wordValidator, engine: engine)
    print("DEBUG: created AIMoveFinder")
    fflush(stdout)

    var results: [GameResult] = []

    for gameNum in 1...count {
        print("\n🎮 Starting Game \(gameNum)/\(count)...")
        fflush(stdout)
        let result = runSingleGame(gameNum: gameNum, engine: engine, aiFinder: aiFinder, wordValidator: wordValidator)
        results.append(result)
        print("✅ Game \(gameNum) complete — Winner: \(result.winner) with \(result.finalScores.first { $0.name == result.winner }?.score ?? 0) points")
        fflush(stdout)
    }

    print("\nDEBUG: All games done, about to print report...")
    fflush(stdout)
    
    // Print the multi-game report
    printMultiGameReport(results: results)
    
    print("\nDEBUG: About to generate HTML report...")
    fflush(stdout)

    // Generate combined HTML report
    generateMultiGameHTMLReport(results: results)
    
    print("\nDEBUG: Done!")
    fflush(stdout)
}

func runSingleGame(gameNum: Int, engine: GameEngine, aiFinder: AIMoveFinder, wordValidator: WordValidator) -> GameResult {
    var state = engine.newGame(players: [
        Player(name: "Nancy", type: .computer, difficulty: .novice),
        Player(name: "Carl", type: .computer, difficulty: .casual),
        Player(name: "Ivy", type: .computer, difficulty: .intermediate),
        Player(name: "Ethan", type: .computer, difficulty: .expert),
    ])

    var consecutivePasses = 0
    var turnCount = 0
    let maxTurns = 200
    var allInvalidWords: [(turn: Int, player: String, word: String)] = []
    var highestPlay: (word: String, score: Int, player: String) = ("", 0, "")
    var bingos = 0
    var gameEndReason = "Game in progress"

    while state.phase == "playing" && turnCount < maxTurns {
        turnCount += 1
        let player = state.players[state.currentPlayerIndex]
        let rack = player.rack

        let moveResult = aiFinder.findBestMove(rack: rack, state: state, difficulty: player.difficulty ?? .intermediate)

        if let move = moveResult.selected {
            consecutivePasses = 0

            engine.placeTilesOnBoard(move.tiles, into: &state)
            engine.removeTilesFromRack(move.tiles, from: &state)

            let moveObj = Move(tiles: move.tiles, direction: .horizontal, score: move.score, wordsFormed: move.words, isBingo: move.tiles.count == 7)
            engine.commitMove(moveObj, into: &state)

            // Track highest play
            if move.score > highestPlay.score {
                highestPlay = (move.words.first ?? "", move.score, player.name)
            }

            // Track bingos
            if move.tiles.count == 7 {
                bingos += 1
            }

            // Track invalid words
            for word in move.words {
                if !wordValidator.isValidWord(word) {
                    allInvalidWords.append((turn: turnCount, player: player.name, word: word))
                }
            }

        } else {
            if !state.bag.isEmpty && rack.count > 0 {
                consecutivePasses = 0
                let exchangeCount = min(rack.count, state.bag.count)
                let tilesToExchange = Array(rack.prefix(exchangeCount))
                engine.exchange(tiles: tilesToExchange, from: &state)
            } else {
                consecutivePasses += 1
                engine.pass(into: &state)
            }
        }

        // Check game over
        for player in state.players {
            if player.rack.isEmpty && state.bag.isEmpty {
                gameEndReason = "\(player.name) played their last tile"
                state.phase = "gameOver"
                break
            }
        }

        if consecutivePasses >= state.players.count {
            gameEndReason = "All players passed consecutively"
            state.phase = "gameOver"
        }
    }

    if turnCount >= maxTurns {
        gameEndReason = "Safety limit (\(maxTurns) turns) reached"
    }

    let sortedPlayers = state.players.sorted { $0.score > $1.score }
    let winner = sortedPlayers.first!.name
    let finalScores = sortedPlayers.map { (name: $0.name, score: $0.score, rack: $0.rack.count) }

    return GameResult(
        gameNumber: gameNum,
        finalScores: finalScores,
        winner: winner,
        totalTurns: turnCount,
        invalidWords: allInvalidWords.count,
        highestPlay: highestPlay,
        bingos: bingos,
        endReason: gameEndReason
    )
}

func printMultiGameReport(results: [GameResult]) {
    let header = "═" * 70
    let subHeader = "─" * 70

    print("\n\n")
    print(header)
    print("  NIGEL SIMULATION REPORT — \(results.count) GAMES")
    print(header)

    // Per-game results
    for result in results {
        print("\n  📋 GAME #\(result.gameNumber)")
        print("  \(subHeader)")
        print("  Winner: \(result.winner)  |  Turns: \(result.totalTurns)  |  Bingos: \(result.bingos)")
        print("  End: \(result.endReason)")
        if result.invalidWords > 0 {
            print("  ⚠️  Invalid words found: \(result.invalidWords)")
        }
        print("  Highest play: \(result.highestPlay.word) by \(result.highestPlay.player) = \(result.highestPlay.score) pts")
        print("  Scores:")
        for score in result.finalScores {
            let medal = score.name == result.winner ? "🏆" : "  "
            let namePad = String(repeating: " ", count: max(0, 10 - score.name.count)) + score.name
            let scorePad = String(repeating: " ", count: max(0, 4 - String(score.score).count)) + String(score.score)
            print("    \(medal) \(namePad): \(scorePad) pts  (\(score.rack) tiles left)")
        }
    }

    // Aggregate statistics
    print("\n")
    print(header)
    print("  AGGREGATE STATISTICS")
    print(header)

    let totalTurns = results.reduce(0) { $0 + $1.totalTurns }
    let totalBingos = results.reduce(0) { $0 + $1.bingos }
    let totalInvalid = results.reduce(0) { $0 + $1.invalidWords }
    let avgTurns = Double(totalTurns) / Double(results.count)

    // Average score per player
    var playerScores: [String: [Int]] = [:]
    for result in results {
        for score in result.finalScores {
            playerScores[score.name, default: []].append(score.score)
        }
    }

    print("  Total turns across all games: \(totalTurns)")
    print("  Average turns per game: \(String(format: "%.1f", avgTurns))")
    print("  Total bingos: \(totalBingos)")
    print("  Total invalid words: \(totalInvalid)")
    print("\n  Average score per player:")
    for (name, scores) in playerScores.sorted(by: { $0.value.reduce(0, +) > $1.value.reduce(0, +) }) {
        let avg = Double(scores.reduce(0, +)) / Double(scores.count)
        let best = scores.max() ?? 0
        let namePad = String(repeating: " ", count: max(0, 10 - name.count)) + name
        let avgStr = String(format: "%.1f", avg)
        let avgPad = String(repeating: " ", count: max(0, 6 - avgStr.count)) + avgStr
        let bestPad = String(repeating: " ", count: max(0, 4 - String(best).count)) + String(best)
        print("    \(namePad): avg \(avgPad) pts  |  best \(bestPad) pts  |  games won: \(results.filter { $0.winner == name }.count)")
    }

    // Overall highest play
    let overallHighest = results.max { $0.highestPlay.score < $1.highestPlay.score }?.highestPlay
    if let highest = overallHighest, highest.score > 0 {
        print("\n  🏅 Overall highest play: \(highest.word) = \(highest.score) pts (by \(highest.player))")
    }

    // Win distribution
    print("\n  Win distribution:")
    let wins = results.reduce(into: [:]) { counts, result in counts[result.winner, default: 0] += 1 }
    for (player, count) in wins.sorted(by: { $0.value > $1.value }) {
        let pct = Double(count) / Double(results.count) * 100
        let playerPad = String(repeating: " ", count: max(0, 10 - player.count)) + player
        print("    \(playerPad): \(count)/\(results.count) games (\(String(format: "%.0f", pct))%)")
    }

    print("\n")
    print(header)
    print("  REPORT COMPLETE")
    print(header)
    print("\n")
}

func generateMultiGameHTMLReport(results: [GameResult]) {
    let dateFormatter = DateFormatter()
    dateFormatter.dateStyle = .long
    dateFormatter.timeStyle = .short
    let dateStr = dateFormatter.string(from: Date())

    let totalTurns = results.reduce(0) { $0 + $1.totalTurns }
    let totalBingos = results.reduce(0) { $0 + $1.bingos }
    let totalInvalid = results.reduce(0) { $0 + $1.invalidWords }
    let avgTurns = Double(totalTurns) / Double(results.count)

    // Player aggregates
    var playerScores: [String: [Int]] = [:]
    var playerWins: [String: Int] = [:]
    for result in results {
        for score in result.finalScores {
            playerScores[score.name, default: []].append(score.score)
        }
        playerWins[result.winner, default: 0] += 1
    }

    let overallHighest = results.max { $0.highestPlay.score < $1.highestPlay.score }?.highestPlay

    // Game cards HTML
    var gameCardsHTML = ""
    for result in results {
        var scoresHTML = ""
        for (idx, score) in result.finalScores.enumerated() {
            let medal = idx == 0 ? "🏆" : ""
            scoresHTML += """
            <div class="flex justify-between items-center py-1.5 border-b border-[#D1D1D6]/20 dark:border-[#4D4D52]/20 last:border-0">
                <span class="text-sm font-medium">\(medal) \(score.name)</span>
                <span class="text-sm font-bold gradient-text">\(score.score)</span>
            </div>
            """
        }

        let statusColor = result.invalidWords == 0 ? "#34C759" : "#FF3B30"
        let statusText = result.invalidWords == 0 ? "✅ All words valid" : "⚠️ \(result.invalidWords) invalid words"

        gameCardsHTML += """
        <div class="glass-card rounded-2xl p-5 reveal transition-transform duration-300 hover:scale-[1.02]">
            <div class="flex items-center justify-between mb-3">
                <h3 class="text-lg font-bold">Game #\(result.gameNumber)</h3>
                <span class="text-xs font-semibold px-2.5 py-1 rounded-full bg-[#875EF7]/10 dark:bg-[#A685FF]/10 text-[#875EF7] dark:text-[#A685FF]">\(result.totalTurns) turns</span>
            </div>
            <div class="space-y-0.5 mb-3">
                \(scoresHTML)
            </div>
            <div class="pt-3 border-t border-[#D1D1D6]/20 dark:border-[#4D4D52]/20">
                <div class="flex justify-between items-center text-xs text-[#86868B] dark:text-[#98989D]">
                    <span>Winner: <span class="font-semibold text-[#1D1D1F] dark:text-[#F5F5F7]">\(result.winner)</span></span>
                    <span>\(result.bingos) bingos</span>
                </div>
                <div class="flex justify-between items-center text-xs mt-1">
                    <span class="text-[#86868B] dark:text-[#98989D]">Highest: \(result.highestPlay.word) (\(result.highestPlay.score) pts)</span>
                    <span style="color:\(statusColor)" class="font-medium">\(statusText)</span>
                </div>
                <div class="text-[10px] text-[#86868B] dark:text-[#98989D] mt-1 italic">\(result.endReason)</div>
            </div>
        </div>
        """
    }

    // Player aggregate cards
    var playerCardsHTML = ""
    for (name, scores) in playerScores.sorted(by: { $0.value.reduce(0, +) > $1.value.reduce(0, +) }) {
        let avg = Double(scores.reduce(0, +)) / Double(scores.count)
        let best = scores.max() ?? 0
        let wins = playerWins[name] ?? 0
        playerCardsHTML += """
        <div class="glass-card rounded-2xl p-5 text-center reveal transition-transform duration-300 hover:scale-[1.02]">
            <h3 class="text-lg font-bold mb-1">\(name)</h3>
            <div class="text-3xl font-bold gradient-text">\(String(format: "%.1f", avg))</div>
            <div class="text-sm text-[#86868B] dark:text-[#98989D] mt-1">avg points</div>
            <div class="mt-3 pt-3 border-t border-[#D1D1D6]/20 dark:border-[#4D4D52]/20 space-y-1 text-xs text-[#86868B] dark:text-[#98989D]">
                <div class="flex justify-between"><span>Best:</span><span class="font-semibold text-[#1D1D1F] dark:text-[#F5F5F7]">\(best) pts</span></div>
                <div class="flex justify-between"><span>Wins:</span><span class="font-semibold text-[#1D1D1F] dark:text-[#F5F5F7]">\(wins)/\(results.count)</span></div>
                <div class="flex justify-between"><span>Win rate:</span><span class="font-semibold text-[#1D1D1F] dark:text-[#F5F5F7]">\(String(format: "%.0f", Double(wins) / Double(results.count) * 100))%</span></div>
            </div>
        </div>
        """
    }

    let html = """
    <!DOCTYPE html>
    <html lang="en" class="dark">
    <head>
        <meta charset="UTF-8" />
        <meta name="viewport" content="width=device-width, initial-scale=1.0" />
        <title>Nigel — Multi-Game Simulation Report</title>
        <script src="https://cdn.tailwindcss.com"></script>
        <script>
            tailwind.config = {
                darkMode: 'class',
                theme: { extend: { fontFamily: { display: ['-apple-system', 'BlinkMacSystemFont', '"SF Pro Display"', '"SF Pro Text"', 'system-ui', 'sans-serif'] } } }
            }
        </script>
        <style>
            :root {
                --tile-bg: #FFFFF7; --tile-text: #26262B; --tile-shadow: rgba(0,0,0,0.12);
            }
            .dark {
                --tile-bg: #38383D; --tile-text: #F2F2F7; --tile-shadow: rgba(0,0,0,0.35);
            }
            body { font-family: -apple-system, BlinkMacSystemFont, 'SF Pro Display', 'SF Pro Text', system-ui, sans-serif; margin: 0; padding: 0; }
            .gradient-text {
                background: linear-gradient(135deg, #875EF7, #59ABFA);
                -webkit-background-clip: text; -webkit-text-fill-color: transparent; background-clip: text;
            }
            .glass-card {
                background: rgba(255,255,255,0.7); backdrop-filter: blur(16px);
                border: 1px solid rgba(255,255,255,0.3);
            }
            .dark .glass-card {
                background: rgba(44,44,46,0.7); border: 1px solid rgba(255,255,255,0.06);
            }
            .glass {
                background: rgba(255,255,255,0.6); backdrop-filter: blur(20px);
            }
            .dark .glass { background: rgba(28,28,31,0.6); }
            .logo-tile {
                --size: 28px; width: var(--size); height: var(--size);
                display: inline-flex; align-items: center; justify-content: center;
                border-radius: calc(var(--size) / 6.5);
                background: var(--tile-bg); color: var(--tile-text);
                box-shadow: 0 1px 3px var(--tile-shadow), inset 0 0 0 0.5px rgba(255,255,255,0.5);
                font-weight: 700; font-family: -apple-system, BlinkMacSystemFont, system-ui, sans-serif;
                position: relative; line-height: 1;
            }
            .logo-tile .letter { font-size: calc(var(--size) * 0.48); font-weight: 700; }
            .logo-tile .score {
                position: absolute; bottom: calc(var(--size) * 0.04); right: calc(var(--size) * 0.06);
                font-size: calc(var(--size) * 0.22); font-weight: 600; opacity: 0.65; line-height: 1;
            }
            .logo-tile-glow { box-shadow: 0 0 0 2px #875EF7, 0 2px 12px rgba(135,94,247,0.35); }
            .dark .logo-tile-glow { box-shadow: 0 0 0 2px #A685FF, 0 2px 12px rgba(166,133,255,0.35); }
            .logo-row { display: inline-flex; gap: 4px; align-items: center; }
            @keyframes fade-up { from { opacity: 0; transform: translateY(24px); } to { opacity: 1; transform: translateY(0); } }
            .animate-fade-up { animation: fade-up 0.7s cubic-bezier(0.16, 1, 0.3, 1) forwards; }
            .reveal { opacity: 0; transform: translateY(24px); transition: opacity 0.7s cubic-bezier(0.16, 1, 0.3, 1), transform 0.7s cubic-bezier(0.16, 1, 0.3, 1); }
            .reveal.visible { opacity: 1; transform: translateY(0); }
        </style>
    </head>
    <body class="bg-[#F5F5F7] text-[#1D1D1F] dark:bg-[#1C1C1F] dark:text-[#F5F5F7] antialiased">

        <nav class="glass border-b border-[#D1D1D6]/30 dark:border-[#4D4D52]/30">
            <div class="max-w-7xl mx-auto px-5 sm:px-8 h-16 flex items-center justify-between">
                <a class="flex flex-col items-center leading-none">
                    <span class="text-[9px] font-semibold uppercase tracking-[0.15em] text-[#875EF7] dark:text-[#A685FF] mb-[1px]">Multi-Game Simulation Report</span>
                    <span class="logo-row">
                        <span class="logo-tile" style="--size:22px"><span class="letter">N</span><span class="score">1</span></span>
                        <span class="logo-tile" style="--size:22px"><span class="letter">I</span><span class="score">1</span></span>
                        <span class="logo-tile" style="--size:22px"><span class="letter">G</span><span class="score">2</span></span>
                        <span class="logo-tile" style="--size:22px"><span class="letter">E</span><span class="score">1</span></span>
                        <span class="logo-tile logo-tile-glow" style="--size:22px"><span class="letter">L</span><span class="score">1</span></span>
                    </span>
                </a>
                <div class="text-xs text-[#86868B] dark:text-[#98989D]">\(dateStr)</div>
            </div>
        </nav>

        <section class="py-16 sm:py-20 overflow-hidden">
            <div class="max-w-7xl mx-auto px-5 sm:px-8 text-center animate-fade-up">
                <h1 class="text-3xl sm:text-5xl font-bold tracking-tight mb-4">Multi-Game Simulation Report</h1>
                <p class="text-lg text-[#86868B] dark:text-[#98989D] max-w-2xl mx-auto">
                    \(results.count) games simulated · \(totalTurns) total turns · \(totalBingos) bingos
                </p>
            </div>
        </section>

        <section class="py-12">
            <div class="max-w-7xl mx-auto px-5 sm:px-8">
                <h2 class="text-2xl font-bold mb-8 reveal">Player Averages</h2>
                <div class="grid sm:grid-cols-2 lg:grid-cols-4 gap-4 sm:gap-6">
                    \(playerCardsHTML)
                </div>
            </div>
        </section>

        <section class="py-12 bg-white/40 dark:bg-black/20">
            <div class="max-w-7xl mx-auto px-5 sm:px-8">
                <h2 class="text-2xl font-bold mb-8 reveal">Individual Games</h2>
                <div class="grid sm:grid-cols-2 lg:grid-cols-3 gap-4 sm:gap-6">
                    \(gameCardsHTML)
                </div>
            </div>
        </section>

        <section class="py-12">
            <div class="max-w-7xl mx-auto px-5 sm:px-8">
                <h2 class="text-2xl font-bold mb-8 reveal">Aggregate Statistics</h2>
                <div class="grid grid-cols-2 md:grid-cols-4 gap-4 reveal">
                    <div class="glass-card rounded-2xl p-6 text-center">
                        <div class="text-3xl font-bold gradient-text">\(results.count)</div>
                        <div class="text-sm text-[#86868B] dark:text-[#98989D] mt-1">Games Played</div>
                    </div>
                    <div class="glass-card rounded-2xl p-6 text-center">
                        <div class="text-3xl font-bold gradient-text">\(totalTurns)</div>
                        <div class="text-sm text-[#86868B] dark:text-[#98989D] mt-1">Total Turns</div>
                    </div>
                    <div class="glass-card rounded-2xl p-6 text-center">
                        <div class="text-3xl font-bold gradient-text">\(String(format: "%.1f", avgTurns))</div>
                        <div class="text-sm text-[#86868B] dark:text-[#98989D] mt-1">Avg Turns / Game</div>
                    </div>
                    <div class="glass-card rounded-2xl p-6 text-center">
                        <div class="text-3xl font-bold gradient-text">\(totalBingos)</div>
                        <div class="text-sm text-[#86868B] dark:text-[#98989D] mt-1">Total Bingos</div>
                    </div>
                    <div class="glass-card rounded-2xl p-6 text-center">
                        <div class="text-3xl font-bold gradient-text">\(overallHighest?.score ?? 0)</div>
                        <div class="text-sm text-[#86868B] dark:text-[#98989D] mt-1">Highest Single Play</div>
                    </div>
                    <div class="glass-card rounded-2xl p-6 text-center">
                        <div class="text-3xl font-bold gradient-text">\(overallHighest?.word ?? "—")</div>
                        <div class="text-sm text-[#86868B] dark:text-[#98989D] mt-1">Highest Word</div>
                    </div>
                    <div class="glass-card rounded-2xl p-6 text-center">
                        <div class="text-3xl font-bold gradient-text">\(totalInvalid)</div>
                        <div class="text-sm text-[#86868B] dark:text-[#98989D] mt-1">Invalid Words</div>
                    </div>
                    <div class="glass-card rounded-2xl p-6 text-center">
                        <div class="text-3xl font-bold gradient-text">\(results.filter { $0.invalidWords == 0 }.count)/\(results.count)</div>
                        <div class="text-sm text-[#86868B] dark:text-[#98989D] mt-1">Clean Games</div>
                    </div>
                </div>
            </div>
        </section>

        <footer class="border-t border-[#D1D1D6]/30 dark:border-[#4D4D52]/30 py-8">
            <div class="max-w-7xl mx-auto px-5 sm:px-8 flex items-center justify-center gap-3">
                <span class="logo-row gap-[2px]">
                    <span class="logo-tile" style="--size:16px"><span class="letter">N</span><span class="score">1</span></span>
                    <span class="logo-tile" style="--size:16px"><span class="letter">I</span><span class="score">1</span></span>
                    <span class="logo-tile" style="--size:16px"><span class="letter">G</span><span class="score">2</span></span>
                    <span class="logo-tile" style="--size:16px"><span class="letter">E</span><span class="score">1</span></span>
                    <span class="logo-tile logo-tile-glow" style="--size:16px"><span class="letter">L</span><span class="score">1</span></span>
                </span>
                <span class="text-xs text-[#86868B] dark:text-[#98989D]">Nigel Simulation Engine &copy; 2026</span>
            </div>
        </footer>

        <script>
            (function scrollReveal() {
                var observer = new IntersectionObserver(function(entries) {
                    entries.forEach(function(entry) {
                        if (entry.isIntersecting) { entry.target.classList.add('visible'); observer.unobserve(entry.target); }
                    });
                }, { threshold: 0.1, rootMargin: '0px 0px -40px 0px' });
                document.querySelectorAll('.reveal').forEach(function(el) { observer.observe(el); });
            })();
        </script>
    </body>
    </html>
    """

    let outputPath = "/Volumes/SKEPTA/Swift UI Scrabble Game/ScrabbleMac/build/multi_game_report.html"
    do {
        try html.write(toFile: outputPath, atomically: true, encoding: .utf8)
        print("\n📄 Multi-game HTML report written to: \(outputPath)")
    } catch {
        print("\n⚠️ Could not write HTML report: \(error)")
    }
}

// MARK: - Simulation

func simulateGame() -> GameResult {
    print("=" * 60)
    print("SCRABBLE RULE SIMULATION - 4 Player Computer Game")
    print("=" * 60)

    let wordValidator = WordValidator()
    do {
        try wordValidator.loadWordsSynchronously()
    } catch {
        print("FATAL: Could not load dictionary: \(error)")
        return GameResult(gameNumber: 0, finalScores: [], winner: "", totalTurns: 0, invalidWords: 0, highestPlay: ("", 0, ""), bingos: 0, endReason: "Error")
    }

    let engine = GameEngine()
    let aiFinder = AIMoveFinder(wordValidator: wordValidator, engine: engine)

    var state = engine.newGame(players: [
        Player(name: "Nancy", type: .computer, difficulty: .novice),
        Player(name: "Carl", type: .computer, difficulty: .casual),
        Player(name: "Ivy", type: .computer, difficulty: .intermediate),
        Player(name: "Ethan", type: .computer, difficulty: .expert),
    ])

    print("\nPlayers: \(state.players.map { "\($0.name) (\($0.difficulty?.displayName ?? "?"))" }.joined(separator: ", "))")
    print("Bag size: \(state.bag.count)")

    var consecutivePasses = 0
    var turnCount = 0
    let maxTurns = 200 // Safety limit
    var turnRecords: [TurnRecord] = []
    var gameEndReason = "Game in progress"
    var allInvalidWords: [(turn: Int, player: String, word: String)] = []

    var boardSnapshots: [BoardSnapshot] = []
    // Initial empty board
    var initialTiles: [[String?]] = []
    for row in 0..<15 {
        var rowTiles: [String?] = []
        for col in 0..<15 {
            rowTiles.append(state.board[row][col].tile.map { $0.isBlank ? "?" : String($0.letter) })
        }
        initialTiles.append(rowTiles)
    }
    boardSnapshots.append(BoardSnapshot(turn: 0, tiles: initialTiles))

    while state.phase == "playing" && turnCount < maxTurns {
        turnCount += 1
        let player = state.players[state.currentPlayerIndex]
        let rack = player.rack

        print("\n--- Turn \(turnCount): \(player.name) (Score: \(player.score), Rack: \(rack.map { String($0.letter) }.joined())) ---")

        let moveResult = aiFinder.findBestMove(rack: rack, state: state, difficulty: player.difficulty ?? .intermediate)

        if let move = moveResult.selected {
            consecutivePasses = 0

            // Capture candidate moves (top 5)
            let topCandidates = moveResult.candidates.prefix(5).map {
                CandidateMove(word: $0.words.first ?? "", score: $0.score)
            }

            // Place tiles on board
            engine.placeTilesOnBoard(move.tiles, into: &state)
            engine.removeTilesFromRack(move.tiles, from: &state)

            let moveObj = Move(tiles: move.tiles, direction: .horizontal, score: move.score, wordsFormed: move.words, isBingo: move.tiles.count == 7)
            engine.commitMove(moveObj, into: &state)

            print("  PLAYED: \(move.words.joined(separator: ", ")) for \(move.score) points")

            // Verify: check all words formed are in dictionary
            var invalidWordsThisTurn: [String] = []
            for word in move.words {
                let isValid = wordValidator.isValidWord(word)
                if isValid {
                    print("    ✅ VALID: '\(word)'")
                } else {
                    print("    ❌ INVALID: '\(word)' — NOT IN DICTIONARY!")
                    invalidWordsThisTurn.append(word)
                    allInvalidWords.append((turn: turnCount, player: player.name, word: word))
                }
                if word.count < 2 {
                    print("  ⚠️ WORD TOO SHORT: '\(word)' — minimum is 2 letters")
                }
            }
            if !invalidWordsThisTurn.isEmpty {
                print("  ⚠️⚠️⚠️ TURN CONTAINS INVALID WORDS: \(invalidWordsThisTurn.joined(separator: ", "))")
            }

            // Verify: check consecutive squares
            for p in move.tiles {
                if state.board[p.row][p.col].tile == nil {
                    print("  ⚠️ TILE NOT ON BOARD at (\(p.row),\(p.col)) after commit!")
                }
            }

            // Verify: rack refill
            let prevIdx = (state.currentPlayerIndex - 1 + state.players.count) % state.players.count
            let prevPlayer = state.players[prevIdx]
            print("  Rack after refill: \(prevPlayer.rack.map { String($0.letter) }.joined()) (\(prevPlayer.rack.count) tiles)")
            if prevPlayer.rack.count > 7 {
                print("  ⚠️ TOO MANY TILES: \(prevPlayer.rack.count) in rack!")
            }

            // Capture placed tile info
            let placedInfo = move.tiles.map {
                PlacedTileInfo(row: $0.row, col: $0.col, letter: $0.tile.isBlank ? "?" : String($0.tile.letter), isBlank: $0.tile.isBlank)
            }

            // Capture board snapshot
            var snapTiles: [[String?]] = []
            for row in 0..<15 {
                var rowTiles: [String?] = []
                for col in 0..<15 {
                    rowTiles.append(state.board[row][col].tile.map { $0.isBlank ? "?" : String($0.letter) })
                }
                snapTiles.append(rowTiles)
            }
            boardSnapshots.append(BoardSnapshot(turn: turnCount, tiles: snapTiles))

            turnRecords.append(TurnRecord(
                turnNumber: turnCount,
                playerName: player.name,
                playerScore: player.score,
                action: "play",
                words: move.words,
                score: move.score,
                isBingo: move.tiles.count == 7,
                rackBeforeLetters: rack.map { String($0.letter) }.joined(),
                rackAfterLetters: prevPlayer.rack.map { String($0.letter) }.joined(),
                placedTiles: placedInfo,
                candidateMoves: topCandidates,
                tilesUsed: move.tiles.count
            ))

        } else {
            // No valid move - try exchange if bag has tiles
            if !state.bag.isEmpty && rack.count > 0 {
                consecutivePasses = 0
                let exchangeCount = min(rack.count, state.bag.count)
                let tilesToExchange = Array(rack.prefix(exchangeCount))
                print("  EXCHANGED \(exchangeCount) tiles")
                engine.exchange(tiles: tilesToExchange, from: &state)

                var snapTiles: [[String?]] = []
                for row in 0..<15 {
                    var rowTiles: [String?] = []
                    for col in 0..<15 {
                        rowTiles.append(state.board[row][col].tile.map { $0.isBlank ? "?" : String($0.letter) })
                    }
                    snapTiles.append(rowTiles)
                }
                boardSnapshots.append(BoardSnapshot(turn: turnCount, tiles: snapTiles))

                turnRecords.append(TurnRecord(
                    turnNumber: turnCount,
                    playerName: player.name,
                    playerScore: player.score,
                    action: "exchange",
                    words: [],
                    score: 0,
                    isBingo: false,
                    rackBeforeLetters: rack.map { String($0.letter) }.joined(),
                    rackAfterLetters: state.players[state.currentPlayerIndex == 0 ? state.players.count - 1 : state.currentPlayerIndex - 1].rack.map { String($0.letter) }.joined(),
                    placedTiles: [],
                    candidateMoves: [],
                    tilesUsed: 0
                ))
            } else {
                consecutivePasses += 1
                print("  PASSED (no moves, empty bag)")
                engine.pass(into: &state)

                var snapTiles: [[String?]] = []
                for row in 0..<15 {
                    var rowTiles: [String?] = []
                    for col in 0..<15 {
                        rowTiles.append(state.board[row][col].tile.map { $0.isBlank ? "?" : String($0.letter) })
                    }
                    snapTiles.append(rowTiles)
                }
                boardSnapshots.append(BoardSnapshot(turn: turnCount, tiles: snapTiles))

                turnRecords.append(TurnRecord(
                    turnNumber: turnCount,
                    playerName: player.name,
                    playerScore: player.score,
                    action: "pass",
                    words: [],
                    score: 0,
                    isBingo: false,
                    rackBeforeLetters: rack.map { String($0.letter) }.joined(),
                    rackAfterLetters: rack.map { String($0.letter) }.joined(),
                    placedTiles: [],
                    candidateMoves: [],
                    tilesUsed: 0
                ))
            }
        }

        // Check game over
        for player in state.players {
            if player.rack.isEmpty && state.bag.isEmpty {
                gameEndReason = "\(player.name) played their last tile!"
                print("\n🏁 GAME OVER: \(player.name) has no tiles left!")
                state.phase = "gameOver"
                break
            }
        }

        if consecutivePasses >= state.players.count {
            gameEndReason = "All \(state.players.count) players passed consecutively"
            print("\n🏁 GAME OVER: All players passed consecutively")
            state.phase = "gameOver"
        }
    }

    if turnCount >= maxTurns {
        gameEndReason = "Safety limit of \(maxTurns) turns reached"
        print("\n⚠️ SAFETY LIMIT REACHED after \(maxTurns) turns")
    }

    // Dictionary validation summary
    print("\n" + "=" * 60)
    print("DICTIONARY VALIDATION SUMMARY")
    print("=" * 60)
    if allInvalidWords.isEmpty {
        print("  ✅ ALL WORDS VALIDATED — every word played is in CSW21")
    } else {
        print("  ❌ FOUND \(allInvalidWords.count) INVALID WORD(S):")
        for item in allInvalidWords {
            print("    Turn \(item.turn) — \(item.player): '\(item.word)'")
        }
    }

    // Final scores
    print("\n" + "=" * 60)
    print("FINAL SCORES")
    print("=" * 60)
    for player in state.players {
        print("  \(player.name): \(player.score) points (\(player.rack.count) tiles remaining)")
    }

    // Board state
    print("\nBOARD STATE:")
    print("  " + (0..<15).map { String(format: "%2d", $0) }.joined(separator: ""))
    for row in 0..<15 {
        let rowStr = state.board[row].map { square in
            if let tile = square.tile { return String(tile.isBlank ? "?" : tile.letter) }
            return "."
        }.joined(separator: "")
        print(String(format: "%2d", row) + " " + rowStr)
    }

    print("\nBag remaining: \(state.bag.count) tiles")
    print("Total moves: \(turnCount)")

    // Generate HTML report
    generateHTMLReport(turnRecords: turnRecords, finalState: state, totalTurns: turnCount, gameEndReason: gameEndReason, invalidWords: allInvalidWords, boardSnapshots: boardSnapshots)

    let sortedPlayers = state.players.sorted { $0.score > $1.score }
    let winner = sortedPlayers.first!.name
    let finalScores = sortedPlayers.map { (name: $0.name, score: $0.score, rack: $0.rack.count) }
    let plays = turnRecords.filter { $0.action == "play" }
    let highestPlay = plays.max { $0.score < $1.score }
    let bingos = plays.filter { $0.isBingo }

    return GameResult(
        gameNumber: 0,
        finalScores: finalScores,
        winner: winner,
        totalTurns: turnCount,
        invalidWords: allInvalidWords.count,
        highestPlay: (highestPlay?.words.first ?? "", highestPlay?.score ?? 0, highestPlay?.playerName ?? ""),
        bingos: bingos.count,
        endReason: gameEndReason
    )
}

// MARK: - Turn Record

struct PlacedTileInfo: Codable {
    let row: Int
    let col: Int
    let letter: String
    let isBlank: Bool
}

struct CandidateMove: Codable {
    let word: String
    let score: Int
}

struct TurnRecord {
    let turnNumber: Int
    let playerName: String
    let playerScore: Int
    let action: String
    let words: [String]
    let score: Int
    let isBingo: Bool
    let rackBeforeLetters: String
    let rackAfterLetters: String
    let placedTiles: [PlacedTileInfo]
    let candidateMoves: [CandidateMove]
    let tilesUsed: Int
}

// Board snapshot after each turn for replay
struct BoardSnapshot: Codable {
    let turn: Int
    let tiles: [[String?]] // 15x15 grid of letters or nil
}

// MARK: - HTML Report Generator

func generateHTMLReport(turnRecords: [TurnRecord], finalState: GameEngine.GameState, totalTurns: Int, gameEndReason: String, invalidWords: [(turn: Int, player: String, word: String)], boardSnapshots: [BoardSnapshot]) {
    let dateFormatter = DateFormatter()
    dateFormatter.dateStyle = .long
    dateFormatter.timeStyle = .short
    let dateStr = dateFormatter.string(from: Date())

    let players = finalState.players
    let sortedPlayers = players.sorted { $0.score > $1.score }

    var playerCardsHTML = ""
    for (idx, p) in sortedPlayers.enumerated() {
        let medal = idx == 0 ? "🥇" : idx == 1 ? "🥈" : idx == 2 ? "🥉" : ""
        playerCardsHTML += """
        <div class="glass-card rounded-2xl p-6 reveal transition-transform duration-300 hover:scale-[1.02]">
            <div class="flex items-center justify-between mb-2">
                <h3 class="text-lg font-bold">\(medal) \(p.name)</h3>
                <span class="text-xs font-semibold uppercase tracking-wider px-2.5 py-1 rounded-full bg-[#875EF7]/10 dark:bg-[#A685FF]/10 text-[#875EF7] dark:text-[#A685FF]">\(p.difficulty?.displayName ?? "?")</span>
            </div>
            <div class="text-3xl font-bold gradient-text">\(p.score)</div>
            <div class="text-sm text-[#86868B] dark:text-[#98989D] mt-1">points</div>
            <div class="mt-3 text-xs text-[#86868B] dark:text-[#98989D]">Rack: \(p.rack.map { String($0.letter) }.joined())</div>
        </div>
        """
    }

    // Final Board HTML
    var boardHTML = ""
    let bonusLabel: [String: String] = ["tripleWord": "TW", "doubleWord": "DW", "tripleLetter": "TL", "doubleLetter": "DL", "center": "★", "normal": ""]
    let bonusData: [String: String] = ["tripleWord": "tw", "doubleWord": "dw", "tripleLetter": "tl", "doubleLetter": "dl", "center": "star", "normal": "normal"]
    for row in 0..<15 {
        for col in 0..<15 {
            let sq = finalState.board[row][col]
            let bonusStr = bonusData[sq.bonus.rawValue] ?? "normal"
            let cellContent = bonusLabel[sq.bonus.rawValue] ?? ""
            var tileHTML = ""
            if let tile = sq.tile {
                tileHTML = """
                <div class="tile-piece\(tile.isBlank ? "" : "")">
                    <span class="tile-letter">\(tile.isBlank ? "?" : String(tile.letter))</span>
                    <span class="tile-score">\(tile.score)</span>
                </div>
                """
            }
            boardHTML += """
            <div class="board-cell" data-bonus="\(bonusStr)">\(cellContent)\(tileHTML)</div>
            """
        }
    }

    // Turn log HTML
    var turnHTML = ""
    for (_, t) in turnRecords.enumerated() {
        let actionColor: String
        let actionLabel: String
        switch t.action {
        case "play":
            actionColor = "#34C759"
            actionLabel = "PLAY"
        case "exchange":
            actionColor = "#FF9500"
            actionLabel = "EXCHANGE"
        case "pass":
            actionColor = "#8E8E93"
            actionLabel = "PASS"
        default:
            actionColor = "#8E8E93"
            actionLabel = t.action.uppercased()
        }
        let wordsStr = t.words.isEmpty ? "" : t.words.joined(separator: ", ")
        let bingoBadge = t.isBingo ? "<span class=\"text-xs font-bold text-[#FF3B30] ml-1\">BINGO!</span>" : ""
        turnHTML += """
        <tr class="border-b border-[#D1D1D6]/30 dark:border-[#4D4D52]/30 hover:bg-[#E8E8ED]/30 dark:hover:bg-[#2E2E33]/30 transition-colors">
            <td class="py-3 px-4 text-sm font-mono text-[#86868B] dark:text-[#98989D]">\(t.turnNumber)</td>
            <td class="py-3 px-4 text-sm font-semibold">\(t.playerName)</td>
            <td class="py-3 px-4"><span class="text-xs font-bold px-2 py-0.5 rounded-full" style="background:\(actionColor)20;color:\(actionColor)">\(actionLabel)</span></td>
            <td class="py-3 px-4 text-sm font-medium">\(wordsStr)\(bingoBadge)</td>
            <td class="py-3 px-4 text-sm font-bold gradient-text">\(t.action == "play" ? "+\(t.score)" : "—")</td>
            <td class="py-3 px-4 text-xs font-mono text-[#86868B] dark:text-[#98989D]">\(t.rackBeforeLetters)</td>
        </tr>
        """
    }

    // Stats
    let plays = turnRecords.filter { $0.action == "play" }
    let exchanges = turnRecords.filter { $0.action == "exchange" }
    let passes = turnRecords.filter { $0.action == "pass" }
    let totalScore = players.reduce(0) { $0 + $1.score }
    let highestWord = plays.max { $0.score < $1.score }
    let bingos = plays.filter { $0.isBingo }

    // Build JSON data for interactive viewer
    // boardSnapshots[0] is the initial empty board, so align with turnRecords by offsetting +1
    let scoreMap = Constants.tileDistribution.reduce(into: [Character: Int]()) { $0[$1.key] = $1.value.score }
    var snapshotJSONs: [String] = []
    for (idx, turn) in turnRecords.enumerated() {
        let snap = boardSnapshots[idx + 1]
        var tileJSONs: [String] = []
        let prevSnap = boardSnapshots[idx]
        for r in 0..<15 {
            for c in 0..<15 {
                guard let letterStr = snap.tiles[r][c] else { continue }
                let isBlank = letterStr == "?"
                let char = isBlank ? "?" : Character(letterStr)
                let score = isBlank ? 0 : (scoreMap[char] ?? 0)
                let isNew = prevSnap.tiles[r][c] == nil
                tileJSONs.append("""
                {"row":\(r),"col":\(c),"letter":"\(letterStr)","isBlank":\(isBlank),"score":\(score),"isNew":\(isNew)}
                """)
            }
        }
        snapshotJSONs.append("""
        {"turn":\(snap.turn),"player":"\(turn.playerName)","rack":"\(turn.rackBeforeLetters)","tiles":[\(tileJSONs.joined(separator: ","))]}
        """)
    }

    var turnJSONs: [String] = []
    for t in turnRecords {
        var candJSONs: [String] = []
        for c in t.candidateMoves {
            candJSONs.append("""
            {"word":"\(c.word)","score":\(c.score)}
            """)
        }
        turnJSONs.append("""
        {"turnNumber":\(t.turnNumber),"playerName":"\(t.playerName)","action":"\(t.action)","words":[\(t.words.map { "\"\($0)\"" }.joined(separator: ","))],"score":\(t.score),"isBingo":\(t.isBingo),"rackBefore":"\(t.rackBeforeLetters)","candidates":[\(candJSONs.joined(separator: ","))]}
        """)
    }

    let html = """
    <!DOCTYPE html>
    <html lang="en" class="dark">
    <head>
        <meta charset="UTF-8" />
        <meta name="viewport" content="width=device-width, initial-scale=1.0" />
        <title>Nigel — Simulation Report</title>
        <script src="https://cdn.tailwindcss.com"></script>
        <script>
            tailwind.config = {
                darkMode: 'class',
                theme: { extend: { fontFamily: { display: ['-apple-system', 'BlinkMacSystemFont', '"SF Pro Display"', '"SF Pro Text"', 'system-ui', 'sans-serif'] } } }
            }
        </script>
        <style>
            :root {
                --board-bg: #F5F5F7; --square-bg: #E8E8ED; --square-border: #D1D1D6;
                --tile-bg: #FFFFF7; --tile-text: #26262B; --tile-shadow: rgba(0,0,0,0.12);
                --tw: #D94747; --dw: #E68C8C; --tl: #59ABE6; --dl: #B3D4F2;
                --star: #875EF7;
                --text-on-tw: #fff; --text-on-dw: #fff; --text-on-tl: #fff; --text-on-dl: #26262B; --text-on-star: #fff;
            }
            .dark {
                --board-bg: #1C1C1F; --square-bg: #2E2E33; --square-border: #4D4D52;
                --tile-bg: #38383D; --tile-text: #F2F2F7; --tile-shadow: rgba(0,0,0,0.35);
                --tw: #A63838; --dw: #8C4D4D; --tl: #4080B3; --dl: #598099; --star: #A685FF;
                --text-on-dl: #E8E8ED;
            }
            body { font-family: -apple-system, BlinkMacSystemFont, 'SF Pro Display', 'SF Pro Text', system-ui, sans-serif; margin: 0; padding: 0; }
            .gradient-text {
                background: linear-gradient(135deg, #875EF7, #59ABFA);
                -webkit-background-clip: text; -webkit-text-fill-color: transparent; background-clip: text;
            }
            .glass-card {
                background: rgba(255,255,255,0.7); backdrop-filter: blur(16px);
                border: 1px solid rgba(255,255,255,0.3);
            }
            .dark .glass-card {
                background: rgba(44,44,46,0.7); border: 1px solid rgba(255,255,255,0.06);
            }
            .glass {
                background: rgba(255,255,255,0.6); backdrop-filter: blur(20px);
            }
            .dark .glass { background: rgba(28,28,31,0.6); }
            .board-container {
                display: grid; grid-template-columns: repeat(15, 1fr); grid-template-rows: repeat(15, 1fr);
                gap: 1.5px; background: var(--square-border); padding: 1.5px;
                border-radius: 6px; width: 100%; max-width: 620px; aspect-ratio: 1 / 1;
                box-shadow: 0 8px 32px rgba(0,0,0,0.08), 0 2px 8px rgba(0,0,0,0.04);
            }
            .dark .board-container { box-shadow: 0 8px 32px rgba(0,0,0,0.25), 0 2px 8px rgba(0,0,0,0.15); }
            .board-cell {
                display: flex; align-items: center; justify-content: center;
                font-size: clamp(6px, 1.2vw, 8px); font-weight: 700;
                font-family: -apple-system, BlinkMacSystemFont, system-ui, sans-serif;
                letter-spacing: 0.02em; text-transform: uppercase;
                position: relative; user-select: none; min-height: 0;
            }
            .board-cell[data-bonus="normal"] { background: var(--square-bg); }
            .board-cell[data-bonus="tw"] { background: var(--tw); color: var(--text-on-tw); }
            .board-cell[data-bonus="dw"] { background: var(--dw); color: var(--text-on-dw); }
            .board-cell[data-bonus="tl"] { background: var(--tl); color: var(--text-on-tl); }
            .board-cell[data-bonus="dl"] { background: var(--dl); color: var(--text-on-dl); }
            .board-cell[data-bonus="star"] { background: var(--star); color: var(--text-on-star); }
            .tile-piece {
                position: absolute; inset: 1px;
                display: flex; align-items: center; justify-content: center;
                border-radius: 4px; background: var(--tile-bg); color: var(--tile-text);
                box-shadow: 0 1px 3px var(--tile-shadow); z-index: 2;
            }
            .tile-letter { font-size: clamp(10px, 2.2vw, 20px); font-weight: 700; }
            .tile-score { position: absolute; bottom: 1px; right: 2px; font-size: clamp(5px, 0.9vw, 8px); font-weight: 600; opacity: 0.7; line-height: 1; }
            .logo-tile {
                --size: 28px; width: var(--size); height: var(--size);
                display: inline-flex; align-items: center; justify-content: center;
                border-radius: calc(var(--size) / 6.5);
                background: var(--tile-bg); color: var(--tile-text);
                box-shadow: 0 1px 3px var(--tile-shadow), inset 0 0 0 0.5px rgba(255,255,255,0.5);
                font-weight: 700; font-family: -apple-system, BlinkMacSystemFont, system-ui, sans-serif;
                position: relative; line-height: 1;
            }
            .logo-tile .letter { font-size: calc(var(--size) * 0.48); font-weight: 700; }
            .logo-tile .score {
                position: absolute; bottom: calc(var(--size) * 0.04); right: calc(var(--size) * 0.06);
                font-size: calc(var(--size) * 0.22); font-weight: 600; opacity: 0.65; line-height: 1;
            }
            .logo-tile-glow { box-shadow: 0 0 0 2px #875EF7, 0 2px 12px rgba(135,94,247,0.35); }
            .dark .logo-tile-glow { box-shadow: 0 0 0 2px #A685FF, 0 2px 12px rgba(166,133,255,0.35); }
            .logo-row { display: inline-flex; gap: 4px; align-items: center; }
            @keyframes fade-up { from { opacity: 0; transform: translateY(24px); } to { opacity: 1; transform: translateY(0); } }
            @keyframes fade-in { from { opacity: 0; } to { opacity: 1; } }
            .animate-fade-up { animation: fade-up 0.7s cubic-bezier(0.16, 1, 0.3, 1) forwards; }
            .reveal { opacity: 0; transform: translateY(24px); transition: opacity 0.7s cubic-bezier(0.16, 1, 0.3, 1), transform 0.7s cubic-bezier(0.16, 1, 0.3, 1); }
            .reveal.visible { opacity: 1; transform: translateY(0); }

            /* Game History styles */
            .gh-timeline { display: flex; gap: 6px; overflow-x: auto; padding-bottom: 8px; scrollbar-width: thin; }
            .gh-timeline::-webkit-scrollbar { height: 6px; }
            .gh-timeline::-webkit-scrollbar-thumb { background: rgba(135,94,247,0.3); border-radius: 3px; }
            .gh-timeline-item {
                flex: 0 0 auto; min-width: 80px; padding: 8px 10px; border-radius: 8px;
                background: rgba(255,255,255,0.5); border: 1px solid rgba(0,0,0,0.06);
                cursor: pointer; text-align: center; transition: all 0.2s;
            }
            .dark .gh-timeline-item { background: rgba(44,44,46,0.5); border-color: rgba(255,255,255,0.06); }
            .gh-timeline-item:hover { transform: translateY(-2px); box-shadow: 0 4px 12px rgba(0,0,0,0.08); }
            .gh-timeline-item.active { border-color: #875EF7; background: rgba(135,94,247,0.08); }
            .dark .gh-timeline-item.active { border-color: #A685FF; background: rgba(166,133,255,0.08); }
            .gh-board-wrap { display: flex; justify-content: center; }
            .gh-board { display: grid; grid-template-columns: repeat(15, 1fr); gap: 1.5px; background: var(--square-border); padding: 1.5px; border-radius: 6px; width: 100%; max-width: 560px; aspect-ratio: 1/1; box-shadow: 0 8px 32px rgba(0,0,0,0.08); }
            .dark .gh-board { box-shadow: 0 8px 32px rgba(0,0,0,0.25); }
            .gh-cell { display: flex; align-items: center; justify-content: center; font-size: clamp(5px, 1vw, 7px); font-weight: 700; position: relative; user-select: none; text-transform: uppercase; }
            .gh-cell[data-bonus="normal"] { background: var(--square-bg); }
            .gh-cell[data-bonus="tw"] { background: var(--tw); color: var(--text-on-tw); }
            .gh-cell[data-bonus="dw"] { background: var(--dw); color: var(--text-on-dw); }
            .gh-cell[data-bonus="tl"] { background: var(--tl); color: var(--text-on-tl); }
            .gh-cell[data-bonus="dl"] { background: var(--dl); color: var(--text-on-dl); }
            .gh-cell[data-bonus="star"] { background: var(--star); color: var(--text-on-star); }
            .gh-tile { position: absolute; inset: 1px; display: flex; align-items: center; justify-content: center; border-radius: 4px; background: var(--tile-bg); color: var(--tile-text); box-shadow: 0 1px 3px var(--tile-shadow); z-index: 2; }
            .gh-tile.new-tile { box-shadow: 0 0 0 2px #875EF7, 0 2px 8px rgba(135,94,247,0.3); }
            .dark .gh-tile.new-tile { box-shadow: 0 0 0 2px #A685FF, 0 2px 8px rgba(166,133,255,0.3); }
            .gh-tile-letter { font-size: clamp(8px, 1.8vw, 16px); font-weight: 700; }
            .gh-tile-score { position: absolute; bottom: 1px; right: 2px; font-size: clamp(4px, 0.8vw, 7px); font-weight: 600; opacity: 0.7; line-height: 1; }
            .gh-panel { background: rgba(255,255,255,0.5); border: 1px solid rgba(0,0,0,0.06); border-radius: 12px; padding: 16px; }
            .dark .gh-panel { background: rgba(44,44,46,0.5); border-color: rgba(255,255,255,0.06); }
            .gh-cand-row { display: flex; align-items: center; justify-content: space-between; padding: 6px 0; border-bottom: 1px solid rgba(0,0,0,0.06); }
            .dark .gh-cand-row { border-color: rgba(255,255,255,0.06); }
            .gh-cand-row:last-child { border-bottom: none; }
            .gh-badge { font-size: 10px; font-weight: 700; padding: 2px 8px; border-radius: 999px; }
            @media (max-width: 640px) {
                .board-cell { font-size: clamp(5px, 1.8vw, 7px); }
                .tile-letter { font-size: clamp(7px, 3vw, 14px); }
                .tile-score { font-size: clamp(4px, 1.2vw, 7px); }
            }
        </style>
    </head>
    <body class="bg-[#F5F5F7] text-[#1D1D1F] dark:bg-[#1C1C1F] dark:text-[#F5F5F7] antialiased">

        <!-- NAV -->
        <nav class="glass border-b border-[#D1D1D6]/30 dark:border-[#4D4D52]/30">
            <div class="max-w-7xl mx-auto px-5 sm:px-8 h-16 flex items-center justify-between">
                <a class="flex flex-col items-center leading-none">
                    <span class="text-[9px] font-semibold uppercase tracking-[0.15em] text-[#875EF7] dark:text-[#A685FF] mb-[1px]">Simulation Report</span>
                    <span class="logo-row">
                        <span class="logo-tile" style="--size:22px"><span class="letter">N</span><span class="score">1</span></span>
                        <span class="logo-tile" style="--size:22px"><span class="letter">I</span><span class="score">1</span></span>
                        <span class="logo-tile" style="--size:22px"><span class="letter">G</span><span class="score">2</span></span>
                        <span class="logo-tile" style="--size:22px"><span class="letter">E</span><span class="score">1</span></span>
                        <span class="logo-tile logo-tile-glow" style="--size:22px"><span class="letter">L</span><span class="score">1</span></span>
                    </span>
                </a>
                <div class="text-xs text-[#86868B] dark:text-[#98989D]">\(dateStr)</div>
            </div>
        </nav>

        <!-- HERO -->
        <section class="py-16 sm:py-20 hero-glow overflow-hidden">
            <div class="max-w-7xl mx-auto px-5 sm:px-8 text-center animate-fade-up">
                <h1 class="text-3xl sm:text-5xl font-bold tracking-tight mb-4">Game Simulation Report</h1>
                <p class="text-lg text-[#86868B] dark:text-[#98989D] max-w-2xl mx-auto">
                    \(totalTurns) turns · \(players.count) players · \(gameEndReason)
                </p>
            </div>
        </section>

        <!-- SCORES -->
        <section class="py-12">
            <div class="max-w-7xl mx-auto px-5 sm:px-8">
                <h2 class="text-2xl font-bold mb-8 reveal">Final Scores</h2>
                <div class="grid md:grid-cols-\(players.count) gap-4 sm:gap-6">
                    \(playerCardsHTML)
                </div>
            </div>
        </section>

        <!-- BOARD -->
        <section class="py-12">
            <div class="max-w-7xl mx-auto px-5 sm:px-8">
                <h2 class="text-2xl font-bold mb-8 reveal">Final Board</h2>
                <div class="flex justify-center reveal">
                    <div class="board-container">\(boardHTML)</div>
                </div>
                <div class="flex flex-wrap justify-center gap-6 mt-8 text-xs sm:text-sm text-[#86868B] dark:text-[#98989D] reveal">
                    <span class="flex items-center gap-2"><span class="w-3 h-3 rounded" style="background:var(--tw)"></span> Triple Word</span>
                    <span class="flex items-center gap-2"><span class="w-3 h-3 rounded" style="background:var(--dw)"></span> Double Word</span>
                    <span class="flex items-center gap-2"><span class="w-3 h-3 rounded" style="background:var(--tl)"></span> Triple Letter</span>
                    <span class="flex items-center gap-2"><span class="w-3 h-3 rounded" style="background:var(--dl)"></span> Double Letter</span>
                    <span class="flex items-center gap-2"><span class="w-3 h-3 rounded" style="background:var(--star)"></span> Center</span>
                </div>
            </div>
        </section>

        <!-- GAME HISTORY VIEWER -->
        <section class="py-12 bg-white/40 dark:bg-black/20">
            <div class="max-w-7xl mx-auto px-5 sm:px-8">
                <h2 class="text-2xl font-bold mb-6 reveal">Game History</h2>
                <p class="text-sm text-[#86868B] dark:text-[#98989D] mb-6 reveal">Click any turn to replay the board state and see move analysis.</p>

                <!-- Timeline -->
                <div class="gh-timeline reveal" id="timeline">
                    <!-- populated by JS -->
                </div>

                <div class="grid lg:grid-cols-3 gap-6 mt-6 reveal">
                    <!-- Replay Board -->
                    <div class="lg:col-span-2">
                        <div class="flex items-center justify-between mb-3">
                            <h3 class="text-lg font-semibold" id="replayTitle">Turn 1</h3>
                            <div class="flex gap-2">
                                <button onclick="prevTurn()" class="px-3 py-1.5 rounded-lg text-xs font-semibold bg-[#E8E8ED] dark:bg-[#2E2E33] hover:bg-[#D1D1D6] dark:hover:bg-[#4D4D52] transition-colors">← Prev</button>
                                <button onclick="nextTurn()" class="px-3 py-1.5 rounded-lg text-xs font-semibold bg-[#E8E8ED] dark:bg-[#2E2E33] hover:bg-[#D1D1D6] dark:hover:bg-[#4D4D52] transition-colors">Next →</button>
                            </div>
                        </div>
                        <div class="gh-board-wrap">
                            <div class="gh-board" id="replayBoard"></div>
                        </div>
                        <div class="flex flex-wrap justify-center gap-4 mt-4 text-xs text-[#86868B] dark:text-[#98989D]">
                            <span class="flex items-center gap-1.5"><span class="w-2.5 h-2.5 rounded" style="background:var(--tw)"></span> TW</span>
                            <span class="flex items-center gap-1.5"><span class="w-2.5 h-2.5 rounded" style="background:var(--dw)"></span> DW</span>
                            <span class="flex items-center gap-1.5"><span class="w-2.5 h-2.5 rounded" style="background:var(--tl)"></span> TL</span>
                            <span class="flex items-center gap-1.5"><span class="w-2.5 h-2.5 rounded" style="background:var(--dl)"></span> DL</span>
                            <span class="flex items-center gap-1.5"><span class="w-2.5 h-2.5 rounded" style="background:var(--star)"></span> ★</span>
                            <span class="flex items-center gap-1.5"><span class="w-2.5 h-2.5 rounded border border-[#875EF7]"></span> New tile</span>
                        </div>
                    </div>

                    <!-- Analysis Panel -->
                    <div>
                        <div class="gh-panel" id="analysisPanel">
                            <div id="analysisContent">
                                <p class="text-sm text-[#86868B] dark:text-[#98989D]">Select a turn to view move analysis.</p>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </section>

        <!-- DICTIONARY VALIDATION -->
        <section class="py-12">
            <div class="max-w-7xl mx-auto px-5 sm:px-8">
                <h2 class="text-2xl font-bold mb-8 reveal">Dictionary Validation</h2>
                <div class="reveal">
                    <div class="glass-card rounded-2xl p-6 sm:p-8 \(!invalidWords.isEmpty ? "border border-[#FF3B30]/30" : "border border-[#34C759]/30")">
                        <div class="flex items-center gap-3 mb-4">
                            <div class="w-10 h-10 rounded-full flex items-center justify-center text-xl" style="background: \(invalidWords.isEmpty ? "#34C759" : "#FF3B30")20; color: \(invalidWords.isEmpty ? "#34C759" : "#FF3B30")">
                                \(invalidWords.isEmpty ? "✅" : "❌")
                            </div>
                            <div>
                                <h3 class="text-lg font-bold">\(invalidWords.isEmpty ? "All Words Validated" : "\(invalidWords.count) Invalid Word(s) Found")</h3>
                                <p class="text-sm text-[#86868B] dark:text-[#98989D]">\(invalidWords.isEmpty ? "Every word played was found in CSW21" : "Some words were not found in CSW21")</p>
                            </div>
                        </div>
                        \(!invalidWords.isEmpty ? """
                        <div class="mt-4 overflow-x-auto">
                            <table class="w-full text-left text-sm">
                                <thead>
                                    <tr class="text-xs font-semibold uppercase tracking-wider text-[#86868B] dark:text-[#98989D]">
                                        <th class="py-2 px-3">Turn</th>
                                        <th class="py-2 px-3">Player</th>
                                        <th class="py-2 px-3">Invalid Word</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    \(invalidWords.map { item in
                                        "<tr class=\"border-b border-[#D1D1D6]/30 dark:border-[#4D4D52]/30\"><td class=\"py-2 px-3 font-mono\">\(item.turn)</td><td class=\"py-2 px-3\">\(item.player)</td><td class=\"py-2 px-3 font-bold text-[#FF3B30]\">\(item.word)</td></tr>"
                                    }.joined(separator: "\\n"))
                                </tbody>
                            </table>
                        </div>
                        """ : "")
                    </div>
                </div>
            </div>
        </section>

        <!-- STATS -->
        <section class="py-12 bg-white/40 dark:bg-black/20">
            <div class="max-w-7xl mx-auto px-5 sm:px-8">
                <h2 class="text-2xl font-bold mb-8 reveal">Statistics</h2>
                <div class="grid grid-cols-2 md:grid-cols-4 gap-4 reveal">
                    <div class="glass-card rounded-2xl p-6 text-center">
                        <div class="text-3xl font-bold gradient-text">\(totalTurns)</div>
                        <div class="text-sm text-[#86868B] dark:text-[#98989D] mt-1">Total Turns</div>
                    </div>
                    <div class="glass-card rounded-2xl p-6 text-center">
                        <div class="text-3xl font-bold gradient-text">\(plays.count)</div>
                        <div class="text-sm text-[#86868B] dark:text-[#98989D] mt-1">Words Played</div>
                    </div>
                    <div class="glass-card rounded-2xl p-6 text-center">
                        <div class="text-3xl font-bold gradient-text">\(exchanges.count)</div>
                        <div class="text-sm text-[#86868B] dark:text-[#98989D] mt-1">Exchanges</div>
                    </div>
                    <div class="glass-card rounded-2xl p-6 text-center">
                        <div class="text-3xl font-bold gradient-text">\(passes.count)</div>
                        <div class="text-sm text-[#86868B] dark:text-[#98989D] mt-1">Passes</div>
                    </div>
                    <div class="glass-card rounded-2xl p-6 text-center">
                        <div class="text-3xl font-bold gradient-text">\(totalScore)</div>
                        <div class="text-sm text-[#86868B] dark:text-[#98989D] mt-1">Total Points</div>
                    </div>
                    <div class="glass-card rounded-2xl p-6 text-center">
                        <div class="text-3xl font-bold gradient-text">\(bingos.count)</div>
                        <div class="text-sm text-[#86868B] dark:text-[#98989D] mt-1">Bingos</div>
                    </div>
                    <div class="glass-card rounded-2xl p-6 text-center">
                        <div class="text-3xl font-bold gradient-text">\(highestWord?.score ?? 0)</div>
                        <div class="text-sm text-[#86868B] dark:text-[#98989D] mt-1">Highest Single Play</div>
                    </div>
                    <div class="glass-card rounded-2xl p-6 text-center">
                        <div class="text-3xl font-bold gradient-text">\(highestWord?.words.first ?? "—")</div>
                        <div class="text-sm text-[#86868B] dark:text-[#98989D] mt-1">Highest Word</div>
                    </div>
                </div>
            </div>
        </section>

        <!-- TURN LOG -->
        <section class="py-12">
            <div class="max-w-7xl mx-auto px-5 sm:px-8">
                <h2 class="text-2xl font-bold mb-8 reveal">Turn Log</h2>
                <div class="glass-card rounded-2xl overflow-hidden reveal">
                    <div class="overflow-x-auto">
                        <table class="w-full text-left">
                            <thead>
                                <tr class="bg-[#E8E8ED]/50 dark:bg-[#2E2E33]/50 text-xs font-semibold uppercase tracking-wider text-[#86868B] dark:text-[#98989D]">
                                    <th class="py-3 px-4">#</th>
                                    <th class="py-3 px-4">Player</th>
                                    <th class="py-3 px-4">Action</th>
                                    <th class="py-3 px-4">Word(s)</th>
                                    <th class="py-3 px-4">Score</th>
                                    <th class="py-3 px-4">Rack</th>
                                </tr>
                            </thead>
                            <tbody>
                                \(turnHTML)
                            </tbody>
                        </table>
                    </div>
                </div>
                <p class="text-xs text-[#86868B] dark:text-[#98989D] mt-4 text-center">\(turnRecords.count) total actions recorded</p>
            </div>
        </section>

        <!-- FOOTER -->
        <footer class="border-t border-[#D1D1D6]/30 dark:border-[#4D4D52]/30 py-8">
            <div class="max-w-7xl mx-auto px-5 sm:px-8 flex items-center justify-center gap-3">
                <span class="logo-row gap-[2px]">
                    <span class="logo-tile" style="--size:16px"><span class="letter">N</span><span class="score">1</span></span>
                    <span class="logo-tile" style="--size:16px"><span class="letter">I</span><span class="score">1</span></span>
                    <span class="logo-tile" style="--size:16px"><span class="letter">G</span><span class="score">2</span></span>
                    <span class="logo-tile" style="--size:16px"><span class="letter">E</span><span class="score">1</span></span>
                    <span class="logo-tile logo-tile-glow" style="--size:16px"><span class="letter">L</span><span class="score">1</span></span>
                </span>
                <span class="text-xs text-[#86868B] dark:text-[#98989D]">Nigel Simulation Engine &copy; 2026</span>
            </div>
        </footer>

        <script>
            var SNAPS = [\(snapshotJSONs.joined(separator: ","))];
            var TURNS = [\(turnJSONs.joined(separator: ","))];
            var BONUS = {"tripleWord":"tw","doubleWord":"dw","tripleLetter":"tl","doubleLetter":"dl","center":"star","normal":"normal"};
            var BONUS_LABEL = {"tripleWord":"TW","doubleWord":"DW","tripleLetter":"TL","doubleLetter":"DL","center":"★","normal":""};

            var currentTurnIdx = 0;

            function bonusFor(r, c) {
                var corners = [[0,0],[0,7],[0,14],[7,0],[7,14],[14,0],[14,7],[14,14]];
                for (var i=0;i<corners.length;i++) if (corners[i][0]===r && corners[i][1]===c) return 'tw';
                if ((r===c || r===14-c) && (r===1||r===2||r===3||r===4||r===7) && r!==14 && c!==14 && r!==0 && c!==0) {
                    if (r===7 && c===7) return 'star';
                    if (r===1||r===2||r===3||r===4) return 'dw';
                }
                if ((r===1||r===2||r===3||r===4||r===7) && (c===1||c===2||c===3||c===4||c===7||c===10||c===11||c===12||c===13)) {
                    if (r===7 && c===7) return 'star';
                    if ((r===1&&c===5)||(r===1&&c===9)||(r===5&&c===1)||(r===5&&c===5)||(r===5&&c===9)||(r===5&&c===13)||(r===9&&c===1)||(r===9&&c===5)||(r===9&&c===9)||(r===9&&c===13)||(r===13&&c===5)||(r===13&&c===9)) return 'tl';
                    if ((r===0&&c===3)||(r===0&&c===11)||(r===2&&c===6)||(r===2&&c===8)||(r===3&&c===0)||(r===3&&c===7)||(r===3&&c===14)||(r===6&&c===2)||(r===6&&c===6)||(r===6&&c===8)||(r===6&&c===12)||(r===7&&c===3)||(r===7&&c===11)||(r===8&&c===2)||(r===8&&c===6)||(r===8&&c===8)||(r===8&&c===12)||(r===11&&c===0)||(r===11&&c===7)||(r===11&&c===14)||(r===12&&c===6)||(r===12&&c===8)||(r===14&&c===3)||(r===14&&c===11)) return 'dl';
                    if ((r===1&&c===1)||(r===2&&c===2)||(r===3&&c===3)||(r===4&&c===4)||(r===1&&c===13)||(r===2&&c===12)||(r===3&&c===11)||(r===4&&c===10)||(r===10&&c===4)||(r===11&&c===3)||(r===12&&c===2)||(r===13&&c===1)||(r===10&&c===10)||(r===11&&c===11)||(r===12&&c===12)||(r===13&&c===13)) return 'dw';
                }
                if (r===7 && c===7) return 'star';
                return 'normal';
            }

            function buildBoard(turnIdx) {
                var snap = SNAPS[turnIdx] || {tiles:[]};
                var tiles = snap.tiles || [];
                var tileMap = {};
                for (var i=0;i<tiles.length;i++) {
                    var k = tiles[i].row + ',' + tiles[i].col;
                    tileMap[k] = tiles[i];
                }
                var html = '';
                for (var r=0;r<15;r++) {
                    for (var c=0;c<15;c++) {
                        var b = bonusFor(r,c);
                        var label = BONUS_LABEL[b] || '';
                        var k = r + ',' + c;
                        var tile = tileMap[k];
                        var tileHTML = '';
                        if (tile) {
                            var cls = tile.isNew ? 'gh-tile new-tile' : 'gh-tile';
                            var letter = tile.isBlank ? '?' : tile.letter;
                            tileHTML = '<div class="'+cls+'"><span class="gh-tile-letter">'+letter+'</span><span class="gh-tile-score">'+tile.score+'</span></div>';
                        }
                        html += '<div class="gh-cell" data-bonus="'+b+'">'+label+tileHTML+'</div>';
                    }
                }
                return html;
            }

            function renderAnalysis(turnIdx) {
                var turn = TURNS[turnIdx];
                var snap = SNAPS[turnIdx] || {};
                if (!turn) return;
                var actionColor = turn.action === 'play' ? '#34C759' : turn.action === 'exchange' ? '#FF9500' : '#8E8E93';
                var actionLabel = turn.action.toUpperCase();
                var words = turn.words.length ? turn.words.join(', ') : '—';
                var bingo = turn.isBingo ? '<span class="gh-badge ml-2" style="background:#FF3B3020;color:#FF3B30">BINGO</span>' : '';
                var candHTML = '';
                if (turn.candidateMoves && turn.candidateMoves.length > 0) {
                    candHTML += '<h4 class="text-sm font-bold mt-4 mb-2">Candidate Moves</h4>';
                    candHTML += '<div style="max-height:240px;overflow-y:auto;">';
                    turn.candidateMoves.slice(0,20).forEach(function(c) {
                        var chosen = (c.word === words && c.score === turn.score) ? '<span class="gh-badge" style="background:#34C75920;color:#34C759;margin-left:8px;">Chosen</span>' : '';
                        candHTML += '<div class="gh-cand-row"><span class="font-semibold text-sm">'+c.word+chosen+'</span><span class="text-sm font-mono text-[#86868B] dark:text-[#98989D]">'+c.score+' pts</span></div>';
                    });
                    candHTML += '</div>';
                    if (turn.candidateMoves.length > 20) candHTML += '<p class="text-xs text-[#86868B] dark:text-[#98989D] mt-1">'+(turn.candidateMoves.length-20)+' more candidates...</p>';
                }
                var moveQuality = '';
                if (turn.action === 'play' && turn.candidateMoves && turn.candidateMoves.length > 1) {
                    var best = turn.candidateMoves[0].score;
                    var ratio = best > 0 ? (turn.score / best) : 1;
                    var pct = Math.round(ratio * 100);
                    var qColor = ratio >= 0.95 ? '#34C759' : ratio >= 0.7 ? '#FF9500' : '#FF3B30';
                    moveQuality = '<div class="mt-3"><span class="text-xs font-semibold uppercase tracking-wider text-[#86868B] dark:text-[#98989D]">Move Quality</span><div class="flex items-center gap-2 mt-1"><div style="flex:1;height:6px;background:rgba(0,0,0,0.08);border-radius:3px;overflow:hidden;"><div style="width:'+pct+'%;height:100%;background:'+qColor+';"></div></div><span class="text-xs font-bold" style="color:'+qColor+'">'+pct+'%</span></div><p class="text-xs text-[#86868B] dark:text-[#98989D] mt-1">'+turn.score+' / best possible '+best+'</p></div>';
                }
                document.getElementById('analysisContent').innerHTML = `
                    <div class="flex items-center gap-2 mb-3">
                        <span class="text-xs font-bold px-2 py-0.5 rounded-full" style="background:${actionColor}20;color:${actionColor}">${actionLabel}</span>
                        <span class="text-sm font-semibold">${turn.playerName}</span>
                        ${bingo}
                    </div>
                    <div class="space-y-2 text-sm">
                        <div><span class="text-[#86868B] dark:text-[#98989D]">Words:</span> <span class="font-medium">${words}</span></div>
                        <div><span class="text-[#86868B] dark:text-[#98989D]">Score:</span> <span class="font-bold gradient-text">${turn.action==="play"?"+"+turn.score:"—"}</span></div>
                        <div><span class="text-[#86868B] dark:text-[#98989D]">Rack:</span> <span class="font-mono">${turn.rackBefore}</span></div>
                    </div>
                    ${moveQuality}${candHTML}
                `;
            }

            function selectTurn(idx) {
                currentTurnIdx = idx;
                document.getElementById('replayBoard').innerHTML = buildBoard(idx);
                var turn = TURNS[idx];
                document.getElementById('replayTitle').textContent = 'Turn ' + (turn ? turn.turnNumber : idx+1);
                renderAnalysis(idx);
                // Update timeline active state
                var items = document.querySelectorAll('.gh-timeline-item');
                items.forEach(function(el, i) { el.classList.toggle('active', i === idx); });
                if (items[idx]) items[idx].scrollIntoView({ behavior: 'smooth', block: 'nearest', inline: 'center' });
            }

            function prevTurn() { if (currentTurnIdx > 0) selectTurn(currentTurnIdx - 1); }
            function nextTurn() { if (currentTurnIdx < TURNS.length - 1) selectTurn(currentTurnIdx + 1); }

            function initTimeline() {
                var container = document.getElementById('timeline');
                var html = '';
                for (var i=0;i<TURNS.length;i++) {
                    var t = TURNS[i];
                    var color = t.action === 'play' ? '#34C759' : t.action === 'exchange' ? '#FF9500' : '#8E8E93';
                    html += '<div class="gh-timeline-item" onclick="selectTurn('+i+')">';
                    html += '<div class="text-xs font-bold" style="color:'+color+'">'+t.action.toUpperCase()+'</div>';
                    html += '<div class="text-sm font-semibold mt-0.5">T'+t.turnNumber+'</div>';
                    html += '<div class="text-[10px] text-[#86868B] dark:text-[#98989D] mt-0.5">'+t.playerName+'</div>';
                    if (t.action === 'play') html += '<div class="text-xs font-bold mt-0.5" style="color:'+color+'">+'+t.score+'</div>';
                    html += '</div>';
                }
                container.innerHTML = html;
            }

            // Keyboard nav
            document.addEventListener('keydown', function(e) {
                if (e.key === 'ArrowLeft') prevTurn();
                if (e.key === 'ArrowRight') nextTurn();
            });

            // Init
            initTimeline();
            selectTurn(0);

            (function scrollReveal() {
                var observer = new IntersectionObserver(function(entries) {
                    entries.forEach(function(entry) {
                        if (entry.isIntersecting) { entry.target.classList.add('visible'); observer.unobserve(entry.target); }
                    });
                }, { threshold: 0.1, rootMargin: '0px 0px -40px 0px' });
                document.querySelectorAll('.reveal').forEach(function(el) { observer.observe(el); });
            })();
        </script>
    </body>
    </html>
    """

    let outputPath = "/Volumes/SKEPTA/Swift UI Scrabble Game/ScrabbleMac/build/simulation_report.html"
    do {
        try html.write(toFile: outputPath, atomically: true, encoding: .utf8)
        print("\n📄 HTML report written to: \(outputPath)")
    } catch {
        print("\n⚠️ Could not write HTML report: \(error)")
    }
}

// Helper for string repetition
extension String {
    static func * (lhs: String, rhs: Int) -> String {
        return String(repeating: lhs, count: rhs)
    }
}

simulateMultipleGames(count: 5)