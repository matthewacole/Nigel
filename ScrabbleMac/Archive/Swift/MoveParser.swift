import Foundation

struct MoveParser {
    struct ParsedMove {
        let position: String
        let direction: MoveDirection
        let word: String
        let score: Int
        let equity: Double
    }

    static func parseMoveList(_ output: String) -> [ParsedMove] {
        var moves: [ParsedMove] = []
        let lines = output.components(separatedBy: .newlines)

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { continue }

            let parsed = parseMoveLine(trimmed)
            if let move = parsed {
                moves.append(move)
            }
        }

        return moves
    }

    static func parseMoveLine(_ line: String) -> ParsedMove? {
        var parts = line.split(separator: " ").map { $0.trimmingCharacters(in: .whitespaces) }
        guard parts.count >= 2 else { return nil }

        // Strip leading index like "1:" or "1"
        if let first = parts.first, first.hasSuffix(":") || Int(first) != nil {
            parts.removeFirst()
            guard parts.count >= 2 else { return nil }
        }

        let position = parts[0]

        // Validate position format: must be like "8D" or "D8" (number+letter or letter+number)
        guard isValidPosition(position) else { return nil }

        // MAGPIE "human-readable" format (default):
        //   N:  8D  HELLO   LV AE   24   1.23
        // In this format, position is parts[0], word is parts[1], score is near the end
        //
        // MAGPIE UCGI format (if we used it):
        //   8d HELLO 66 66.00
        //
        // We parse the human-readable format:
        // - parts[0] = position (e.g. "8D")
        // - parts[1] = word (e.g. "HELLO")
        // - remaining parts may contain "LV", leave, score, equity
        // - score is typically the second-to-last numeric field
        // - equity is the last numeric field

        let word = parts[1]
        let direction: MoveDirection = position.first?.isLetter ?? true ? .horizontal : .vertical

        // Try to find score and equity from the end of the line
        var score: Int? = nil
        var equity: Double? = nil

        // Look from the end for two consecutive numeric tokens (score, then equity)
        var numericTokens: [(index: Int, value: Double)] = []
        for (idx, part) in parts.enumerated() {
            if let val = Double(part) {
                numericTokens.append((idx, val))
            }
        }

        if numericTokens.count >= 2 {
            // Last is equity (floating), second-to-last is score
            score = Int(numericTokens[numericTokens.count - 2].value)
            equity = numericTokens.last!.value
        } else if numericTokens.count == 1 {
            score = Int(numericTokens[0].value)
            equity = Double(score!)
        } else {
            score = 0
            equity = 0.0
        }

        return ParsedMove(position: position, direction: direction, word: word, score: score ?? 0, equity: equity ?? 0.0)
    }

    static func moveFromParsed(_ parsed: ParsedMove, board: [[BoardSquare]], rack: [Tile]) -> Move? {
        let (row, col) = parsePosition(parsed.position)
        guard row >= 0, row < Constants.boardSize, col >= 0, col < Constants.boardSize else { return nil }

        var placedTiles: [PlacedTile] = []
        var rackCopy = rack

        if parsed.direction == .horizontal {
            var currentCol = col
            for char in parsed.word {
                if currentCol >= Constants.boardSize { return nil }
                if board[row][currentCol].tile != nil {
                    currentCol += 1
                    continue
                }
                if let tileIndex = rackCopy.firstIndex(where: { $0.letter == char || $0.isBlank }) {
                    let tile = rackCopy.remove(at: tileIndex)
                    let blankLetter: Character? = tile.isBlank ? char : nil
                    placedTiles.append(PlacedTile(tile: tile, row: row, col: currentCol, isBlankLetter: blankLetter))
                } else {
                    return nil
                }
                currentCol += 1
            }
        } else {
            var currentRow = row
            for char in parsed.word {
                if currentRow >= Constants.boardSize { return nil }
                if board[currentRow][col].tile != nil {
                    currentRow += 1
                    continue
                }
                if let tileIndex = rackCopy.firstIndex(where: { $0.letter == char || $0.isBlank }) {
                    let tile = rackCopy.remove(at: tileIndex)
                    let blankLetter: Character? = tile.isBlank ? char : nil
                    placedTiles.append(PlacedTile(tile: tile, row: currentRow, col: col, isBlankLetter: blankLetter))
                } else {
                    return nil
                }
                currentRow += 1
            }
        }

        return Move(tiles: placedTiles, direction: parsed.direction, score: parsed.score, wordsFormed: [parsed.word], isBingo: placedTiles.count == Constants.rackSize)
    }

    private static func isValidPosition(_ position: String) -> Bool {
        // Position must be like "8D" (number followed by letter) or "D8" (letter followed by number)
        let upper = position.uppercased()
        guard upper.count >= 2 else { return false }
        var hasNumber = false
        var hasLetter = false
        for char in upper {
            if char.isNumber { hasNumber = true }
            else if char.isLetter { hasLetter = true }
            else { return false }
        }
        return hasNumber && hasLetter
    }

    private static func parsePosition(_ position: String) -> (row: Int, col: Int) {
        let upper = position.uppercased()
        var numbers = ""
        var letters = ""
        for char in upper {
            if char.isNumber { numbers.append(char) }
            else if char.isLetter { letters.append(char) }
        }

        guard let rowNum = Int(numbers), !letters.isEmpty else { return (-1, -1) }
        let colNum = letterToNumber(letters)
        guard colNum >= 0 else { return (-1, -1) }

        // MAGPIE uses 1-indexed rows
        return (rowNum - 1, colNum)
    }

    private static func letterToNumber(_ letters: String) -> Int {
        var result = 0
        for char in letters {
            guard let ascii = char.asciiValue, ascii >= 65, ascii <= 90 else { return -1 }
            result = result * 26 + Int(ascii - 65)
        }
        return result
    }
}