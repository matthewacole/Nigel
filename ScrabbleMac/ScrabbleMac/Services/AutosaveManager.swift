import Foundation

class AutosaveManager {
    static let shared = AutosaveManager()

    private let savesDirectory: URL
    private let currentGameFile: URL

    private init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        savesDirectory = appSupport.appendingPathComponent("Nigel/saves", isDirectory: true)
        currentGameFile = savesDirectory.appendingPathComponent("current_game.json")
    }

    func saveGame(_ state: GameState) throws {
        let fileManager = FileManager.default
        if !fileManager.fileExists(atPath: savesDirectory.path) {
            try fileManager.createDirectory(at: savesDirectory, withIntermediateDirectories: true)
        }

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(state)
        try data.write(to: currentGameFile)
    }

    func loadGame() throws -> GameState? {
        let fileManager = FileManager.default
        guard fileManager.fileExists(atPath: currentGameFile.path) else { return nil }

        let data = try Data(contentsOf: currentGameFile)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(GameState.self, from: data)
    }

    func deleteSavedGame() throws {
        let fileManager = FileManager.default
        if fileManager.fileExists(atPath: currentGameFile.path) {
            try fileManager.removeItem(at: currentGameFile)
        }
    }

    func hasSavedGame() -> Bool {
        return FileManager.default.fileExists(atPath: currentGameFile.path)
    }

    func exportGameAsGCG(_ state: GameState) -> String {
        var gcg = "#NIGEL_GAME\n"
        gcg += "#DATE \(Date().ISO8601Format())\n"

        for player in state.players {
            gcg += "#PLAYER\(state.players.firstIndex(where: { $0.id == player.id })! + 1) \(player.name)\n"
        }

        for move in state.moveHistory {
            let playerName = state.players[move.playerIndex].name
            switch move.action {
            case .play(let word, let score):
                gcg += ">\(playerName): \(word) +\(score)\n"
            case .exchange(let count):
                gcg += ">\(playerName): -\(count)\n"
            case .pass:
                gcg += ">\(playerName): -\n"
            }
        }

        return gcg
    }
}