# Changelog

## 0.9.4 — Apple Intelligence Border Glow

- **AppleIntelligenceBorderView created**: New component replaces SiriGradientView. Glowing 4‑pt AngularGradient stroke around the gameboard with continuous rotation (3s), pulse breathing (60–100% opacity, 2s cycle), 12px blur, and 20px shadow. Intensifies during BINGO (full opacity, stronger shadow). Fades in/out over 0.4s.
- **SiriGradientView deleted**: The per-player score overlay is replaced by the board-level border glow, providing a more visually impactful Apple Intelligence–style experience.
- **ScoreView simplified**: Removed `scoreTrigger` state and `opacity(isThinking ? 0 : 1)` hiding. Now animates directly on `score` value with `.contentTransition(.numericText())` and `.animation(.easeInOut(duration: countUpDuration).delay(0.1), value: score)`. Human scores animate with the same delay as AI scores.
- **Build succeeded**: Pre-existing `onChange` deprecation warnings only.

## 0.9.3 — scrabble-solver Analysis Engine + TWL06

- **Analysis engine replaced**: Python `/analyze` endpoint replaced with [kamilmielnik/scrabble-solver](https://github.com/kamilmielnik/scrabble-solver) via Bun subprocess. New bridge at `External/scrabble-solver/analyze_bridge.ts` builds a Trie from TWL06 at startup and processes stdin/stdout JSON requests. Returns all legal moves deduplicated and sorted by score.
- **Dictionary: CSW21 → TWL06**: CSW21 (274,926 words) replaced with TWL06 (178,691 words) across all game systems — Python validation/AI, Swift WordValidator, and analysis engine.
- **Bun runtime added**: `PythonEngineClient.startBunAnalyzer()` launches `analyze_bridge.ts` via `Process()` with stdin/stdout pipes. Searches 3 Bun paths (`/usr/local/bin`, `~/.bun/bin`, `/opt/homebrew/bin`). Thread-safe via `DispatchSemaphore`.
- **Report generation timeout**: `analysisGroup.notify` replaced with `wait(timeout: 5.0)` so the save prompt always appears even if analysis stalls.
- **Build script**: Copies Bun bridge (`analyze_bridge.ts`, `twl06.txt`, `package.json`, `node_modules/`) into app bundle.

## 0.9.2 — Analysis Pipeline Fix + Tile Bag Redesign

- **3 analysis bugs fixed**:
  - `saveAnalysisToDisk()` now stores both word and score (was dropping the word string)
  - `loadAnalysisFromDisk()` now decodes words from disk (was hardcoding empty strings)
  - Removed harmful disk merge in `finishGame()`/`forfeit()` that overwrote correct in-memory data with empty-word disk data
- **Tile bag redesigned**: Larger tile cells (44pt) with score badges, availability progress bars, strikethrough for exhausted tiles, frosted glass panel, "Tiles Remaining" header.
- **Analysis fires for ALL players** (not just human). Moved capture into `commitMove()` so AI plays also get analyzed. Console logging added for debugging.
- **Left panel widened**: 180/210/250 → 280/310/350pt. Scoreboard fixed at top, move log scrollable.
- **Move log redesigned**: Two-line rows with larger fonts (name 12pt, text 11pt, badge 10pt), faster spring animation (0.25s), newest plays highlighted. Shows all moves (full history, newest first).
- **Live-blog animations**: Rows slide in from top with spring, newest play gets background color flash.

## 0.9.1 — Persistent Analysis Log

- **Disk-backed analysis log**: Per-move analysis written to `~/Library/Application Support/Nigel/analysis/{gameId}.json` as each analysis completes.
- Analysis log loaded at report generation time and cleaned up after.

## 0.9.0 — Analysis Popup, Beta Release

- **Per-move analysis popup**: Floating card below the board showing effectiveness bar, rank badge, best play, runner-up. "Show Play Analysis" toggle in report.
- Beta versioning established (pre-1.0).
- Removed static analysis section in favor of toggle-controlled popup.

## Version 2.0 — Interactive Reports & UI Refinement

### Interactive Reports
- **HTML game reports**: Two-column layout with clickable turn log (left) and interactive board replay (right). Player score cards with medals, gradient scores, difficulty badges.
- **Play analysis**: Effectiveness %, rank among all legal moves, best play, runner-up via Python `/analyze` endpoint.
- **Statistics grid**: 8 cards (Turns, Plays, Exchanges, Passes, Points, Bingos, Best Play, Highest Word).
- **Program log**: Collapsible DebugLogger output with color-coded category badges. Raw JSON export.
- **Game log save prompt**: Post-game modal asking to save detailed HTML report (opt-in, replaces autosave).

### AI & Gameplay
- **AI tile animation**: Per-tile delay reduced from 1.0s to 0.2s (5× faster) with spring pop-in.
- **Game ends immediately when all players pass**: Added `checkGameOver()` after each pass action.
- **Expert renamed**: "Expert Ethan" → "Expert Nigel" in `Difficulty.swift`.
- **Board scaling**: Dynamic cell sizing via `GeometryReader`, centered layout, clamped 22-40+pt.

### Drag & Drop
- **Yellow highlights**: Temporarily placed tiles show yellow border before confirmation.
- **Board-to-board drag**: Tiles draggable between board squares; drag outside board returns to rack.
- **Rack tiles match board**: Rack tile sizes dynamically match board cell size via `BoardViewModel.cellSize`.
- **Coordinate conversion**: Uses live `cellSize` instead of hardcoded 40pt.

### UI Refinements
- **Redesigned New Game page**: Colored difficulty pills (green/purple/red), opponent cards with color bar, game preview summary ("1 you vs N AI · TWL06 · 15×15").
- **Resizable window**: Minimum 1024×768. Board fills available space on all screen sizes.
- **Flexible sidebars**: Scoreboard and settings sidebars use `minWidth:idealWidth:maxWidth` (160/200/260).
- **Settings moved to app menu**: Game options (Coordinates, Highlight Words, Confirm Turn, Sound) available via macOS Settings panel. Right sidebar removed from game board.

### Main Menu Splash
- **Falling tiles**: 30 animated particles via `TimelineView(.animation)` + `Canvas`, sine-wave drift, wrapped reappearance.
- **5 colors**: Purple, blue, pink, green, yellow. Blur radius 2, opacity 0.35.
- **50 taglines**: Witty Scrabble one-liners rotating on each launch. Replaces "A new word game".
- **Removed** vestigial "Powered by MAGPIE AI Engine" label.

### Bug Fixes
- Fixed crash: `withAnimation` called on background thread after `Task.sleep`. Wrapped state changes in `await MainActor.run`.
- Fixed drag-drop: `RackView` used hardcoded `CGFloat.boardSquareSize` (40pt) instead of dynamic `boardViewModel.cellSize`.
- Fixed analysis race condition: `analysisGroup.notify` guarantees all tasks complete before report generation.
- Fixed board coordinates: `GeometryReader` frame tracking moved to `onAppear`/`onChange`.

### Technical
- `boardSnapshots: [[[BoardSquare]]]` stored per-turn in `GameState` for interactive report replay.
- Analysis results logged to `DebugLogger` under `ANALYSIS` category.
- Python bridge: Added `/analyze` endpoint returning all legal moves sorted by score.
- All 5-game simulations pass with 0 invalid words on CSW21.

## Version 1.0 — Python Engine Migration

- **Migrated from MAGPIE C engine to TonyHsieh/scrabble Python engine**
- Created `nigel_bridge.py` with FastAPI + uvicorn subprocess on port 19654.
- Endpoints: `POST /validate` (board+word validation + scoring) and `POST /ai_move` (AI move finding by difficulty).
- `PythonEngineClient` with subprocess lifecycle: health polling of `/docs` endpoint, 15s timeout, starting/ready/failed status.
- CSW21 dictionary (274,926 words) loaded into Python `GameState.__init__` and cached globally.
- MAGPIE engine files archived to `Archive/MAGPIE/` and `Archive/Swift/`.
- 3 AI difficulty levels retained from MAGPIE: **Beginner Bob** (worst legal move), **Intermediate Ivy** (median), **Expert Nigel** (best move).
- `Scripts/build_app.sh` — `swiftc` compilation targeting arm64-macosx14.0, app bundle creation, Python engine + deps + dictionary bundled.

## MAGPIE Era — Original C Engine Foundation

### Architecture
- **MAGPIE C engine** ([jvc56/MAGPIE](https://github.com/jvc56/MAGPIE)): A high-performance crossword game AI written in C99/C11, originally a rewrite of [Macondo](https://github.com/domino14/macondo) with concepts from [wolges](https://github.com/andy-k/wolges) (KWG/KLV data structures, shadow playing). Licensed under GPL v3.0.
- **`MagpieEngine.swift`**: Swift-to-C bridge loading `libmagpie.dylib` via `dlopen()`/`dlsym()`. Exposed AI methods: `generateMoves()`, `simulateMoves()`, `commitMove()`, `getAIMove()`.
- **5 AI difficulty levels**: **Novice Nancy** (random), **Casual Carl** (raw score), **Intermediate Ivy** (equity), **Advanced Alex** (100-iteration Monte Carlo), **Expert Ethan** (2000-iteration Monte Carlo).
- **`MoveParser.swift`**: Parsed MAGPIE's text move list format into structured `Move` objects.
- **`CGPEncoder.swift`**: Encoded board state to MAGPIE's CGP notation for communication.
- **`DebugLogger.swift`** (original): Developer debugging for CGP/MAGPIE/PARSE/ERROR pipeline.

### Game Engine
- `GameEngine.swift` — Full placement validation (single row/column, no gaps, center-star first move, cross-word connections), direction auto-detection, cross-word extraction, score calculation (DL/TL on placed tiles, DW/TW multiplied cumulatively, 50-pt BINGO bonus).
- `GameState` — Phase machine (setup/playing/gameOver), 98-tile bag (standard distribution minus 2 blanks), Codable persistence.
- `BoardSquare` — 6 bonus types (normal/DL/DW/TL/TW/center) with letter/word multipliers.
- `WordValidator` — Set-based dictionary lookup.
- Player, Tile, Move models with UUID identity.

### Initial UI
- `BoardGridView` — Color-coded bonus squares, tile rendering, tap-to-place.
- `RackView` — Tap-selection, drag-to-board with coordinate conversion.
- `ScoreboardView` — Player rows, scores, difficulty capsules.
- `GameSetupView` — Player name + AI opponents with difficulty pickers.
- `GameOverView` — Winner display with crown, rankings, rack penalties.
- `MainMenuView` — Menu cards (Resume/New Game/Dictionary/Tutorial).
- `NigelLogoView` — Scrabble-tile brand logo (N-I-G-E-L, L glowing purple).
- `TutorialView` — 6-page carousel (Welcome/Board/Rack/Scoring/Playing/Tips).
- `DictionaryView` — Word search with validity indicator and prefix matching.
- `TileBagView` — 7-column letter grid with remaining counts.
- Drag overlay, action buttons (Play/Exchange/Pass/Forfeit), placement preview.
- Autosave/Resume via `AutosaveManager`.
- Adaptive light/dark mode with 16 semantic colors via NSAppearance.
- `AppTheme` design system — rounded corners, SF Rounded fonts, spring animations.
- `GameSettings` with `@AppStorage` — 6 settings, keyboard shortcuts (Cmd+N/S/R/D).
- `SettingsView` — Gameplay toggles, appearance picker, animation speed slider.
- `ContentView` — Phase-driven navigation (Menu→Board→Over) with server-status overlay.
