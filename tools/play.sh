#!/bin/bash
# play.sh <seconds> <WxH> [game options, see core/dev.gd]  e.g. play.sh 25 960x540 --bot --god --start --shots=8,15 --out=/some/dir --quit=20
# Runs the game invisibly on the real graphics chip and prints errors and the REPORT line. At most 2 run at once on this small PC; others wait.
cd "$(dirname "$0")/.."; T=$1; R=$2; shift 2
L=/tmp/claude-1001/gpu; mkdir -p $L
while :; do for i in 1 2; do exec 9>$L/$i; flock -n 9 && break 2; done; sleep 1; done
/home/claude/godot/run.sh . $T $R -- --fresh "$@" 2>&1 | grep -vE 'WARNING: (Can.t obtain the X|xdg-top|FIFO|Started)|wayland_thread|plugin|setup2|GODOT_SILENCE|Vulkan 1|^Godot Engine|^$' | awk '!x[$0]++' | head -80
