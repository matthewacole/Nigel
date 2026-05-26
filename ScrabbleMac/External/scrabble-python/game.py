from scrabble import create_bag, draw_tiles, load_dictionary, get_valid_words, get_highest_scoring_word, calculate_score, LETTER_SCORES

BOARD_MODIFIERS = [
    "TW,  ,  ,DL,  ,  ,  ,TW,  ,  ,  ,DL,  ,  ,TW",
    "  ,DW,  ,  ,  ,TL,  ,  ,  ,TL,  ,  ,  ,DW,  ",
    "  ,  ,DW,  ,  ,  ,DL,  ,DL,  ,  ,  ,DW,  ,  ",
    "DL,  ,  ,DW,  ,  ,  ,DL,  ,  ,  ,DW,  ,  ,DL",
    "  ,  ,  ,  ,DW,  ,  ,  ,  ,  ,DW,  ,  ,  ,  ",
    "  ,TL,  ,  ,  ,TL,  ,  ,  ,TL,  ,  ,  ,TL,  ",
    "  ,  ,DL,  ,  ,  ,DL,  ,DL,  ,  ,  ,DL,  ,  ",
    "TW,  ,  ,DL,  ,  ,  ,CE,  ,  ,  ,DL,  ,  ,TW",
    "  ,  ,DL,  ,  ,  ,DL,  ,DL,  ,  ,  ,DL,  ,  ",
    "  ,TL,  ,  ,  ,TL,  ,  ,  ,TL,  ,  ,  ,TL,  ",
    "  ,  ,  ,  ,DW,  ,  ,  ,  ,  ,DW,  ,  ,  ,  ",
    "DL,  ,  ,DW,  ,  ,  ,DL,  ,  ,  ,DW,  ,  ,DL",
    "  ,  ,DW,  ,  ,  ,DL,  ,DL,  ,  ,  ,DW,  ,  ",
    "  ,DW,  ,  ,  ,TL,  ,  ,  ,TL,  ,  ,  ,DW,  ",
    "TW,  ,  ,DL,  ,  ,  ,TW,  ,  ,  ,DL,  ,  ,TW"
]
BOARD_MODIFIERS = [[cell.strip() for cell in row.split(',')] for row in BOARD_MODIFIERS]

class Player:
    def __init__(self, name, is_ai=False, difficulty="beginner"):
        self.name = name
        self.rack = []
        self.score = 0
        self.is_ai = is_ai
        self.difficulty = difficulty

