#!/bin/bash
# sheet.sh <out dir> <ids,with,commas> [cols] : one picture with every enemy calm and winding up. Stops at the first script error
cd "$(dirname "$0")/.."; timeout 75 tools/play.sh 60 960x800 --scene=res://enemies/test_enemies.gd --sheet --only=$2 --cols=${3:-4} --out=$1 2>&1 | grep -E "ERROR|at: |SHEET" | head -${4:-12}
