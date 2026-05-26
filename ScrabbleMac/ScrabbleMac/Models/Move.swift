import Foundation

enum MoveDirection: String, Codable, CaseIterable {
    case horizontal
    case vertical
}

struct PlacedTile: Equatable, Codable {
    let tile: Tile
    let row: Int
    let col: Int

    init(tile: Tile, row: Int, col: Int) {
        self.tile = tile
        self.row = row
        self.col = col
    }
}

struct Move: Equatable, Codable {
    let tiles: [PlacedTile]
    let direction: MoveDirection
    let score: Int
    let wordsFormed: [String]
    let isBingo: Bool

    var startRow: Int { tiles.map(\.row).min() ?? 0 }
    var startCol: Int { tiles.map(\.col).min() ?? 0 }
    var tileCount: Int { tiles.count }

    static func empty() -> Move {
        Move(tiles: [], direction: .horizontal, score: 0, wordsFormed: [], isBingo: false)
    }

    var isEmpty: Bool { tiles.isEmpty }
}