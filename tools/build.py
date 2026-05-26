#!/usr/bin/env python3
"""Nigel Build Tool — deterministic build wrapper for the WAT framework."""

import subprocess
import sys
import os

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
PROJECT_DIR = os.path.join(SCRIPT_DIR, "..", "ScrabbleMac")
BUILD_SCRIPT = os.path.join(PROJECT_DIR, "Scripts", "build_app.sh")

def main():
    print("=== Nigel Build Tool ===")
    print(f"Project dir: {PROJECT_DIR}")
    print(f"Build script: {BUILD_SCRIPT}")

    if not os.path.exists(BUILD_SCRIPT):
        print(f"ERROR: Build script not found at {BUILD_SCRIPT}")
        sys.exit(1)

    result = subprocess.run(
        ["bash", BUILD_SCRIPT],
        cwd=PROJECT_DIR,
        capture_output=False,
        env={**os.environ, "PATH": os.environ.get("PATH", "")}
    )

    if result.returncode == 0:
        print("\n=== Build Succeeded ===")
    else:
        print(f"\n=== Build Failed (exit code {result.returncode}) ===")
        sys.exit(result.returncode)

if __name__ == "__main__":
    main()