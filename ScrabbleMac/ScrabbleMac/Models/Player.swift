import Foundation
import Combine

struct Player: Identifiable, Equatable, Codable {
    let id: UUID
    var name: String
    let type: PlayerType
    let difficulty: Difficulty?
    var score: Int
    var rack: [Tile]
    var consecutivePasses: Int

    init(id: UUID = UUID(), name: String, type: PlayerType, difficulty: Difficulty? = nil, score: Int = 0, rack: [Tile] = [], consecutivePasses: Int = 0) {
        self.id = id
        self.name = name
        self.type = type
        self.difficulty = difficulty
        self.score = score
        self.rack = rack
        self.consecutivePasses = consecutivePasses
    }

    var isHuman: Bool { type == .human }
    var isComputer: Bool { type == .computer }
    var rackCount: Int { rack.count }

    func rackString() -> String {
        rack.map { String($0.letter) }.joined()
    }

    func rackValue() -> Int {
        rack.reduce(0) { $0 + $1.score }
    }
}