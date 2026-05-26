import Foundation
import SwiftUI

enum PlayerType: String, Codable, CaseIterable {
    case human
    case computer
}

enum Difficulty: String, Codable, CaseIterable, Identifiable {
    case beginner
    case intermediate
    case expert

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .beginner: return "Beginner"
        case .intermediate: return "Intermediate"
        case .expert: return "Expert"
        }
    }

    var aiName: String {
        switch self {
        case .beginner: return "Beginner Bob"
        case .intermediate: return "Intermediate Ivy"
        case .expert: return "Expert Nigel"
        }
    }

    var color: Color {
        switch self {
        case .beginner: return Color.aiGreen
        case .intermediate: return Color.aiPurple
        case .expert: return Color.tripleWordColor
        }
    }

    var iconSymbol: String {
        switch self {
        case .beginner, .intermediate: return "circle.grid.2x2.fill"
        case .expert: return "wand.and.stars"
        }
    }
}
