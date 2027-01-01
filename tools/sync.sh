#!/bin/bash
# sync.sh <part> : pulls everyone else's work into this copy and publishes this part's own folder(s) when the check passes
set -e; M=/home/claude/assistant/code/nullstorm; W=$(cd "$(dirname "$0")/.."; pwd); P=$1
case $P in player|weapons|enemies|bosses|world|fx|audio|ui|upgrades) ;; *) echo "unknown part"; exit 1;; esac
[ "$W" = "/home/claude/nullwork/$P" ] || { echo "run it in /home/claude/nullwork/$P"; exit 1; }
mkdir -p /tmp/claude-1001; exec 8>/tmp/claude-1001/sync.lock; flock 8
rsync -a --delete --exclude /.godot --exclude /$P --exclude /build $M/ $W/
O=$(cd $W && tools/check.sh); echo "$O"
if [ "$(echo "$O" | wc -l)" = 1 ] && echo "$O" | grep -q ', 0 bad'; then rsync -a --delete $W/$P/ $M/$P/; echo "published $P"; else echo "NOT published: fix the errors in $P (if the error is in another folder, wait a few minutes and sync again)"; exit 1; fi
