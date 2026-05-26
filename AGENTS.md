# AGENTS.md — Nigel Project Context

## Build & Run

```bash
# Build the app
cd "/Volumes/SKEPTA/Swift UI Scrabble Game/ScrabbleMac" && bash Scripts/build_app.sh

# Launch
open "/Volumes/SKEPTA/Swift UI Scrabble Game/ScrabbleMac/build/Nigel.app"

# Headless simulation (no Python/Bun needed)
cd "/Volumes/SKEPTA/Swift UI Scrabble Game/ScrabbleMac" && swift -I build/ Scripts/simulate_game.swift
```

## Key Architecture

| Component | Role | Port / Protocol |
|-----------|------|-----------------|
| `PythonEngineClient.swift` | HTTP client to Python engine | port 19654, health‑checked via `/docs` |
| `nigel_bridge.py` | FastAPI with TonyHsieh/scrabble | POST `/validate`, POST `/ai_move` |
| `analyze_bridge.ts` | Bun subprocess with scrabble‑solver | stdin/stdout JSON, ping‑pong handshake |

## Key Files

| File | Purpose |
|------|---------|
| `ViewModels/GameViewModel.swift` | Game loop, AI turns, commit, analysis pipeline |
| `ViewModels/BoardViewModel.swift` | Drag‑and‑drop, tile placement, cell size |
| `Services/PythonEngineClient.swift` | Python + Bun bridge lifecycle |
| `Services/GameReportGenerator.swift` | Interactive HTML report generation |
| `Views/AppleIntelligenceBorderView.swift` | Glowing AngularGradient border during AI think |
| `Views/BoardGridView.swift` | 15×15 grid with drag tracking |
| `Data/twl06.txt` | TWL06 dictionary (178,691 words) |
| `Models/GameSettings.swift` | @AppStorage preferences |
| `Models/Constants.swift` | 98 tiles, no blanks |

## Coding Conventions

- Swift/SwiftUI, no AppKit (except `NSColor` for theme bridging)
- `swiftc` compilation (no Xcode project)
- No blank tile support anywhere
- Python is stateless — Swift owns all game state
- Standard North American Scrabble rules
- Pre‑existing `onChange` deprecation warnings are acceptable

## Git Workflow

- First commit will include the full project
- Use `README.md`, `LICENSE`, `AGENTS.md`, `.gitignore`, `.gitattributes` at root
- `build/`, `node_modules/`, `python_deps/` are gitignored
