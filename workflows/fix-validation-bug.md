# Fix: Board-State Validation Bug

## Problem
When a human player places tiles and clicks Play, Python's `/validate` endpoint returns "At least one new tile must be placed" even when tiles are correctly placed.

## Root Cause
`GameViewModel.attemptPlay()` sends `self.gameState.board` to Python, but the board already has the player's temporarily-placed tiles on it (from `BoardViewModel.placeTileOnBoard()`). Python's `validate_move()` iterates the word's cells, finds every character already on the board, counts `new_tiles_placed = 0`, and rejects the move.

## Fix
Before calling `pythonClient.validateMove()`, create a copy of the board with all temporarily-placed tiles removed:

```swift
var boardForPython = gameState.board
for tileInfo in placed {
    boardForPython[tileInfo.row][tileInfo.col].tile = nil
}
let result = await self.pythonClient.validateMove(board: boardForPython, ...)
```

This ensures Python sees the board as it was BEFORE the player placed tiles, so it correctly counts the new tiles.

## Verification
1. Build and launch the app
2. Start a new game
3. Place tiles on the board to form a valid word
4. Click Play
5. Verify: Python validation passes (no "at least one new tile" error)
6. Verify: Score is calculated correctly
7. Verify: AI responds with its own move after human turn

## Related Issues
- This was the primary cause of "extra board tiles" — when Python rejected the move, the recall bug caused tiles to get stuck on the board
- The recall bug (tiles not returning to rack on failed validation) was fixed separately by moving commit/recall into the async callback