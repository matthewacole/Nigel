import Foundation

enum BonusType: String, CaseIterable, Codable {
    case normal
    case doubleLetter
    case doubleWord
    case tripleLetter
    case tripleWord
    case center

    var displayText: String {
        switch self {
        case .normal: return ""
        case .doubleLetter: return "DL"
        case .doubleWord: return "DW"
        case .tripleLetter: return "TL"
        case .tripleWord: return "TW"
        case .center: return "★"
        }
    }

    var scoreMultiplier: (letter: Int, word: Int) {
        switch self {
        case .normal: return (1, 1)
        case .doubleLetter: return (2, 1)
        case .doubleWord: return (1, 2)
        case .tripleLetter: return (3, 1)
        case .tripleWord: return (1, 3)
        case .center: return (1, 2)
        }
    }

    var isWordBonus: Bool {
        self == .doubleWord || self == .tripleWord || self == .center
    }

    var isLetterBonus: Bool {
        self == .doubleLetter || self == .tripleLetter
    }
}

struct BoardSquare: Identifiable, Equatable, Codable {
    let id: UUID
    let row: Int
    let col: Int
    let bonus: BonusType
    var tile: Tile?

    init(row: Int, col: Int, bonus: BonusType = .normal, tile: Tile? = nil, id: UUID = UUID()) {
        self.id = id
        self.row = row
        self.col = col
        self.bonus = bonus
        self.tile = tile
    }

    var hasTile: Bool { tile != nil }
    var isEmpty: Bool { tile == nil }

    static func createStandardBoard() -> [[BoardSquare]] {
        var board: [[BoardSquare]] = []
        for row in 0..<Constants.boardSize {
            var rowSquares: [BoardSquare] = []
            for col in 0..<Constants.boardSize {
                let bonus = Constants.bonusTypeFor(row: row, col: col)
                rowSquares.append(BoardSquare(row: row, col: col, bonus: bonus))
            }
            board.append(rowSquares)
        }
        return board
    }
}