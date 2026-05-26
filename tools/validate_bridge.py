#!/usr/bin/env python3
"""Nigel Bridge Validator — test the Python engine HTTP endpoints."""

import json
import sys
import time
import urllib.request
import urllib.error

PORT = 19654
BASE_URL = f"http://127.0.0.1:{PORT}"

def test_health():
    """Test that the server is responding."""
    try:
        req = urllib.request.Request(f"{BASE_URL}/docs")
        with urllib.request.urlopen(req, timeout=5) as resp:
            if resp.status == 200:
                print("[PASS] Health check: server responding on port", PORT)
                return True
    except Exception as e:
        print(f"[FAIL] Health check: {e}")
    return False

def test_validate():
    """Test /validate endpoint with a simple word placement."""
    empty_board = [[None for _ in range(15)] for _ in range(15)]
    payload = {
        "board": empty_board,
        "word": "HELLO",
        "row": 7,
        "col": 5,
        "horizontal": True
    }
    try:
        data = json.dumps(payload).encode("utf-8")
        req = urllib.request.Request(
            f"{BASE_URL}/validate",
            data=data,
            headers={"Content-Type": "application/json"},
            method="POST"
        )
        with urllib.request.urlopen(req, timeout=10) as resp:
            result = json.loads(resp.read().decode("utf-8"))
            if result.get("valid"):
                print(f"[PASS] Validate: HELLO at (7,5) H → valid, score={result.get('score', 0)}")
                return True
            else:
                print(f"[FAIL] Validate: HELLO rejected — {result.get('message', 'unknown')}")
                return False
    except Exception as e:
        print(f"[FAIL] Validate request failed: {e}")
        return False

def test_ai_move():
    """Test /ai_move endpoint with a simple board state."""
    board = [[None for _ in range(15)] for _ in range(15)]
    # Place "HELLO" on the board at row 7, col 5
    for i, letter in enumerate("HELLO"):
        board[7][5 + i] = letter

    payload = {
        "board": board,
        "rack": ["A", "T", "S", "R", "E", "I", "N"],
        "difficulty": "beginner"
    }
    try:
        data = json.dumps(payload).encode("utf-8")
        req = urllib.request.Request(
            f"{BASE_URL}/ai_move",
            data=data,
            headers={"Content-Type": "application/json"},
            method="POST"
        )
        with urllib.request.urlopen(req, timeout=30) as resp:
            result = json.loads(resp.read().decode("utf-8"))
            if result.get("found"):
                print(f"[PASS] AI Move: found word \"{result.get('word', '')}\" at ({result.get('row', '')},{result.get('col', '')}) score={result.get('score', 0)}")
                return True
            else:
                print("[FAIL] AI Move: no valid move found")
                return False
    except Exception as e:
        print(f"[FAIL] AI Move request failed: {e}")
        return False

def test_validate_with_existing_tiles():
    """Test /validate with tiles already on the board — the key bug scenario."""
    board = [[None for _ in range(15)] for _ in range(15)]
    # Place "HE" on the board (existing tiles)
    board[7][5] = "H"
    board[7][6] = "E"
    # Player wants to play "HELLO" starting at (7,5)
    # The "HE" is already there, player needs to place "LLO" at (7,7)-(7,9)
    # But validate gets the board WITHOUT the player's new tiles
    # and the word "HELLO" which includes both existing and new letters
    payload = {
        "board": board,
        "word": "HELLO",
        "row": 7,
        "col": 5,
        "horizontal": True
    }
    try:
        data = json.dumps(payload).encode("utf-8")
        req = urllib.request.Request(
            f"{BASE_URL}/validate",
            data=data,
            headers={"Content-Type": "application/json"},
            method="POST"
        )
        with urllib.request.urlopen(req, timeout=10) as resp:
            result = json.loads(resp.read().decode("utf-8"))
            if result.get("valid"):
                print(f"[PASS] Validate with existing tiles: HELLO over HE → valid, score={result.get('score', 0)}")
                return True
            else:
                msg = result.get('message', 'unknown')
                if "at least one new tile" in msg.lower():
                    print(f"[FAIL] Validate with existing tiles: got the 'at least one new tile' bug — {msg}")
                else:
                    print(f"[FAIL] Validate with existing tiles: {msg}")
                return False
    except Exception as e:
        print(f"[FAIL] Validate with existing tiles request failed: {e}")
        return False

def main():
    print("=== Nigel Bridge Validator ===\n")

    results = []

    print("1. Health check...")
    results.append(test_health())

    if not results[0]:
        print("\nServer not running. Start the app first: open Nigel.app")
        sys.exit(1)

    print("\n2. Validate empty board word...")
    results.append(test_validate())

    print("\n3. Validate with existing tiles...")
    results.append(test_validate_with_existing_tiles())

    print("\n4. AI move...")
    results.append(test_ai_move())

    print(f"\n=== Results: {sum(results)}/{len(results)} passed ===")
    if all(results):
        print("All tests passed!")
        sys.exit(0)
    else:
        print("Some tests failed.")
        sys.exit(1)

if __name__ == "__main__":
    main()