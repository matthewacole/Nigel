import Foundation
import Combine

enum GamePhase: String, Equatable, Codable {
    case setup
    case playing
    case gameOver
}

enum TurnAction: Equatable {
    case play(Move)
    case exchange([Tile])
    case pass
}

struct TileBag: Codable, Equatable {
    static func == (lhs: TileBag, rhs: TileBag) -> Bool {
        lhs.tiles.map(\.id) == rhs.tiles.map(\.id)
    }
    private(set) var tiles: [Tile]

    init() {
        var allTiles: [Tile] = []
        for (letter, info) in Constants.tileDistribution {
            for _ in 0..<info.count {
                allTiles.append(Tile(letter: letter))
            }
        }
        self.tiles = allTiles.shuffled()
    }

    init(tiles: [Tile]) {
        self.tiles = tiles
    }

    var isEmpty: Bool { tiles.isEmpty }
    var count: Int { tiles.count }

    mutating func draw(count: Int) -> [Tile] {
        let drawCount = min(count, tiles.count)
        let drawn = Array(tiles.prefix(drawCount))
        tiles.removeFirst(drawCount)
        return drawn
    }

    mutating func returnTiles(_ returned: [Tile]) {
        tiles.append(contentsOf: returned)
        tiles.shuffle()
    }
}

struct GameState: Equatable, Codable {
    var board: [[BoardSquare]]
    var players: [Player]
    var currentPlayerIndex: Int
    var bag: TileBag
    var moveHistory: [RecordedMove]
    var boardSnapshots: [[[BoardSquare]]]
    var phase: GamePhase
    var turnNumber: Int

    struct RecordedMove: Equatable, Codable {
        let playerIndex: Int
        let action: TurnActionRecord
        let scoreGained: Int
        let turnNumber: Int

        init(playerIndex: Int, action: TurnActionRecord, scoreGained: Int, turnNumber: Int) {
            self.playerIndex = playerIndex
            self.action = action
            self.scoreGained = scoreGained
            self.turnNumber = turnNumber
        }
    }

    enum TurnActionRecord: Equatable, Codable {
        case play(word: String, score: Int)
        case exchange(tileCount: Int)
        case pass
    }

    init() {
        self.board = BoardSquare.createStandardBoard()
        self.players = []
        self.currentPlayerIndex = 0
        self.bag = TileBag()
        self.moveHistory = []
        self.boardSnapshots = []
        self.phase = .setup
        self.turnNumber = 0
    }

    var currentPlayer: Player {
        get { players[currentPlayerIndex] }
        set { players[currentPlayerIndex] = newValue }
    }

    var isFirstMove: Bool {
        board[Constants.startingSquare.row][Constants.startingSquare.col].tile == nil
    }

    func boardSquare(at row: Int, col: Int) -> BoardSquare {
        guard row >= 0, row < Constants.boardSize, col >= 0, col < Constants.boardSize else {
            return BoardSquare(row: row, col: col)
        }
        return board[row][col]
    }
}