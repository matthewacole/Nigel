import Foundation
import SwiftUI

enum AppAppearance: String, CaseIterable, Identifiable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"

    var id: String { rawValue }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    var nsAppearanceName: NSAppearance.Name? {
        switch self {
        case .system: return nil
        case .light: return .aqua
        case .dark: return .darkAqua
        }
    }
}

class GameSettings: ObservableObject {
    @Published var animationSpeed: Double = 1.0
    @Published var showBoardCoordinates: Bool = true
    @Published var confirmTurnSubmission: Bool = true
    @Published var highlightValidWords: Bool = true
    @Published var soundEnabled: Bool = true
    @Published var appearance: AppAppearance = .system
    @Published var autoRecallOnInvalid: Bool = false
    @Published var soundVolume: Double = 1.0

    @AppStorage("animationSpeed") private var storedAnimationSpeed: Double = 1.0
    @AppStorage("showBoardCoordinates") private var storedShowBoardCoordinates: Bool = true
    @AppStorage("confirmTurnSubmission") private var storedConfirmTurn: Bool = true
    @AppStorage("highlightValidWords") private var storedHighlightValid: Bool = true
    @AppStorage("soundEnabled") private var storedSoundEnabled: Bool = true
    @AppStorage("appAppearance") private var storedAppearance: String = AppAppearance.system.rawValue
    @AppStorage("autoRecallOnInvalid") private var storedAutoRecall: Bool = false
    @AppStorage("soundVolume") private var storedVolume: Double = 1.0

    init() {
        animationSpeed = storedAnimationSpeed
        showBoardCoordinates = storedShowBoardCoordinates
        confirmTurnSubmission = storedConfirmTurn
        highlightValidWords = storedHighlightValid
        soundEnabled = storedSoundEnabled
        appearance = AppAppearance(rawValue: storedAppearance) ?? .system
        autoRecallOnInvalid = storedAutoRecall
        soundVolume = storedVolume
    }

    func save() {
        storedAnimationSpeed = animationSpeed
        storedShowBoardCoordinates = showBoardCoordinates
        storedConfirmTurn = confirmTurnSubmission
        storedHighlightValid = highlightValidWords
        storedSoundEnabled = soundEnabled
        storedAppearance = appearance.rawValue
        storedAutoRecall = autoRecallOnInvalid
        storedVolume = soundVolume
    }
}