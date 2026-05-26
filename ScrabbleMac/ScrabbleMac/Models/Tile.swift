import Foundation

struct Tile: Identifiable, Equatable, Hashable {
    let id: UUID
    let letter: Character
    let score: Int

    init(letter: Character, id: UUID = UUID()) {
        self.id = id
        self.letter = letter
        self.score = Constants.tileDistribution[letter]?.score ?? 0
    }

    var displayLetter: String {
        String(letter)
    }

    static func == (lhs: Tile, rhs: Tile) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

extension Tile: Codable {
    enum CodingKeys: String, CodingKey {
        case id, letter, score
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        let letterString = try container.decode(String.self, forKey: .letter)
        letter = letterString.first ?? "?"
        score = try container.decode(Int.self, forKey: .score)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(String(letter), forKey: .letter)
        try container.encode(score, forKey: .score)
    }
}
