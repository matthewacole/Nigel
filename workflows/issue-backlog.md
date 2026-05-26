# Issue Backlog

All issues encountered since the TonyHsieh/scrabble Python engine was integrated into Nigel.

| # | Issue | Status | Root Cause | Fix | Date |
|---|-------|--------|------------|-----|------|
| 1 | Python server not ready / pipe deadlock | Fixed | `sema.wait()` on main thread blocked UI; `readabilityHandler` never fired | Replaced with HTTP polling on background queue, fixed port 19654 | 2026-05-17 |
| 2 | Uvicorn not starting | Fixed | stdout/stderr pipe capture blocked; `--log-level warning` suppressed boot messages | Merged pipes, `--log-level info`, discarded output, poll `/docs` endpoint | 2026-05-17 |
| 3 | Port discovery unreliable | Fixed | Port-0 assignment required parsing stdout for port number | Fixed port 19654, no port discovery needed | 2026-05-17 |
| 4 | "At least one new tile must be placed" validation error | Fixed | Board sent to Python includes temporarily-placed tiles, so Python sees all word characters as already on board | Strip placed tiles from board snapshot before sending to Python (`boardForPython`) | 2026-05-18 |
| 5 | Recall not working | Fixed | `attemptPlay()` async callback didn't manage `temporarilyPlacedTiles` lifecycle — tiles stuck on board after Python rejection | Moved commit/recall into async callback, removed manual management in view | 2026-05-17 |
| 6 | Extra board tiles / board corruption | Fixed | Caused by #4 + #5 — failed validation left tiles on board, accumulating across turns | Fixed root causes #4 and #5 | 2026-05-17 |
| 7 | Blank tiles causing corruption | Fixed | Blank tile complexity (`isBlank`, `assignedLetter`) caused display/scoring bugs | Removed blank tiles entirely from all models, views, viewmodels, services, and bridge | 2026-05-18 |
| 8 | `commitMove` double-places AI tiles | Fixed | `performAIMove` places tiles on board and removes from rack, then `commitMove` tries again idempotently | Added guard: only assign tile if position is empty; only remove from rack if tile found | 2026-05-18 |
| 9 | No diagnostic logging | Fixed | `DebugLogger` only captured AI requests, no server lifecycle, validation, or state tracking | Expanded `DebugLogger` to capture SERVER, VALIDATE, AI, PLAY, RECALL, COMMIT, DRAW, etc. with JSON export | 2026-05-18 |
| 10 | Game report missing comprehensive log | Fixed | Only basic debug section, no machine-readable format, no collapsible UI | Added collapsible Program Log with human-readable table + raw JSON section | 2026-05-18 |
| 11 | Analysis pipeline producing empty words | Fixed | `saveAnalysisToDisk()` dropped the word string; `loadAnalysisFromDisk()` hardcoded empty strings; disk merge overwrote correct in-memory data | Fixed both save/load functions; removed harmful disk merge in `finishGame()`/`forfeit()` | 2026-05-19 |
| 12 | Word start position incorrect | Fixed | Word start derived from first placed tile instead of full word positions | Used `validation.words.first?.positions` to get true start including existing tiles | 2026-05-19 |
| 13 | Direction detection wrong for single-tile plays | Fixed | Single-tile placements always detected as horizontal | Derived direction from word positions spanning existing tiles | 2026-05-19 |
| 14 | AppleIntelligenceBorderView replaces SiriGradientView | Fixed | Per-player score overlay (SiriGradientView) was visually limited | New board-level border glow: AngularGradient stroke, 12px blur, 20px shadow, rotation + pulse, bingo intensification | 2026-05-26 |
| 15 | ScoreView hiding during AI turn | Fixed | `opacity(isThinking ? 0 : 1)` unnecessarily hid scores during AI turn | Removed opacity trigger; animate directly on `score` value with `.contentTransition(.numericText())` and 0.1s delay | 2026-05-26 |
