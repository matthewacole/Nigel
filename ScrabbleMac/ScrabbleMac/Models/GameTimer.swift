import Foundation

struct GameTimer {
    var timeBankPerPlayer: TimeInterval = 1500
    var increment: TimeInterval = 0
    var currentPlayerRemainingTime: TimeInterval = 1500
    var isTimerEnabled: Bool = false
    var lastMoveTimestamp: Date?

    var formattedRemainingTime: String {
        let minutes = Int(currentPlayerRemainingTime) / 60
        let seconds = Int(currentPlayerRemainingTime) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }

    mutating func startTurn() {
        lastMoveTimestamp = Date()
    }

    mutating func endTurn() {
        guard let last = lastMoveTimestamp else { return }
        let elapsed = Date().timeIntervalSince(last)
        currentPlayerRemainingTime = max(0, currentPlayerRemainingTime - elapsed)
        currentPlayerRemainingTime += increment
        lastMoveTimestamp = nil
    }

    func isTimeExpired() -> Bool {
        isTimerEnabled && currentPlayerRemainingTime <= 0
    }
}