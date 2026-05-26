// Nigel Analysis Bridge — Bun script using scrabble-solver for post-game analysis
// Reads JSON requests from stdin line-by-line, outputs results to stdout
// Keeps running until stdin closes

import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { Board, Tile } from "@scrabble-solver/types";
import { solve } from "@scrabble-solver/solver";
import { languages } from "@scrabble-solver/configs";
import { Trie } from "@kamilmielnik/trie";

// ---- Load dictionary and build trie once at startup ----
const dictPath = fileURLToPath(new URL("twl06.txt", import.meta.url));
const words = readFileSync(dictPath, "utf-8")
  .split(/\r?\n/)
  .map((w) => w.trim().toLowerCase())
  .filter((w) => w.length > 0);

const trie = Trie.fromArray(words);
console.error(`[Nigel Bridge] Trie ready: ${words.length} words`);

const config = languages.englishUsScrabble;

function processJSON(line: string) {
  try {
    const req = JSON.parse(line);
    const stringRows: string[] = [];
    for (let y = 0; y < 15; y++) {
      let row = "";
      for (let x = 0; x < 15; x++) {
        const cell = req.board?.[y]?.[x];
        row += cell && cell.character ? cell.character.toLowerCase() : " ";
      }
      stringRows.push(row);
    }

    const board = Board.fromStringArray(stringRows);
    const tiles: Tile[] = (req.rack || []).map(
      (c: string) => new Tile({ character: c.toLowerCase() }),
    );

    const results = solve(trie, config, board, tiles);
    const moves = results.map((r) => {
      const word = r.cells.map((c) => c.tile.character).join("").toUpperCase();
      return { word, score: r.points };
    });

    // Deduplicate keeping highest score
    const unique = new Map<string, number>();
    for (const m of moves) {
      if (!unique.has(m.word) || unique.get(m.word)! < m.score) {
        unique.set(m.word, m.score);
      }
    }
    const final = Array.from(unique.entries())
      .map(([word, score]) => ({ word, score }))
      .sort((a, b) => a.score - b.score);

    console.log(JSON.stringify({ moves: final }));
  } catch (e) {
    console.error(`[Nigel Bridge] Error: ${String(e)}`);
    console.log(JSON.stringify({ moves: [] }));
  }
}

// Read stdin line-by-line (Bun-compatible)
const decoder = new TextDecoder();
let buffer = "";

async function main() {
  for await (const chunk of process.stdin as unknown as AsyncIterable<Uint8Array>) {
    buffer += decoder.decode(chunk);
    const lines = buffer.split("\n");
    buffer = lines.pop() || "";
    for (const l of lines) {
      if (l.trim()) processJSON(l.trim());
    }
  }
  if (buffer.trim()) processJSON(buffer.trim());
}

main().catch((e) => {
  console.error(`[Nigel Bridge] Fatal: ${String(e)}`);
  process.exit(1);
});
