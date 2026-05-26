import Foundation

struct CGPEncoder {
    /// Encodes game state to CGP string for MAGPIE.
    /// Since Nigel is a 2-player game, we always output exactly 2 racks and 2 scores.
    /// The 4th field is consecutive zeros (always 0), not a turn index.
    static func encode(gameState: GameState) -> String {
        var rows: [String] = []
        for row in gameState.board {
            var rowStr = ""
            var emptyCount = 0
            for square in row {
                if let tile = square.tile {
                    if emptyCount > 0 {
                        rowStr += "\(emptyCount)"
                        emptyCount = 0
                    }
                    // Blanks output their assigned letter
                    rowStr += String(tile.letter)
                } else {
                    emptyCount += 1
                }
            }
            if emptyCount > 0 {
                rowStr += "\(emptyCount)"
            }
            if rowStr.isEmpty {
                rowStr = "\(Constants.boardSize)"
            }
            rows.append(rowStr)
        }

        let boardStr = rows.joined(separator: "/")

        // MAGPIE requires exactly 2 racks and 2 scores.
        let player0 = gameState.players[0]
        let player1 = gameState.players[1]

        let racksStr = "\(player0.rackString())/\(player1.rackString())"
        let scoresStr = "\(player0.score)/\(player1.score)"

        // 4th field: consecutive zeros (always 0 for fresh CGP loads)
        let consecutiveZeros = 0

        return "\(boardStr) \(racksStr) \(scoresStr) \(consecutiveZeros)"
    }
}
