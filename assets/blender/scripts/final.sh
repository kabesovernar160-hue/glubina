#!/bin/bash
# Check and export several models at once: ./final.sh Name1 Name2 ...
cd "$(dirname "$0")"
mkdir -p ../logs ../fbx ../preview ../blend
BL="/c/Program Files/Blender Foundation/Blender 5.3/blender.exe"
for n in "$@"; do "$BL" --background --factory-startup --python-exit-code 1 --python final.py -- $n > ../logs/final_$n.log 2>&1 || echo "FAILED $n" & done
wait
for n in "$@"; do grep -E "^REPORT|Error" ../logs/final_$n.log; done
