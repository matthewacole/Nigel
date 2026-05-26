import random
from collections import Counter
import os

# Scrabble Letter Scores
LETTER_SCORES = {
    'E': 1, 'A': 1, 'I': 1, 'O': 1, 'N': 1, 'R': 1, 'T': 1, 'L': 1, 'S': 1, 'U': 1,
    'D': 2, 'G': 2,
    'B': 3, 'C': 3, 'M': 3, 'P': 3,
    'F': 4, 'H': 4, 'V': 4, 'W': 4, 'Y': 4,
    'K': 5,
    'J': 8, 'X': 8,
    'Q': 10, 'Z': 10
}

# Scrabble Tile Distribution
TILE_DISTRIBUTION = {
    'E': 12, 'A': 9, 'I': 9, 'O': 8, 'N': 6, 'R': 6, 'T': 6,
    'L': 4, 'S': 4, 'U': 4, 'D': 4, 'G': 3,
    'B': 2, 'C': 2, 'M': 2, 'P': 2, 'F': 2, 'H': 2, 'V': 2, 'W': 2, 'Y': 2,
    'K': 1, 'J': 1, 'X': 1, 'Q': 1, 'Z': 1
}

def create_bag():
    """Creates a full bag of tiles based on the distribution."""
    bag = []
    for letter, count in TILE_DISTRIBUTION.items():
        bag.extend([letter] * count)
    return bag

def calculate_score(word):
    """Calculates the basic score for a word."""
    return sum(LETTER_SCORES.get(char.upper(), 0) for char in word)

def draw_tiles(bag, amount):
    """Draws a specified amount of tiles from the bag."""
    drawn = []
    for _ in range(amount):
        if not bag:
            break
        tile = random.choice(bag)
        bag.remove(tile)
        drawn.append(tile)
    return drawn

def load_dictionary(filepath="dictionary.txt"):
    """Loads valid words from the dictionary file."""
    if not os.path.exists(filepath):
        return set()
    with open(filepath, 'r') as f:
        # Assuming one word per line, case insensitive
        return set(line.strip().upper() for line in f)

def get_valid_words(rack, valid_words_set):
    """Finds all valid dictionary words given a set of tiles."""
    valid_plays = []
    rack_counter = Counter(rack)
    
    for word in valid_words_set:
        word_counter = Counter(word)
        # Check if word can be formed by the rack
        # A word can be formed if for every letter, the count in word is <= count in rack
        can_form = True
        for letter, count in word_counter.items():
            if rack_counter[letter] < count:
                can_form = False
                break
        if can_form:
            valid_plays.append(word)
            
    return valid_plays

def get_longest_word(valid_words):
    """Finds the longest valid word."""
    if not valid_words:
        return None
    return max(valid_words, key=len)

def get_highest_scoring_word(valid_words):
    """Finds the highest scoring word."""
    if not valid_words:
        return None
    return max(valid_words, key=calculate_score)

def get_highest_scoring_word_with_triple(valid_words):
    """Finds the highest scoring word if any one of its letters can score triple."""
    if not valid_words:
        return None
        
    best_word = None
    best_score = -1
    
    for word in valid_words:
        # To maximize the score with a single triple letter score,
        # we should place the highest value letter of the word on the triple letter square.
        base_score = calculate_score(word)
        highest_letter_value = max((LETTER_SCORES.get(char, 0) for char in word), default=0)
        # The bonus is simply 2x the highest letter value (since it's already counted 1x in base_score)
        score_with_triple = base_score + (highest_letter_value * 2)
        
        if score_with_triple > best_score:
            best_score = score_with_triple
            best_word = word
            
    return best_word, best_score

if __name__ == "__main__":
    # Task 1: Calculate score
    print("Score for GUARDIAN:", calculate_score("GUARDIAN"))
    
    # Task 2 & 3: Assign tiles
    bag = create_bag()
    rack = draw_tiles(bag, 7)
    print("Drawn rack:", rack)
    
    # Task 4, 5, 6, 7
    dictionary = load_dictionary()
    valid = get_valid_words(rack, dictionary)
    print(f"Found {len(valid)} valid words")
    
    if valid:
        longest = get_longest_word(valid)
        print("Longest word:", longest)
        
        highest = get_highest_scoring_word(valid)
        print("Highest scoring word:", highest, "Score:", calculate_score(highest))
        
        highest_triple, triple_score = get_highest_scoring_word_with_triple(valid)
        print("Highest scoring with 1 triple letter:", highest_triple, "Score:", triple_score)
