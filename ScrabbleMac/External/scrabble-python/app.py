from fastapi import FastAPI, HTTPException, Request, Body
from fastapi.responses import HTMLResponse, FileResponse
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel
from typing import List, Optional, Union, Dict, Set
import os
import json
import time

from game import GameState
from scrabble import get_valid_words, calculate_score, get_highest_scoring_word

app = FastAPI()

# Dictionary of game states
games: Dict[str, GameState] = {}
# game_id -> { "proposer": str, "expires_at": float, "votes": Set[str] }
restart_proposals: Dict[str, Dict] = {}

class PlayerConfig(BaseModel):
    name: str
    is_ai: bool
    difficulty: Optional[str] = "beginner"

class InitGameRequest(BaseModel):
    game_id: str
    players: List[PlayerConfig]

class JoinGameRequest(BaseModel):
    game_id: str
    player: PlayerConfig

class PlayWordRequest(BaseModel):
    game_id: str = "local"
    player_name: Optional[str] = None
    word: str
    row: int
    col: int
    horizontal: bool

class RestartVoteRequest(BaseModel):
    game_id: str
    player_name: str
    accept: bool

class ExchangeTilesRequest(BaseModel):
    game_id: str = "local"
    player_name: str
    tiles: List[str]

@app.post("/api/init")
async def init_game(req: Union[List[PlayerConfig], InitGameRequest] = Body(...)):
    if isinstance(req, list):
        game_id = "local"
        players = req
    else:
        game_id = req.game_id
        players = req.players
        
    config = [p.model_dump() for p in players]
    gs = GameState(config)
    games[game_id] = gs
    gs.log("Game initialized.")
    if game_id in restart_proposals:
        del restart_proposals[game_id]
    return {"status": "ok", "message": "Game started"}

@app.post("/api/join")
async def join_game(req: JoinGameRequest):
    if req.game_id not in games:
        # Create game if not exists for online mode
        gs = GameState([req.player.model_dump()])
        games[req.game_id] = gs
        gs.log(f"{req.player.name} created the game.")
        return {"status": "ok", "message": "Game created and joined"}
        
    game_state = games[req.game_id]
    
    # Check if player already exists
    for p in game_state.players:
        if p.name == req.player.name:
            return {"status": "ok", "message": "Rejoined game"}
            
    # Add new player
    from game import Player
    from scrabble import draw_tiles
    
    new_player = Player(**req.player.model_dump())
    new_player.rack = draw_tiles(game_state.bag, 7)
    game_state.players.append(new_player)
    game_state.log(f"{req.player.name} joined the game.")
    return {"status": "ok", "message": "Joined game"}

@app.post("/api/restart/propose")
async def propose_restart(game_id: str, player_name: str):
    if game_id not in games:
        raise HTTPException(status_code=400, detail="Game not found")
    
    # In local mode, just restart immediately
    if game_id == "local":
        game_state = games[game_id]
        config = [{"name": p.name, "is_ai": p.is_ai, "difficulty": p.difficulty} for p in game_state.players]
        games[game_id] = GameState(config)
        games[game_id].log("Game restarted.")
        return {"status": "restarted"}

    now = time.time()
    restart_proposals[game_id] = {
        "proposer": player_name,
        "expires_at": now + 30,
        "votes": {player_name}
    }
    games[game_id].log(f"{player_name} proposed a restart.")
    return {"status": "ok", "message": "Restart proposed"}

@app.post("/api/restart/vote")
async def vote_restart(req: RestartVoteRequest):
    game_id = req.game_id
    if game_id not in restart_proposals:
        return {"status": "error", "message": "No active restart proposal"}
    
    proposal = restart_proposals[game_id]
    if time.time() > proposal["expires_at"]:
        del restart_proposals[game_id]
        games[game_id].log("Restart proposal expired.")
        return {"status": "expired", "message": "Restart proposal expired"}
    
    if req.accept:
        proposal["votes"].add(req.player_name)
        
        # Check if all human players agreed
        game_state = games[game_id]
        human_players = {p.name for p in game_state.players if not p.is_ai}
        
        if human_players.issubset(proposal["votes"]):
            # Everyone agreed! Restart.
            config = [{"name": p.name, "is_ai": p.is_ai, "difficulty": p.difficulty} for p in game_state.players]
            games[game_id] = GameState(config)
            del restart_proposals[game_id]
            games[game_id].log("Game restarted by unanimous agreement.")
            return {"status": "restarted"}
        
        return {"status": "voted", "message": "Vote recorded"}
    else:
        del restart_proposals[game_id]
        games[game_id].log(f"Restart proposal rejected by {req.player_name}.")
        return {"status": "cancelled", "message": "Restart proposal rejected"}

