import SwiftUI

struct AppleIntelligenceBorderView: View {
    @State private var rotation = 0.0
    @State private var pulseOpacity = 1.0
    @State private var isVisible = false
    
    var isBingoMode: Bool = false
    
    var body: some View {
        RoundedRectangle(cornerRadius: 10)
            .strokeBorder(
                AngularGradient(
                    gradient: Gradient(colors: [
                        Color.aiBlue,
                        Color.aiPurple,
                        Color.aiPink,
                        Color.aiBlue
                    ]),
                    center: .center,
                    startAngle: .degrees(rotation),
                    endAngle: .degrees(rotation + 360)
                ),
                lineWidth: 4
            )
            .blur(radius: 12)
            .opacity(isVisible ? (isBingoMode ? 1.0 : pulseOpacity) : 0)
            .shadow(color: Color.aiPurple.opacity(isBingoMode ? 0.8 : 0.4), radius: isBingoMode ? 30 : 20, x: 0, y: 0)
            .animation(.easeInOut(duration: 0.4), value: isVisible)
            .animation(.easeInOut(duration: 0.3), value: isBingoMode)
            .onAppear {
                isVisible = true
                // Continuous rotation
                withAnimation(.linear(duration: 3.0).repeatForever(autoreverses: false)) {
                    rotation = 360
                }
                // Subtle pulse breathing
                withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
                    pulseOpacity = 0.6
                }
            }
    }
}
