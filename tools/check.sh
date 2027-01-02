#!/bin/bash
# check.sh : reads every script, prints the broken ones, fails when there are any
cd "$(dirname "$0")/.."; o=$(timeout 40 /home/claude/godot/godot --headless --path . -- --fresh --check 2>&1 | grep -E 'Parse|CHECK BAD|at: GDScript'); [ -z "$o" ] || { echo "$o" | sort -u; exit 1; }