@app.get("/api/state")
async def get_state(game_id: str = "local", player_name: Optional[str] = None):
    if game_id not in games:
        raise HTTPException(status_code=400, detail="Game not initialized")
    
    game_state = games[game_id]
    if not game_state.players:
        raise HTTPException(status_code=400, detail="No players in game")
        
    current = game_state.get_current_player()
    
    def get_rack(p):
        if game_id == "local":
            return p.rack if not p.is_ai or p == current else ["?"] * len(p.rack)
        else:
            # Online mode
            if p.is_ai:
                return ["?"] * len(p.rack)
            if player_name and p.name == player_name:
                return p.rack
            return ["?"] * len(p.rack)

    restart_info = None
    if game_id in restart_proposals:
        prop = restart_proposals[game_id]
        if time.time() < prop["expires_at"]:
            restart_info = {
                "proposer": prop["proposer"],
                "time_left": max(0, int(prop["expires_at"] - time.time())),
                "voted": player_name in prop["votes"] if player_name else False
            }
        else:
            del restart_proposals[game_id]

    return {
        "turn": game_state.current_turn,
        "current_player": current.name,
        "is_ai": current.is_ai,
        "players": [
            {
                "name": p.name,
                "score": p.score,
                "rack": get_rack(p)
            } for p in game_state.players
        ],
        "tiles_remaining": len(game_state.bag),
        "game_over": game_state.game_over,
        "board": game_state.board,
        "restart_info": restart_info,
        "logs": game_state.logs
    }

@app.post("/api/play")
async def play_word(req: PlayWordRequest):
    if req.game_id not in games:
        raise HTTPException(status_code=400, detail="Game not found")
    game_state = games[req.game_id]
    
    current = game_state.get_current_player()
    if req.player_name and current.name != req.player_name:
        return {"status": "invalid", "message": f"Not your turn. It's {current.name}'s turn."}
            
    word = req.word.upper()
    
    valid, msg = game_state.validate_move(word, req.row, req.col, req.horizontal)
    if valid:
        score, explanation = game_state.play_word(current, word, req.row, req.col, req.horizontal)
        return {"status": "success", "word": word, "score": score, "explanation": explanation}
    else:
        return {"status": "invalid", "message": msg}

@app.post("/api/ai_play")
async def ai_play(game_id: str = "local"):
    if game_id not in games:
        raise HTTPException(status_code=400, detail="Game not found")
    game_state = games[game_id]
    
    current = game_state.get_current_player()
    if not current.is_ai:
        return {"status": "error", "message": "Not an AI turn"}
    
    move = game_state.get_ai_move(current)
    if move:
        word, row, col, horizontal = move
        score, explanation = game_state.play_word(current, word, row, col, horizontal)
        return {
            "status": "success", 
            "word": word, 
            "score": score, 
            "explanation": explanation,
            "row": row, 
            "col": col, 
            "horizontal": horizontal
        }
    else:
        game_state.pass_turn()
        return {"status": "pass", "message": "AI passed turn"}

@app.post("/api/pass")
async def pass_turn(game_id: str = "local", player_name: Optional[str] = None):
    if game_id not in games:
        raise HTTPException(status_code=400, detail="Game not found")
    game_state = games[game_id]
    current = game_state.get_current_player()
    
    if player_name and current.name != player_name:
         return {"status": "invalid", "message": f"Not your turn. It's {current.name}'s turn."}
         
    game_state.pass_turn()
    return {"status": "success"}

@app.post("/api/exchange")
async def exchange_tiles(req: ExchangeTilesRequest):
    if req.game_id not in games:
        raise HTTPException(status_code=400, detail="Game not found")
    game_state = games[req.game_id]
    current = game_state.get_current_player()
    
    if current.name != req.player_name:
        return {"status": "invalid", "message": f"Not your turn. It's {current.name}'s turn."}
        
    success, msg = game_state.exchange_tiles(current, req.tiles)
    if success:
        return {"status": "success"}
    else:
        return {"status": "invalid", "message": msg}

@app.get("/", response_class=HTMLResponse)
async def read_index():
    return FileResponse("index.html")

# To run: uvicorn app:app --reload
if __name__ == "__main__":
    import uvicorn
    uvicorn.run("app:app", host="0.0.0.0", port=5000, reload=True)
