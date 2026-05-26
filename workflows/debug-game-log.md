# Debug Game Log

## Objective
Extract and analyze the program log from a Nigel game report HTML file to diagnose gameplay issues.

## Required Inputs
- HTML game report file from `~/Documents/Nigel Reports/`
- (Optional) Python 3 for `tools/parse_game_log.py`

## Steps

### 1. Open the Report
Open the HTML file in a browser. The report has two columns:
- **Left column:** Turn log (clickable) + board replay
- **Right column:** Final scores + statistics

The collapsible "Program Log" section is at the bottom.

### 2. Navigate Turns
Use the navigation buttons below the board:
- **First Move** — Jump to turn 1
- **←** — Previous turn
- **→** — Next turn
- **Last Move** — Jump to final board state
- **🔍 Show Analysis** — Open per-move analysis popup for the selected turn

### 3. Read the Human-Readable Log
Expand the "Program Log" section to see the table:
- **Time**: ISO8601 timestamp
- **Turn**: Turn number
- **Player**: Which player (computer names shown for AI moves)
- **Category**: Event type (SERVER, VALIDATE, AI, PLAY, RECALL, COMMIT, etc.)
- **Details**: Human-readable description

### 4. Extract JSON Log (Machine-Readable)
Expand "Show Raw JSON" inside the Program Log section. Copy the JSON content.

Alternatively, use the tool:
```bash
python3 tools/parse_game_log.py ~/Documents/Nigel Reports/Nigel_Game_2026-05-18_*.html
```

### 5. Diagnose Common Issues

#### "At least one new tile must be placed"
- Look for VALIDATE entries showing FAILED
- Check if the STATE entry before the validation shows tiles on the board
- This means the board snapshot sent to Python included the player's tiles
- **Fix:** Strip placed tiles from board before sending to Python (already done in current code)

#### Tiles stuck on board
- Look for PLACE entries without corresponding REMOVE/RECALL entries
- Check if VALIDATE FAILED is followed by RECALL
- If VALIDATE FAILED has no RECALL, tiles are stuck
- **Fix:** Move commit/recall into the async callback (already done in current code)

#### AI not playing
- Look for AI entries with "found no valid moves"
- Check the STATE entry before the AI request — is the board correct?
- Check if the AI rack has valid letters
- Check if AI difficulty was auto-downgraded (endgame: bag ≤ 6 or rack ≤ 3)

#### Wrong score
- Look for COMMIT entries showing the score and words played
- Cross-reference with VALIDATE entries showing Python's confirmed score

#### Analysis not appearing in report
- Check for entries in the `ANALYSIS` category
- Look for "Bun analysis" entries showing the response
- If analysis times out, the save prompt still appears (5-second timeout)

### 6. Board State Format
The STATE category logs the board as a 15-line string, where:
- `.` = empty square
- Letter character = tile on that square

Example:
```
...............
...............
...............
...............
...............
...............
...............
.....HELLO.....
...............
...............
...............
...............
...............
...............
...............
```

## Edge Cases
- **Empty log**: Game was started but no actions were taken
- **Missing STATE entries**: No board snapshots were logged (older version)
- **JSON parse error**: Report generated before the JSON log feature was added
- **Computer player names**: Moves by AI players are labeled with their names (e.g., "Expert Nigel"), not "Your play"
