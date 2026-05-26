import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var gameSettings: GameSettings
    @State private var selectedSection: SettingsSection = .gameplay
    
    enum SettingsSection: String, CaseIterable, Identifiable {
        case gameplay = "Gameplay"
        case appearance = "Appearance"
        case sound = "Sound"
        case advanced = "Advanced"
        
        var id: String { rawValue }
        var icon: String {
            switch self {
            case .gameplay: return "gamecontroller.fill"
            case .appearance: return "paintbrush.fill"
            case .sound: return "speaker.wave.2.fill"
            case .advanced: return "gearshape.2.fill"
            }
        }
    }
    
    var body: some View {
        HStack(spacing: 0) {
            // Sidebar
            List(selection: $selectedSection) {
                ForEach(SettingsSection.allCases) { section in
                    Label(section.rawValue, systemImage: section.icon)
                        .tag(section)
                }
            }
            .listStyle(.sidebar)
            .frame(width: 200)
            
            // Content
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    sectionHeader
                    
                    switch selectedSection {
                    case .gameplay: gameplayContent
                    case .appearance: appearanceContent
                    case .sound: soundContent
                    case .advanced: advancedContent
                    }
                }
                .padding(32)
            }
        }
        .frame(width: 600, height: 480)
    }
    
    private var sectionHeader: some View {
        HStack(spacing: 12) {
            Image(systemName: selectedSection.icon)
                .font(.title)
                .foregroundColor(Color.aiPurple)
                .frame(width: 32, height: 32)
            
            Text(selectedSection.rawValue)
                .font(.title2)
                .fontWeight(.semibold)
            
            Spacer()
        }
        .padding(.bottom, 8)
    }
    
    // MARK: - Gameplay Content
    
    private var gameplayContent: some View {
        VStack(alignment: .leading, spacing: 20) {
            SettingsToggleRow(
                title: "Confirm Turn Submission",
                icon: "checkmark.circle",
                isOn: $gameSettings.confirmTurnSubmission
            )
            
            SettingsToggleRow(
                title: "Highlight Valid Words",
                icon: "text.highlighter",
                isOn: $gameSettings.highlightValidWords
            )
            
            SettingsToggleRow(
                title: "Show Board Coordinates",
                icon: "grid.3x3",
                isOn: $gameSettings.showBoardCoordinates
            )
            
            SettingsToggleRow(
                title: "Auto-recall on Invalid Play",
                icon: "arrow.uturn.backward.circle",
                isOn: $gameSettings.autoRecallOnInvalid,
                description: "Automatically recall tiles when play is invalid"
            )
        }
    }
    
    // MARK: - Appearance Content
    
    private var appearanceContent: some View {
        VStack(alignment: .leading, spacing: 20) {
            SettingsSectionView(title: "Theme") {
                Picker("Theme", selection: $gameSettings.appearance) {
                    ForEach(AppAppearance.allCases) { appearance in
                        HStack {
                            Image(systemName: appearance.icon)
                            Text(appearance.rawValue)
                        }
                        .tag(appearance)
                    }
                }
                .pickerStyle(.segmented)
            }
            
            SettingsSectionView(title: "Animation Speed") {
                HStack(spacing: 12) {
                    Image(systemName: "tortoise")
                        .foregroundColor(.secondary)
                        .frame(width: 20)
                    
                    Slider(value: $gameSettings.animationSpeed, in: 0.5...2.0, step: 0.1)
                    
                    Image(systemName: "hare")
                        .foregroundColor(.secondary)
                        .frame(width: 20)
                }
            }
            
            HStack {
                Image(systemName: "info.circle")
                    .foregroundColor(.secondary)
                Text("Transitions between light and dark mode animate over 2 seconds.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }
    
    // MARK: - Sound Content
    
    private var soundContent: some View {
        VStack(alignment: .leading, spacing: 20) {
            SettingsToggleRow(
                title: "Sound Effects",
                icon: "speaker.wave.2",
                isOn: $gameSettings.soundEnabled
            )
            
            SettingsSectionView(title: "Volume") {
                HStack(spacing: 12) {
                    Image(systemName: "speaker.slash")
                        .foregroundColor(.secondary)
                        .frame(width: 20)
                    
                    Slider(value: $gameSettings.soundVolume, in: 0...1, step: 0.05) {
                        Text("Volume")
                    }
                    
                    Image(systemName: "speaker.wave.3")
                        .foregroundColor(.secondary)
                        .frame(width: 20)
                }
            }
            
            Button(action: playTestSound) {
                HStack {
                    Image(systemName: "speaker.wave.2.fill")
                    Text("Test Sound")
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
            }
            .buttonStyle(.borderedProminent)
        }
    }
    
    // MARK: - Advanced Content
    
    private var advancedContent: some View {
        VStack(alignment: .leading, spacing: 20) {
            Button(action: exportGameLogs) {
                HStack {
                    Image(systemName: "square.and.arrow.up")
                    Text("Export Game Logs")
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
            }
            .buttonStyle(.borderedProminent)
            
            Button(action: clearSavedGames) {
                HStack {
                    Image(systemName: "trash")
                    Text("Clear Saved Games")
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
            }
            .buttonStyle(.bordered)
            .foregroundColor(.red)
            
            Button(action: resetToDefaults) {
                HStack {
                    Image(systemName: "arrow.counterclockwise")
                    Text("Reset to Defaults")
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
            }
            .buttonStyle(.bordered)
            
            HStack {
                Text("Version")
                    .foregroundColor(.secondary)
                Spacer()
                Text("Nigel v0.9.3")
                    .fontWeight(.medium)
            }
            .padding(.top, 20)
        }
    }
    
    // MARK: - Actions
    
    private func playTestSound() {
        if gameSettings.soundEnabled {
            NSSound.beep()
        }
    }
    
    private func exportGameLogs() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "nigel_game_logs.json"
        panel.begin { response in
            if response == .OK {
                // TODO: Implement actual export
                print("Export game logs to: \(panel.url?.path ?? "unknown")")
            }
        }
    }
    
    private func clearSavedGames() {
        let alert = NSAlert()
        alert.messageText = "Clear Saved Games?"
        alert.informativeText = "This will permanently delete all saved games. This action cannot be undone."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Cancel")
        alert.addButton(withTitle: "Clear")
        
        if alert.runModal() == .alertSecondButtonReturn {
            // TODO: Implement actual clear
            print("Clear saved games")
        }
    }
    
    private func resetToDefaults() {
        let alert = NSAlert()
        alert.messageText = "Reset to Defaults?"
        alert.informativeText = "All settings will be reset to their default values."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Cancel")
        alert.addButton(withTitle: "Reset")
        
        if alert.runModal() == .alertSecondButtonReturn {
            gameSettings.animationSpeed = 1.0
            gameSettings.showBoardCoordinates = true
            gameSettings.confirmTurnSubmission = true
            gameSettings.highlightValidWords = true
            gameSettings.soundEnabled = true
            gameSettings.appearance = .system
            gameSettings.autoRecallOnInvalid = false
            gameSettings.soundVolume = 1.0
            gameSettings.save()
        }
    }
}

// MARK: - Supporting Views

struct SettingsToggleRow: View {
    let title: String
    let icon: String
    @Binding var isOn: Bool
    var description: String? = nil
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .foregroundColor(Color.aiPurple)
                    .frame(width: 24, height: 24)
                
                Text(title)
                    .fontWeight(.medium)
                
                Spacer()
                
                Toggle("", isOn: $isOn)
                    .labelsHidden()
            }
            
            if let description = description {
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.leading, 36)
            }
        }
        .padding(.vertical, 8)
    }
}

struct SettingsSectionView<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)
                .foregroundColor(.secondary)
            
            content
        }
    }
}

// MARK: - AppAppearance Extension

extension AppAppearance {
    var icon: String {
        switch self {
        case .system: return "gear"
        case .light: return "sun.max"
        case .dark: return "moon"
        }
    }
}
