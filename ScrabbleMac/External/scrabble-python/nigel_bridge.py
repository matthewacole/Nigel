#!/usr/bin/env python3
"""
Nigel Bridge — lightweight FastAPI wrapper around TonyHsieh/scrabble engine.
Does NOT modify the original engine files. Creates temporary GameState objects
for each request so Swift remains the single source of truth for game state.

Endpoints:
  POST /validate  → validate + score a proposed word placement
  POST /ai_move   → find best AI move given board + rack + dictionary
"""

import os
import sys
from pathlib import Path
from typing import List, Optional

# Ensure dictionary.txt is found relative to this script
SCRIPT_DIR = Path(__file__).parent.resolve()
os.chdir(SCRIPT_DIR)

from fastapi import FastAPI
from pydantic import BaseModel
from game import GameState

app = FastAPI()

# Cache the dictionary in memory to avoid reloading on every request
_CSW21_DICT: Optional[set] = None

def _get_dictionary() -> set:
    global _CSW21_DICT
    if _CSW21_DICT is None:
        _CSW21_DICT = GameState([{"name": "temp"}]).dictionary
    return _CSW21_DICT


class ValidateRequest(BaseModel):
    board: List[List[Optional[str]]]
    word: str
    row: int
    col: int
    horizontal: bool


class ValidateResponse(BaseModel):
    valid: bool
    score: int = 0
    explanation: List[str] = []
    message: str = ""


class AIMoveRequest(BaseModel):
    board: List[List[Optional[str]]]
    rack: List[str]
    difficulty: str  # "beginner" | "intermediate" | "expert"


class AIMoveResponse(BaseModel):
    found: bool
    word: str = ""
    row: int = 0
    col: int = 0
    horizontal: bool = True
    score: int = 0
    explanation: List[str] = []


def _create_temp_game(board: List[List[Optional[str]]]) -> GameState:
    gs = GameState([{"name": "temp"}])
    gs.board = board
    gs.dictionary = _get_dictionary()
    return gs


@app.post("/validate", response_model=ValidateResponse)
def validate_move(req: ValidateRequest):
    gs = _create_temp_game(req.board)
    valid, msg = gs.validate_move(req.word, req.row, req.col, req.horizontal)
    if valid:
        score, explanation = gs.calculate_move_score(req.word, req.row, req.col, req.horizontal)
        return ValidateResponse(valid=True, score=score, explanation=explanation)
    return ValidateResponse(valid=False, message=msg)


@app.post("/ai_move", response_model=AIMoveResponse)
def ai_move(req: AIMoveRequest):
    rack = [c.upper() for c in req.rack]

    gs = _create_temp_game(req.board)
    player = gs.players[0]
    player.is_ai = True
    player.difficulty = req.difficulty
    player.rack = rack
    move = gs.get_ai_move(player)
    if move:
        word, row, col, horizontal = move
        score, explanation = gs.calculate_move_score(word, row, col, horizontal)
        return AIMoveResponse(found=True, word=word, row=row, col=col,
                               horizontal=horizontal, score=score, explanation=explanation)
    return AIMoveResponse(found=False)


class AnalyzeRequest(BaseModel):
    board: List[List[Optional[str]]]
    rack: List[str]


class AnalyzedMove(BaseModel):
    word: str
    score: int


class AnalyzeResponse(BaseModel):
    moves: List[AnalyzedMove]


@app.post("/analyze", response_model=AnalyzeResponse)
def analyze_moves(req: AnalyzeRequest):
    """Return all legal moves for a given board + rack, sorted by score ascending."""
    gs = _create_temp_game(req.board)
    player = gs.players[0]
    player.is_ai = True
    player.rack = [c.upper() for c in req.rack]

    from scrabble import get_valid_words

    legal_moves = []
    is_empty = gs.is_board_empty()
    all_valid_words = get_valid_words(player.rack, gs.dictionary)

    if is_empty:
        for word in all_valid_words:
            for i in range(len(word)):
                v, _ = gs.validate_move(word, 7, 7 - i, True)
                if v:
                    legal_moves.append((word, 7, 7 - i, True))
                v, _ = gs.validate_move(word, 7 - i, 7, False)
                if v:
                    legal_moves.append((word, 7 - i, 7, False))
    else:
        anchors = [(r, c) for r in range(15) for c in range(15) if gs.board[r][c]]
        for word in all_valid_words:
            for r, c in anchors:
                for i in range(len(word)):
                    for dr, dc in [(0, 0), (0, 1), (0, -1), (1, 0), (-1, 0)]:
                        nr, nc = r + dr, c + dc
                        if 0 <= nr < 15 and 0 <= nc - i < 15 and nc - i + len(word) <= 15:
                            v, _ = gs.validate_move(word, nr, nc - i, True)
                            if v:
                                legal_moves.append((word, nr, nc - i, True))
                        if 0 <= nr - i < 15 and nr - i + len(word) <= 15 and 0 <= nc < 15:
                            v, _ = gs.validate_move(word, nr - i, nc, False)
                            if v:
                                legal_moves.append((word, nr - i, nc, False))

    legal_moves = list(set(legal_moves))
    scored = []
    for m in legal_moves:
        score, _ = gs.calculate_move_score(m[0], m[1], m[2], m[3])
        scored.append(AnalyzedMove(word=m[0], score=score))
    scored.sort(key=lambda m: m.score)
    return AnalyzeResponse(moves=scored)


if __name__ == "__main__":
    import uvicorn
    # port 0 lets OS assign an available port
    uvicorn.run("nigel_bridge:app", host="127.0.0.1", port=0, log_level="warning")
