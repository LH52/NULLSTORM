#!/bin/bash
# sim.sh <simulated seconds> [options] : a fast headless run with the bot; prints the LOG lines and errors
cd "$(dirname "$0")/.."; T=$1; shift
timeout 1700 /home/claude/godot/godot --headless --fixed-fps 60 --path . -- --fresh --start --bot --log --quit=$T "$@" 2>&1 | grep -E 'LOG|BOSS|REPORT|ERROR|WARNING|at: |\[[0-9]\] ' | awk '!x[$0]++' | cut -c1-240
