import SwiftUI

@main
struct NigelApp: App {
    @StateObject private var gameSettings = GameSettings()
    @StateObject private var gameViewModel = GameViewModel()
    @State private var transitionOverlayOpacity: Double = 0
    @State private var transitionColor: Color = .clear

    var body: some Scene {
        WindowGroup {
            ZStack {
                ContentView()
                    .environmentObject(gameSettings)
                    .environmentObject(gameViewModel)
                    .frame(minWidth: 1024, minHeight: 768)

                // Theme transition overlay
                transitionColor
                    .ignoresSafeArea()
                    .opacity(transitionOverlayOpacity)
                    .allowsHitTesting(false)
            }
            .onAppear {
                applyAppearance(gameSettings.appearance, animated: false)
            }
            .onChange(of: gameSettings.appearance) { newAppearance in
                applyAppearance(newAppearance, animated: true)
            }
        }
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unified(showsTitle: true))
        .commands {
            NigelCommands()
        }

        Settings {
            SettingsView()
                .environmentObject(gameSettings)
        }
    }

    private func applyAppearance(_ appearance: AppAppearance, animated: Bool) {
        // Capture current background color for transition
        let isCurrentlyDark = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        transitionColor = isCurrentlyDark ? Color(red: 0.11, green: 0.11, blue: 0.12) : Color(red: 0.96, green: 0.96, blue: 0.97)

        if animated {
            // Show overlay
            transitionOverlayOpacity = 1.0

            // Apply the actual appearance change after a tiny delay so the overlay is visible
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                if let name = appearance.nsAppearanceName {
                    NSApp.appearance = NSAppearance(named: name)
                } else {
                    NSApp.appearance = nil
                }

                // Fade out overlay over 2 seconds
                withAnimation(.easeInOut(duration: 2.0)) {
                    transitionOverlayOpacity = 0.0
                }
            }
        } else {
            if let name = appearance.nsAppearanceName {
                NSApp.appearance = NSAppearance(named: name)
            } else {
                NSApp.appearance = nil
            }
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var gameViewModel: GameViewModel
    @EnvironmentObject var gameSettings: GameSettings
    @State private var showDictionary = false
    @State private var showTutorial = false

    var body: some View {
        Group {
            switch gameViewModel.gameState.phase {
            case .setup:
                MainMenuView(showDictionary: $showDictionary, showTutorial: $showTutorial)
            case .playing:
                GameBoardView()
            case .gameOver:
                GameOverView()
            }
        }
        .overlay(serverStatusOverlay)
        .sheet(isPresented: $showDictionary) {
            DictionaryView(viewModel: DictionaryViewModel())
        }
        .sheet(isPresented: $showTutorial) {
            TutorialView()
        }
    }

    @ViewBuilder
    private var serverStatusOverlay: some View {
        switch gameViewModel.serverStatus {
        case .starting:
            ZStack {
                Color.black.opacity(0.3)
                    .ignoresSafeArea()
                VStack(spacing: 16) {
                    ProgressView()
                        .scaleEffect(1.2)
                    Text("Loading game engine...")
                        .font(.title3)
                        .foregroundColor(.white)
                }
                .padding(24)
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .transition(.opacity)
        case .failed(let error):
            ZStack {
                Color.black.opacity(0.3)
                    .ignoresSafeArea()
                VStack(spacing: 16) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.largeTitle)
                        .foregroundColor(.orange)
                    Text("Game Engine Failed")
                        .font(.title2)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                    Text(error)
                        .font(.body)
                        .foregroundColor(.white.opacity(0.8))
                        .multilineTextAlignment(.center)
                    Button("Retry") {
                        gameViewModel.restartServer()
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(24)
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(40)
            }
            .transition(.opacity)
        case .ready:
            EmptyView()
        }
    }
}

struct NigelCommands: Commands {
    var body: some Commands {
        CommandGroup(after: .newItem) {
            Button("New Game") {
                NotificationCenter.default.post(name: .newGame, object: nil)
            }
            .keyboardShortcut("n", modifiers: .command)

            Button("Shuffle Rack") {
                NotificationCenter.default.post(name: .shuffleRack, object: nil)
            }
            .keyboardShortcut("s", modifiers: .command)

            Button("Recall Tiles") {
                NotificationCenter.default.post(name: .recallTiles, object: nil)
            }
            .keyboardShortcut("r", modifiers: .command)
        }

        CommandGroup(after: .windowArrangement) {
            Button("Dictionary") {
                NotificationCenter.default.post(name: .showDictionary, object: nil)
            }
            .keyboardShortcut("d", modifiers: .command)
        }
    }
}

extension Notification.Name {
    static let newGame = Notification.Name("newGame")
    static let shuffleRack = Notification.Name("shuffleRack")
    static let recallTiles = Notification.Name("recallTiles")
    static let showDictionary = Notification.Name("showDictionary")
}