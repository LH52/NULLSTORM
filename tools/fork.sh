#!/bin/bash
# fork.sh : refreshes the test copy (nullwork/sim), so that tests never touch the main one
rsync -a --delete --exclude /.godot --exclude /build /home/claude/assistant/code/nullstorm/ /home/claude/nullwork/sim/; cd /home/claude/nullwork/sim; timeout 60 /home/claude/godot/godot --headless --path . --import >/dev/null 2>&1; tools/check.sh
