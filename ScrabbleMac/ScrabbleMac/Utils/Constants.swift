import SwiftUI

enum Constants {
    static let boardSize = 15
    static let rackSize = 7
    static let totalTiles = 98
    static let bingoBonus = 50
    static let maxPlayers = 4
    static let aiThinkTimeRange: ClosedRange<Double> = 0.8...2.5

    static func bonusTypeFor(row: Int, col: Int) -> BonusType {
        let r = row
        let c = col

        if r == 7 && c == 7 { return .center }

        let tripleWordPositions: Set<String> = [
            "0,0", "0,7", "0,14", "7,0", "7,14", "14,0", "14,7", "14,14"
        ]
        if tripleWordPositions.contains("\(r),\(c)") { return .tripleWord }

        let doubleWordPositions: Set<String> = [
            "1,1", "2,2", "3,3", "4,4", "10,10", "11,11", "12,12", "13,13",
            "1,13", "2,12", "3,11", "4,10", "10,4", "11,3", "12,2", "13,1"
        ]
        if doubleWordPositions.contains("\(r),\(c)") { return .doubleWord }

        let tripleLetterPositions: Set<String> = [
            "1,5", "1,9", "5,1", "5,5", "5,9", "5,13",
            "9,1", "9,5", "9,9", "9,13", "13,5", "13,9"
        ]
        if tripleLetterPositions.contains("\(r),\(c)") { return .tripleLetter }

        let doubleLetterPositions: Set<String> = [
            "0,3", "0,11", "2,6", "2,8", "3,0", "3,7", "3,14",
            "6,2", "6,6", "6,8", "6,12", "7,3", "7,11",
            "8,2", "8,6", "8,8", "8,12", "11,0", "11,7", "11,14",
            "12,6", "12,8", "14,3", "14,11"
        ]
        if doubleLetterPositions.contains("\(r),\(c)") { return .doubleLetter }

        return .normal
    }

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

    static let allLetters: [Character] = [
        "A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M",
        "N", "O", "P", "Q", "R", "S", "T", "U", "V", "W", "X", "Y", "Z"
    ]

    static let vowels: Set<Character> = ["A", "E", "I", "O", "U"]
}