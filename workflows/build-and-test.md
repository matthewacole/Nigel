# Build and Test

## Objective
Build the Nigel app from source, verify zero compilation errors, and confirm core gameplay works.

## Required Inputs
- Source code in `ScrabbleMac/`
- Python dependencies in `ScrabbleMac/External/scrabble-python/python_deps/`
- Bun + node_modules in `ScrabbleMac/External/scrabble-solver/`
- macOS with Xcode command-line tools, `/usr/bin/python3`, and [Bun](https://bun.sh)

## Steps

### 1. Build
```bash
cd "/Volumes/SKEPTA/Swift UI Scrabble Game/ScrabbleMac"
bash Scripts/build_app.sh
```

**Expected output:** `=== Build succeeded! ===` followed by app bundle path.

**If build fails:**
1. Read the full error output
2. Identify the file and line number
3. Fix the source code error
4. Re-run the build
5. Document the fix in this workflow

### 2. Verify Python Bridge
```bash
cd "/Volumes/SKEPTA/Swift UI Scrabble Game"
python3 tools/validate_bridge.py
```

**Expected output:** Both `/validate` and `/ai_move` endpoints return valid responses.

**If bridge fails:**
1. Check `/usr/bin/python3` exists
2. Check `External/scrabble-python/python_deps/` has fastapi, uvicorn, pydantic
3. Check `External/scrabble-python/dictionary.txt` exists with TWL06 words
4. Check port 19654 is not already in use: `lsof -i :19654`

### 3. Verify Bun Analysis Bridge
```bash
# Test the ping-pong handshake
echo '{"type":"ping"}' | bun run "/Volumes/SKEPTA/Swift UI Scrabble Game/ScrabbleMac/External/scrabble-solver/analyze_bridge.ts"
```

**Expected output:** `{"type":"pong"}`

**If Bun bridge fails:**
1. Check Bun is installed: `which bun` — should find `/usr/local/bin/bun`, `~/.bun/bin/bun`, or `/opt/homebrew/bin/bun`
2. Check `External/scrabble-solver/node_modules/` exists (run `bun install` in that dir if missing)
3. Check `External/scrabble-solver/twl06.txt` exists (178,691 words)

### 4. Run Headless Simulation
```bash
cd "/Volumes/SKEPTA/Swift UI Scrabble Game/ScrabbleMac"
swift -I build/ Scripts/simulate_game.swift
```

**Expected output:** Simulation runs 5 games with 0 invalid words. HTML/text reports generated on disk.

### 5. Launch and Smoke Test
```bash
open "/Volumes/SKEPTA/Swift UI Scrabble Game/ScrabbleMac/build/Nigel.app"
```

**Verify:**
- [ ] App launches without crash
- [ ] Server status shows "ready" (loading overlay disappears)
- [ ] Can start a new game with 1 human + 1 AI
- [ ] Can place tiles on the board via drag-and-drop
- [ ] Purple highlight appears on valid empty cells during drag
- [ ] Red highlight appears on occupied/invalid cells during drag
- [ ] Can click Play and tiles validate correctly
- [ ] AI thinks with 6‑second border glow animation (AngularGradient rotating)
- [ ] AI plays tiles with spring animation
- [ ] Can recall tiles back to rack
- [ ] Can pass turn
- [ ] Can forfeit and game report generates
- [ ] Score updates with numeric text animation

### 6. Check Game Report
Open the generated HTML report from `~/Documents/Nigel Reports/`:
- [ ] Board renders correctly with tiles (replayable via navigation buttons)
- [ ] Score table shows all players with computer names
- [ ] Collapsible Program Log section exists
- [ ] Raw JSON section exists inside the log
- [ ] Turn log shows all moves with analysis popup (🔍 button)
- [ ] Navigation: First Move · ← · → · Last Move work correctly

## Edge Cases
- **Port 19654 in use:** Kill existing process: `kill $(lsof -ti :19654)`
- **Python not found:** Install with `xcode-select --install`
- **Bun not found:** Install with `brew install bun`
- **Build errors after model changes:** Clean build: `rm -rf build/ && bash Scripts/build_app.sh`
- **`._` files:** Ignored by `.gitignore`; if they appear in `git status`, clean with `find . -name '._*' -delete`

## Learnings
- (Add findings here as you encounter issues)
