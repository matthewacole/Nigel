#!/usr/bin/env python3
"""Nigel Game Log Parser — extract and analyze JSON logs from HTML game reports."""

import json
import re
import sys
from html.parser import HTMLParser


class LogExtractor(HTMLParser):
    """Extract JSON from <script id="nigel-log"> tags in HTML."""

    def __init__(self):
        super().__init__()
        self.in_code_tag = False
        self.code_id = None
        self.json_content = ""
        self.all_code_content = []

    def handle_starttag(self, tag, attrs):
        if tag == "code":
            attrs_dict = dict(attrs)
            self.code_id = attrs_dict.get("id", "")
            if self.code_id == "nigel-log":
                self.in_code_tag = True
                self.json_content = ""

    def handle_endtag(self, tag):
        if tag == "code" and self.in_code_tag:
            self.in_code_tag = False
            self.all_code_content.append(self.json_content)
            self.json_content = ""

    def handle_data(self, data):
        if self.in_code_tag:
            self.json_content += data


def extract_log(html_path):
    """Extract and parse the JSON log from an HTML game report."""
    with open(html_path, "r", encoding="utf-8") as f:
        content = f.read()

    parser = LogExtractor()
    parser.feed(content)

    if not parser.all_code_content:
        print("No JSON log found in report. The report may be from an older version.")
        return None

    raw_json = parser.all_code_content[0]

    # Unescape HTML entities
    raw_json = raw_json.replace("&amp;", "&").replace("&lt;", "<").replace("&gt;", ">").replace("&quot;", '"')

    try:
        data = json.loads(raw_json)
        return data
    except json.JSONDecodeError as e:
        print(f"JSON parse error: {e}")
        print(f"First 200 chars: {raw_json[:200]}")
        return None


def print_summary(data):
    """Print a human-readable summary of the log."""
    entries = data.get("log_entries", [])
    if not entries:
        print("No log entries found.")
        return

    print(f"Total entries: {len(entries)}")
    print(f"Version: {data.get('nigel_version', 'unknown')}")
    print()

    # Group by category
    categories = {}
    for entry in entries:
        cat = entry.get("category", "UNKNOWN")
        categories.setdefault(cat, []).append(entry)

    for cat, cat_entries in sorted(categories.items()):
        print(f"--- {cat} ({len(cat_entries)} entries) ---")
        for entry in cat_entries[:5]:
            turn = entry.get("turn", "?")
            player = entry.get("player", "?")
            msg = entry.get("message", "")
            print(f"  T{turn} {player}: {msg[:100]}{'...' if len(msg) > 100 else ''}")
        if len(cat_entries) > 5:
            print(f"  ... and {len(cat_entries) - 5} more")
        print()


def filter_by_category(data, category):
    """Filter log entries by category."""
    entries = data.get("log_entries", [])
    return [e for e in entries if e.get("category", "").upper() == category.upper()]


def filter_by_turn(data, turn_number):
    """Filter log entries by turn number."""
    entries = data.get("log_entries", [])
    return [e for e in entries if e.get("turn", -1) == turn_number]


def main():
    if len(sys.argv) < 2:
        print("Usage: python3 parse_game_log.py <report.html> [--category CAT] [--turn N] [--summary]")
        print()
        print("Options:")
        print("  --category CAT   Filter by category (SERVER, VALIDATE, AI, PLAY, etc.)")
        print("  --turn N         Filter by turn number")
        print("  --summary        Print a summary overview")
        sys.exit(1)

    html_path = sys.argv[1]
    data = extract_log(html_path)
    if data is None:
        sys.exit(1)

    # Parse options
    category = None
    turn = None
    summary = False

    i = 2
    while i < len(sys.argv):
        if sys.argv[i] == "--category" and i + 1 < len(sys.argv):
            category = sys.argv[i + 1]
            i += 2
        elif sys.argv[i] == "--turn" and i + 1 < len(sys.argv):
            turn = int(sys.argv[i + 1])
            i += 2
        elif sys.argv[i] == "--summary":
            summary = True
            i += 1
        else:
            i += 1

    if summary:
        print_summary(data)
    elif category:
        filtered = filter_by_category(data, category)
        print(json.dumps(filtered, indent=2))
    elif turn is not None:
        filtered = filter_by_turn(data, turn)
        print(json.dumps(filtered, indent=2))
    else:
        # Default: pretty-print all
        print(json.dumps(data, indent=2))


if __name__ == "__main__":
    main()