class GameState:
    def __init__(self, players):
        self.bag = create_bag()
        self.players = [Player(**p) if isinstance(p, dict) else p for p in players]
        self.current_turn = 0
        self.dictionary = load_dictionary()
        self.game_over = False
        self.board = [[None for _ in range(15)] for _ in range(15)]
        self.logs = []
        self.consecutive_scoreless_turns = 0
        
        # Initial draw
        for player in self.players:
            player.rack = draw_tiles(self.bag, 7)

    def log(self, msg):
        self.logs.append(msg)

    def get_current_player(self):
        return self.players[self.current_turn]

    def _next_turn(self):
        self.current_turn = (self.current_turn + 1) % len(self.players)

    def _end_game(self, winner_who_emptied_rack=None):
        self.game_over = True
        self.log("<strong>GAME OVER!</strong>")
        
        from scrabble import LETTER_SCORES
        total_remaining_penalty = 0
        
        # 1. Deduct remaining tiles from each player
        for p in self.players:
            penalty = sum(LETTER_SCORES.get(tile.upper(), 0) for tile in p.rack)
            p.score -= penalty
            total_remaining_penalty += penalty
            if penalty > 0:
                self.log(f"{p.name} remaining tiles penalty: -{penalty}")
        
        # 2. If someone emptied their rack, they get the bonus
        if winner_who_emptied_rack:
            # Re-add their own penalty which was deducted in step 1 (they have 0 tiles, so penalty is 0, but total_remaining_penalty includes others)
            # Actually, Scrabble rule: The player who ends the game gets the sum of all other players' remaining tiles.
            # My total_remaining_penalty already contains all players' penalties.
            # Since winner's penalty is 0, total_remaining_penalty is sum of others.
            winner_who_emptied_rack.score += total_remaining_penalty
            self.log(f"<strong>{winner_who_emptied_rack.name}</strong> emptied their rack! Bonus: +{total_remaining_penalty}")
            
        # 3. Log final rankings
        final_scores = sorted(self.players, key=lambda p: p.score, reverse=True)
        self.log("<strong>FINAL STANDINGS:</strong>")
        for i, p in enumerate(final_scores):
            self.log(f"{i+1}. {p.name}: {p.score} points")

    def pass_turn(self):
        p = self.get_current_player()
        self.log(f"{p.name} passed turn.")
        self.consecutive_scoreless_turns += 1
        if self.consecutive_scoreless_turns >= len(self.players) * 2:
            self.log("All players passed twice.")
            self._end_game()
        else:
            self._next_turn()

    def exchange_tiles(self, player, tiles_to_exchange):
        if len(self.bag) < 7:
            return False, "Not enough tiles in bag to exchange (minimum 7 required)."
        
        # Check if player has the tiles
        from collections import Counter
        rack_counts = Counter(player.rack)
        exchange_counts = Counter(tiles_to_exchange)
        
        for char, count in exchange_counts.items():
            if rack_counts[char] < count:
                return False, f"You don't have enough {char} tiles."
        
        # Remove tiles from rack
        for char in tiles_to_exchange:
            player.rack.remove(char)
        
        # Draw new tiles
        new_tiles = draw_tiles(self.bag, len(tiles_to_exchange))
        
        # Put old tiles back in bag
        self.bag.extend(tiles_to_exchange)
        import random
        random.shuffle(self.bag)
        
        # Add new tiles to rack
        player.rack.extend(new_tiles)
        
        self.log(f"<strong>{player.name}</strong> exchanged <strong>{len(tiles_to_exchange)}</strong> tiles.")
        self.consecutive_scoreless_turns += 1
        if self.consecutive_scoreless_turns >= len(self.players) * 2:
            self.log("All players passed twice.")
            self._end_game()
        else:
            self._next_turn()
        return True, "Success"

    def is_board_empty(self):
        for r in range(15):
            for c in range(15):
                if self.board[r][c]:
                    return False
        return True

    def validate_move(self, word, row, col, horizontal):
        """Strict Scrabble rule validation including extensions and cross-words."""
        if not word: return False, "No word provided"
        
        # 1. Fit on board
        if horizontal:
            if col < 0 or col + len(word) > 15: return False, "Word goes off the board"
        else:
            if row < 0 or row + len(word) > 15: return False, "Word goes off the board"

        # Temporary board state to check connectivity and form words
        temp_board = [r[:] for r in self.board]
        is_empty = self.is_board_empty()
        touches_existing = False
        covers_center = False
        new_tiles_placed = 0

        for i in range(len(word)):
            r = row if horizontal else row + i
            c = col + i if horizontal else col
            
            if r == 7 and c == 7: covers_center = True
            
            if self.board[r][c]:
                if self.board[r][c] != word[i]:
                    return False, f"Conflict at {r},{c}: Board has {self.board[r][c]}, word has {word[i]}"
                touches_existing = True
            else:
                temp_board[r][c] = word[i]
                new_tiles_placed += 1
                for dr, dc in [(0,1), (0,-1), (1,0), (-1,0)]:
                    nr, nc = r + dr, c + dc
                    if 0 <= nr < 15 and 0 <= nc < 15 and self.board[nr][nc]:
                        touches_existing = True

        if new_tiles_placed == 0:
            return False, "At least one new tile must be placed"

        if is_empty:
            if not covers_center: return False, "First word must cover the center star (7,7)"
        else:
            if not touches_existing: return False, "Word must be connected to existing tiles"

        # Dictionary Checks
        def get_word_at(b, r, c, h):
            sr, sc = r, c
            while True:
                nr, nc = (sr, sc - 1) if h else (sr - 1, sc)
                if 0 <= nr < 15 and 0 <= nc < 15 and b[nr][nc]: sr, sc = nr, nc
                else: break
            res = ""
            cr, cc = sr, sc
            while 0 <= cr < 15 and 0 <= cc < 15 and b[cr][cc]:
                res += b[cr][cc]
                cr, cc = (cr, cc + 1) if h else (cr + 1, cc)
            return res

        main_w = get_word_at(temp_board, row, col, horizontal)
        if len(main_w) > 1 and main_w.upper() not in self.dictionary:
            return False, f"Invalid main word: '{main_w}'"

        for i in range(len(word)):
            r = row if horizontal else row + i
            c = col + i if horizontal else col
            if not self.board[r][c]:
                cw = get_word_at(temp_board, r, c, not horizontal)
                if len(cw) > 1 and cw.upper() not in self.dictionary:
                    return False, f"Invalid cross word: '{cw}'"

        return True, "Success"

    def get_word_coords(self, b, r, c, h):
        sr, sc = r, c
        while True:
            nr, nc = (sr, sc - 1) if h else (sr - 1, sc)
            if 0 <= nr < 15 and 0 <= nc < 15 and b[nr][nc]: sr, sc = nr, nc
            else: break
        coords = []
        cr, cc = sr, sc
        while 0 <= cr < 15 and 0 <= cc < 15 and b[cr][cc]:
            coords.append((cr, cc))
            cr, cc = (cr, cc + 1) if h else (cr + 1, cc)
        return coords

    def calculate_move_score(self, word, row, col, horizontal):
        temp_board = [r[:] for r in self.board]
        new_coords = []
        for i in range(len(word)):
            r = row if horizontal else row + i
            c = col + i if horizontal else col
            if not temp_board[r][c]:
                temp_board[r][c] = word[i]
                new_coords.append((r, c))
        
        total_score = 0
        all_word_data = []
        
        # 1. Main Word
        all_word_data.append(self.get_word_data(temp_board, row, col, horizontal))
        
        # 2. Cross Words
        for nr, nc in new_coords:
            cw_str, cw_coords = self.get_continuous_word_data(temp_board, nr, nc, not horizontal)
            if len(cw_str) > 1:
                # Avoid duplicates (one tile can only be part of one cross-word in its orientation)
                if cw_coords not in [d[1] for d in all_word_data]:
                    all_word_data.append((cw_str, cw_coords))

        explanation = []
        from scrabble import LETTER_SCORES
        
        for w_str, w_coords in all_word_data:
            if len(w_str) < 2:
                continue
                
            word_points = 0
            word_mult = 1
            calc_str = ""
            
            for wr, wc in w_coords:
                letter = temp_board[wr][wc]
                l_val = LETTER_SCORES.get(letter.upper(), 0)
                l_calc = f"{letter}:{l_val}"
                
                if (wr, wc) in new_coords:
                    m = BOARD_MODIFIERS[wr][wc]
                    if m == 'DL':
                        l_val *= 2
                        l_calc = f"{letter}:{l_val//2}x2"
                    elif m == 'TL':
                        l_val *= 3
                        l_calc = f"{letter}:{l_val//3}x3"
                    elif m == 'DW' or m == 'CE':
                        word_mult *= 2
                    elif m == 'TW':
                        word_mult *= 3
                
                word_points += l_val
                calc_str += (l_calc + " + ")
            
            calc_str = calc_str.strip(" + ")
            word_total = word_points * word_mult
            
            exp_line = f"{w_str}: ({calc_str})"
            if word_mult > 1:
                exp_line += f" x {word_mult}"
            exp_line += f" = {word_total}"
            explanation.append(exp_line)
            total_score += word_total

        if len(new_coords) == 7:
            total_score += 50
            explanation.append("BINGO! +50 points")
            
        return total_score, explanation

    def get_continuous_word_data(self, board_state, r, c, horiz):
        """Helper to get full word string and the coordinates of tiles forming it."""
        # Scan backwards
        start_r, start_c = r, c
        while True:
            nr, nc = (start_r, start_c - 1) if horiz else (start_r - 1, start_c)
            if 0 <= nr < 15 and 0 <= nc < 15 and board_state[nr][nc]:
                start_r, start_c = nr, nc
            else:
                break
        
        # Scan forwards to build word and gather coords
        res = ""
        coords = []
        curr_r, curr_c = start_r, start_c
        while 0 <= curr_r < 15 and 0 <= curr_c < 15 and board_state[curr_r][curr_c]:
            res += board_state[curr_r][curr_c]
            coords.append((curr_r, curr_c))
            curr_r, curr_c = (curr_r, curr_c + 1) if horiz else (curr_r + 1, curr_c)
        return res, coords

    def get_word_data(self, b, r, c, h):
        """Helper for calculation logic."""
        s, co = self.get_continuous_word_data(b, r, c, h)
        return s, co

    def play_word(self, player, word, row=None, col=None, horizontal=True):
        explanation = []
        if row is not None and col is not None:
            v, m = self.validate_move(word, row, col, horizontal)
            if not v: return 0, []
            score, explanation = self.calculate_move_score(word, row, col, horizontal)
            for i in range(len(word)):
                r = row if horizontal else row + i
                c = col + i if horizontal else col
                if not self.board[r][c]:
                    if word[i] in player.rack: player.rack.remove(word[i])
                self.board[r][c] = word[i]
            
            self.log(f"<strong>{player.name}</strong> played <strong>{word}</strong> for <strong>{score}</strong> points!")
            for exp in explanation:
                self.log(f'<span style="color: #666; font-size: 11px;">- {exp}</span>')
        else:
            score = calculate_score(word)
            for char in word:
                if char in player.rack: player.rack.remove(char)
            self.log(f"<strong>{player.name}</strong> played <strong>{word}</strong> for <strong>{score}</strong> points!")

        player.score += score
        needed = 7 - len(player.rack)
        new_tiles = draw_tiles(self.bag, needed)
        player.rack.extend(new_tiles)
        self.consecutive_scoreless_turns = 0
        if not self.bag and not player.rack: 
            self._end_game(player)
        else:
            self._next_turn()
        return score, explanation

    def get_ai_move(self, player):
        if not player.is_ai: return None
        legal_moves = []
        is_empty = self.is_board_empty()
        all_valid_words = get_valid_words(player.rack, self.dictionary)
        
        if is_empty:
            for word in all_valid_words:
                for i in range(len(word)):
                    v, _ = self.validate_move(word, 7, 7-i, True)
                    if v: legal_moves.append((word, 7, 7-i, True))
                    v, _ = self.validate_move(word, 7-i, 7, False)
                    if v: legal_moves.append((word, 7-i, 7, False))
        else:
            anchors = [(r, c) for r in range(15) for c in range(15) if self.board[r][c]]
            for word in all_valid_words:
                for r, c in anchors:
                    for i in range(len(word)):
                        for dr, dc in [(0,0), (0,1), (0,-1), (1,0), (-1,0)]:
                            nr, nc = r + dr, c + dc
                            # Bounds check before calling validate_move
                            if 0 <= nr < 15 and 0 <= nc - i < 15 and nc - i + len(word) <= 15:
                                v, _ = self.validate_move(word, nr, nc - i, True)
                                if v: legal_moves.append((word, nr, nc - i, True))
                            
                            if 0 <= nr - i < 15 and nr - i + len(word) <= 15 and 0 <= nc < 15:
                                v, _ = self.validate_move(word, nr - i, nc, False)
                                if v: legal_moves.append((word, nr - i, nc, False))

        if not legal_moves: return None
        legal_moves = list(set(legal_moves))
        # Ranking by score only
        legal_moves.sort(key=lambda m: self.calculate_move_score(m[0], m[1], m[2], m[3])[0])
        if player.difficulty == "expert": return legal_moves[-1]
        elif player.difficulty == "intermediate": return legal_moves[len(legal_moves)//2]
        else: return legal_moves[0]
