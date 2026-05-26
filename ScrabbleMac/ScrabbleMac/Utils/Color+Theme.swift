import SwiftUI

extension Color {
    static func adaptive(light: Color, dark: Color) -> Color {
        Color(NSColor(name: nil) { appearance in
            switch appearance.bestMatch(from: [.darkAqua, .aqua]) {
            case .darkAqua:
                return NSColor(dark)
            default:
                return NSColor(light)
            }
        })
    }

    static let boardBackground = adaptive(
        light: Color(red: 0.96, green: 0.96, blue: 0.97),
        dark: Color(red: 0.11, green: 0.11, blue: 0.12)
    )

    static let tileBackground = adaptive(
        light: Color(red: 1.0, green: 1.0, blue: 0.97),
        dark: Color(red: 0.22, green: 0.22, blue: 0.24)
    )

    static let tileText = adaptive(
        light: Color(red: 0.15, green: 0.15, blue: 0.17),
        dark: Color(red: 0.95, green: 0.95, blue: 0.97)
    )

    static let squareBackground = adaptive(
        light: Color(red: 0.91, green: 0.91, blue: 0.93),
        dark: Color(red: 0.18, green: 0.18, blue: 0.20)
    )

    static let squareBorder = adaptive(
        light: Color(red: 0.82, green: 0.82, blue: 0.84),
        dark: Color(red: 0.30, green: 0.30, blue: 0.32)
    )

    static let aiPurple = adaptive(
        light: Color(red: 0.53, green: 0.37, blue: 0.97),
        dark: Color(red: 0.65, green: 0.52, blue: 1.0)
    )

    static let aiBlue = adaptive(
        light: Color(red: 0.35, green: 0.67, blue: 0.98),
        dark: Color(red: 0.45, green: 0.75, blue: 1.0)
    )

    static let aiPink = adaptive(
        light: Color(red: 1.0, green: 0.45, blue: 0.72),
        dark: Color(red: 1.0, green: 0.55, blue: 0.78)
    )

    static let aiGreen = adaptive(
        light: Color(red: 0.35, green: 0.85, blue: 0.55),
        dark: Color(red: 0.45, green: 0.90, blue: 0.65)
    )

    static let tripleWordColor = adaptive(
        light: Color(red: 0.85, green: 0.28, blue: 0.28),
        dark: Color(red: 0.65, green: 0.22, blue: 0.22)
    )

    static let doubleWordColor = adaptive(
        light: Color(red: 0.90, green: 0.55, blue: 0.55),
        dark: Color(red: 0.55, green: 0.30, blue: 0.30)
    )

    static let tripleLetterColor = adaptive(
        light: Color(red: 0.35, green: 0.67, blue: 0.90),
        dark: Color(red: 0.25, green: 0.50, blue: 0.70)
    )

    static let doubleLetterColor = adaptive(
        light: Color(red: 0.70, green: 0.83, blue: 0.95),
        dark: Color(red: 0.35, green: 0.50, blue: 0.60)
    )

    static let centerStarColor = adaptive(
        light: Color(red: 0.53, green: 0.37, blue: 0.97),
        dark: Color(red: 0.65, green: 0.52, blue: 1.0)
    )

    static let accentGradient = Gradient(colors: [aiPurple, aiBlue])

    static let sidebarBackground = adaptive(
        light: Color(red: 0.96, green: 0.96, blue: 0.97).opacity(0.8),
        dark: Color(red: 0.11, green: 0.11, blue: 0.12).opacity(0.8)
    )
}

extension LinearGradient {
    static let accentGradient = LinearGradient(
        colors: [Color.aiPurple, Color.aiBlue],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

struct AppTheme {
    static let cornerRadius: CGFloat = 10
    static let tileCornerRadius: CGFloat = 6
    static let boardSpacing: CGFloat = 2
    static let rackSpacing: CGFloat = 4
    static let animationSpring = Animation.spring(response: 0.35, dampingFraction: 0.75)
    static let gentleSpring = Animation.spring(response: 0.5, dampingFraction: 0.85)

    enum Font {
        static let largeTitle = SwiftUI.Font.system(size: 34, weight: .bold, design: .rounded)
        static let title = SwiftUI.Font.system(size: 28, weight: .bold, design: .rounded)
        static let title2 = SwiftUI.Font.system(size: 22, weight: .semibold, design: .rounded)
        static let title3 = SwiftUI.Font.system(size: 20, weight: .semibold, design: .rounded)
        static let body = SwiftUI.Font.system(size: 15, weight: .regular, design: .rounded)
        static let tile = SwiftUI.Font.system(size: 16, weight: .bold, design: .rounded)
        static let tileScore = SwiftUI.Font.system(size: 8, weight: .medium, design: .rounded)
        static let bonusLabel = SwiftUI.Font.system(size: 7, weight: .heavy, design: .rounded)
        static let score = SwiftUI.Font.system(size: 24, weight: .bold, design: .rounded)
    }
}