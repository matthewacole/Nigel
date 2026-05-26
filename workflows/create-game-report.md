# Create Game Report

## Objective
Generate an interactive HTML game report for a completed or forfeited game.

## Required Inputs
- `GameState` object with all game data
- `gameEndReason` string (e.g., "Player 1 wins with 250 points")
- `DebugLogger.shared` with program log entries
- `turnAnalyses` dictionary with per-turn analysis data from scrabble-solver

## Steps

### 1. Game Completion Triggers
- **Normal end**: Player empties their rack and bag is empty
- **Forfeit**: Player clicks "Forfeit" button
- **All pass**: All players pass consecutively

### 2. Report Generation
The `GameReportGenerator.saveReport()` method:
1. Collects player data (name, score, difficulty, rack)
2. Renders the 15×15 board with tile letters and bonus square colors
3. Builds the interactive turn log table from `gameState.moveHistory`
4. Includes board snapshots (`gameState.boardSnapshots`) for the replay JavaScript
5. Includes analysis popup data from `turnAnalyses`
6. Includes `DebugLogger.shared.generateHTML()` for the collapsible program log
7. Saves to `~/Documents/Nigel Reports/Nigel_Game_YYYY-MM-DD_HH-mm-ss.html`
8. Also saves analysis text file to `~/Documents/Nigel Reports/analysis_YYYY-MM-DD_HH-mm-ss.txt`

### 3. Report Sections
1. **Header** — Game Report title, date
2. **Final Scores** — Player cards with names, icons, scores, difficulty badges
3. **Final Board** — 15×15 grid with tiles and bonus squares
4. **Interactive Board Replay** — Board rendering with JavaScript-driven turn navigation
5. **Statistics** — Total turns, words played, exchanges, passes, bingos, highest play
6. **Navigation Buttons** — First Move · ← · → · Last Move · 🔍 Show Analysis
7. **Analysis Popup** — Effectiveness bar, rank, best play, runner-up (shown on 🔍 click)
8. **Turn Log** — Table of all moves with player, action, word, score
9. **Program Log (collapsible)** — Human-readable table + raw JSON
10. **Footer** — Nigel branding

### 4. JSON Log Structure
```json
{
  "nigel_version": "0.9.4",
  "log_entries": [
    {
      "timestamp": "2026-05-18T12:34:56Z",
      "turn": 1,
      "player": "Player 1",
      "category": "VALIDATE",
      "message": "Python /validate PASSED: word=\"HELLO\" score=12",
      "word": "HELLO",
      "row": 7,
      "col": 5,
      "horizontal": true,
      "score": 12
    }
  ]
}
```

### 5. Board Replay JavaScript
The report includes an embedded JavaScript `renderBoard(turnIndex)` function that:
- Reads from `boardSnapshots` (array of 15×15 grids)
- Renders tiles and bonus squares on a Canvas or table grid
- Highlights the current turn's placed tiles
- Supports navigation via First/Prev/Next/Last buttons

### 6. Computer Player Names
- Human players show "Your play" in the turn log
- Computer players show their full name and difficulty (e.g., "Expert Nigel", "Intermediate Ivy")

## Verification
- [ ] Report file exists at expected path
- [ ] Board renders correctly with tiles
- [ ] All turns are present in the turn log
- [ ] Navigation buttons work correctly
- [ ] Analysis popup shows when 🔍 is clicked
- [ ] Program Log section is collapsible and expandable
- [ ] Raw JSON section is collapsible and contains valid JSON
- [ ] No blank tile references remain (all letters, no "?")
- [ ] Computer player names appear correctly in analysis popup
