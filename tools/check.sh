#!/bin/bash
# check.sh : imports the project and loads every script; prints errors only. "CHECK n files, 0 bad" and nothing else is good
cd "$(dirname "$0")/.."
G=/home/claude/godot/godot
{ timeout 300 $G --headless --path . --import; timeout 50 $G --headless --path . -- --fresh --check; } 2>&1 | grep -E 'ERROR|WARNING.*gd|Parse|CHECK|at: .*res:' | grep -v 'ObjectDB\|resources still in use' | awk '!x[$0]++' | head -60
