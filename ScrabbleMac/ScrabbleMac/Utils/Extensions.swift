import SwiftUI

extension View {
    func cardStyle(padding: CGFloat = 16) -> some View {
        self
            .padding(padding)
            .background(Color.tileBackground)
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.cornerRadius))
            .shadow(color: Color.black.opacity(0.08), radius: 4, y: 2)
    }

    func glassPanel(cornerRadius: CGFloat = AppTheme.cornerRadius) -> some View {
        self
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
    }

    func glowEffect(color: Color, radius: CGFloat = 8) -> some View {
        self.shadow(color: color.opacity(0.4), radius: radius)
    }
}

extension CGFloat {
    static let tileSize: CGFloat = 36
    static let boardSquareSize: CGFloat = 40
}

struct AnimatableModifier: ViewModifier {
    let isVisible: Bool
    let animation: Animation

    func body(content: Content) -> some View {
        content.opacity(isVisible ? 1 : 0).animation(animation, value: isVisible)
    }
}

extension String {
    var isAlphabetic: Bool {
        self.allSatisfy { $0.isLetter }
    }

    var uppercasedForGame: String {
        self.uppercased()
    }
}

extension Array {
    func at(_ index: Int) -> Element? {
        guard index >= 0, index < count else { return nil }
        return self[index]
    }
}

struct IndexedCollection<Base: RandomAccessCollection>: RandomAccessCollection {
    typealias Index = Base.Index
    typealias Element = (index: Index, element: Base.Element)

    let base: Base
    var startIndex: Index { base.startIndex }
    var endIndex: Index { base.endIndex }

    func index(after i: Index) -> Index { base.index(after: i) }
    func index(before i: Index) -> Index { base.index(before: i) }

    subscript(position: Index) -> Element {
        (index: position, element: base[position])
    }
}

extension RandomAccessCollection {
    var indexed: IndexedCollection<Self> {
        IndexedCollection(base: self)
    }
}