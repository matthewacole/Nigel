# Nigel — A New Word Game

<!-- Single-column layout, centered -->

<p align="center">
  <img src="Assets/Icon/Nigel%20Icon%20-%20Layers/Nigel%20Icon%20PSD.png" width="120" alt="Nigel Logo">
</p>

<p align="center">
  <strong>A modern Scrabble game for macOS.</strong><br>
  Built with SwiftUI, powered by the TonyHsieh/scrabble engine,<br>
  with per‑move analysis via kamilmielnik/scrabble‑solver.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14.0%2B-blue?logo=apple" alt="macOS 14.0+">
  <img src="https://img.shields.io/badge/Swift-5.9%2B-orange?logo=swift" alt="Swift 5.9+">
  <img src="https://img.shields.io/badge/license-GPL--3.0-green" alt="GPL-3.0">
  <img src="https://img.shields.io/badge/version-0.9.4--beta-lightgrey" alt="v0.9.4-beta">
</p>

---

## Quick Start

```bash
# Build the app (swiftc, no Xcode required)
cd ScrabbleMac
bash Scripts/build_app.sh

# Launch
open build/Nigel.app
```

**Prerequisites:** macOS 14.0+, Xcode Command Line Tools (`xcode-select --install`), Python 3 (`/usr/bin/python3`), [Bun](https://bun.sh) (`brew install bun`).

---

## Gameplay

Standard North American Scrabble rules:

| Rule | Detail |
|------|--------|
| **Board** | 15×15 grid with standard bonus squares (DL, DW, TL, TW, ⭐ center) |
| **Tiles** | 98 tiles — standard English distribution, **no blanks** |
| **Bingo** | +50 points for using all 7 rack tiles in one play |
| **Dictionary** | [TWL06](https://en.wikipedia.org/wiki/TWL) — 178,691 words. Offline, no challenge mechanic. |
| **Players** | 1–4 (human + up to 3 AI opponents) |
| **Endgame** | Bag empty + one player empties rack, or all pass consecutively |

---

## AI Opponents

Three difficulty levels, all using the TonyHsieh/scrabble engine:

| Difficulty | Strategy | Ideal For |
|-----------|----------|-----------|
| **Beginner** | Plays the worst legal move | New players learning the game |
| **Intermediate** | Plays a median-ranked legal move | Casual games |
| **Expert Nigel** | Plays the best legal move | Experienced players |

- 🕐 AI **think time**: fixed 6 seconds with an animated Apple Intelligence–style glowing border
- 🧠 **Endgame adaptation**: difficulty auto‑downgrades when the bag ≤ 6 tiles or rack ≤ 3 tiles (Expert → Intermediate, Intermediate → Beginner)
- 💬 **Per‑move analysis**: every play (human and AI) is analyzed via [kamilmielnik/scrabble‑solver](https://github.com/kamilmielnik/scrabble-solver), showing effectiveness %, rank, best play, and runner-up

---

## Features

<details open>
<summary><strong>🎨 Apple Intelligence–Inspired UI</strong></summary>

- Adaptive light/dark mode with 2‑second transition overlay in Settings
- Draggable tiles: real‑time purple (valid) / red (invalid) cell highlighting while dragging
- BINGO confetti: 400‑particle Canvas animation when a player scores a bingo
- Siri‑style thinking animation: a glowing AngularGradient border around the board during AI turns (rotation + pulse, Apple Intelligence colours)
- Score animations: `.contentTransition(.numericText())` with 0.75–1.5s count‑up based on score magnitude
- macOS System Settings–style sidebar layout for game preferences
</details>

<details open>
<summary><strong>📊 Interactive HTML Game Reports</strong></summary>

- Generated after every game (opt‑in save prompt)
- Two‑column layout: clickable turn log & interactive board replay
- Navigation: First Move · ← · → · Last Move · 🔍 Show Analysis
- Statistics grid: turns, plays, exchanges, passes, bingos, best play
- Collapsible **Program Log**: human‑readable table + nested raw JSON for debugging
- Per‑play analysis text file saved alongside the HTML report
</details>

<details open>
<summary><strong>⚙️ macOS System Settings–Style Preferences</strong></summary>

- **Gameplay:** Confirm Turn Submission, Highlight Valid Words, Show Board Coordinates, Auto‑recall on Invalid Play
- **Appearance:** Theme picker (Light / Dark / System), Animation Speed slider
- **Sound:** Sound Effects toggle, Volume slider (0–100%), Test Sound button
- **Advanced:** Export Game Logs, Clear Saved Games, Reset to Defaults
</details>

<details open>
<summary><strong>📂 Offline & Self‑Contained</strong></summary>

- All game data, AI engine, and analysis tools bundled in the app
- No internet connection required after initial setup
- Autosave games to `~/Library/Application Support/Nigel/saves/`
- Game reports saved to `~/Documents/Nigel Reports/`
</details>

---

## Architecture

```
┌────────────────────────────────────────────────────────────┐
│                    SwiftUI Views                           │
│  MainMenu · GameBoard · NewGame · Settings · GameOver      │
└────────────────────────┬───────────────────────────────────┘
                         │
┌────────────────────────▼───────────────────────────────────┐
│                    GameViewModel                           │
│   Game loop · turn management · AI scheduling · reports   │
└───────┬──────────────────────────────────────┬────────────┘
        │                                      │
┌───────▼──────────────┐        ┌──────────────▼──────────┐
│  PythonEngineClient  │        │  BoardViewModel         │
│  (HTTP, port 19654)  │        │  Drag & drop · preview  │
└───────┬──────────────┘        └────────────────────────┘
        │
┌───────▼───────────────────────────────────────────────────┐
│              nigel_bridge.py (FastAPI)                     │
│  POST /validate  ·  POST /ai_move                         │
│  ↳ TonyHsieh/scrabble engine (unmodified)                 │
│  ↳ TWL06 dictionary (178,691 words)                       │
└───────────────────────────────────────────────────────────┘

┌───────────────────────────────────────────────────────────┐
│         analyze_bridge.ts  (Bun / scrabble-solver)         │
│  stdin/stdout JSON · Trie from TWL06 · ─────────────────▶ │
│  Returns all legal moves deduplicated + sorted by score    │
└───────────────────────────────────────────────────────────┘
```

**Key principle:** Swift owns all game state (board, racks, bag, turn order). The Python engine is used solely for validation and AI move generation. The Bun bridge is used solely for per‑move analysis.

---

## Project Map

```
ScrabbleMac/
├── ScrabbleMac/
│   ├── App/              # App entry point, ContentView
│   ├── Views/            # All SwiftUI views
│   │   ├── GameBoardView.swift
│   │   ├── BoardGridView.swift
│   │   ├── RackView.swift
│   │   ├── ScoreboardView.swift
│   │   ├── SettingsView.swift
│   │   ├── MainMenuView.swift
│   │   ├── ConfettiView.swift
│   │   └── AppleIntelligenceBorderView.swift
│   ├── ViewModels/       # GameViewModel, BoardViewModel
│   ├── Models/           # GameState, Player, Tile, Move, etc.
│   ├── Services/         # PythonEngineClient, DebugLogger, GameReportGenerator
│   ├── Utils/            # Constants, AppTheme, GameSettings
│   └── Data/             # TWL06 dictionary word list
├── External/
│   ├── scrabble-python/  # TonyHsieh engine + nigel_bridge.py
│   └── scrabble-solver/  # analyze_bridge.ts + node_modules
├── Scripts/
│   ├── build_app.sh              # Compile & bundle
│   ├── generate_icon_from_image.swift
│   └── simulate_game.swift       # Headless simulation
└── Resources/            # AppIcon, sounds, assets
```

---

## Development

### Build from source

```bash
cd ScrabbleMac
bash Scripts/build_app.sh
```

The build script:
1. Compiles all Swift source files via `swiftc` (no Xcode required)
2. Copies the Python engine + dependencies into the app bundle
3. Copies the Bun analysis bridge + node_modules into the app bundle
4. Generates the app icon from the PSD source
5. Creates `Nigel.app` in `build/`

### Run a headless simulation

```bash
cd ScrabbleMac
swift -I build/ Scripts/simulate_game.swift
```

### Verify the Python bridge

```bash
cd "/Volumes/SKEPTA/Swift UI Scrabble Game"
python3 tools/validate_bridge.py
```

---

## Dependencies

| Component | Project | License |
|-----------|---------|---------|
| Scrabble engine | [TonyHsieh/scrabble](https://github.com/TonyHsieh/scrabble) (Python) | GPL-3.0 |
| Move analysis | [kamilmielnik/scrabble-solver](https://github.com/kamilmielnik/scrabble-solver) (Bun/TS) | MIT |
| Trie | [@kamilmielnik/trie](https://github.com/kamilmielnik/trie) | MIT |
| Word list | [lorenbrichter/Words](https://github.com/lorenbrichter/Words) | CC0-1.0 |

---

## License

**Nigel** — Copyright © 2026 Matthew Cole

This program is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version.

This program is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public License for more details.

The TWL06 word list used for gameplay and analysis is derived from [lorenbrichter/Words](https://github.com/lorenbrichter/Words), which is dedicated to the public domain under CC0-1.0.
