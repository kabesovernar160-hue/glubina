#!/bin/bash
# Run several model scripts at once: ./run.sh Name1 Name2 ... (each uses 2 threads)
cd "$(dirname "$0")"
mkdir -p ../logs ../fbx ../preview ../blend
BL="/c/Program Files/Blender Foundation/Blender 5.3/blender.exe"
for n in "$@"; do "$BL" --background --factory-startup --python-exit-code 1 --python $n.py > ../logs/$n.log 2>&1 || echo "FAILED $n" & done
wait
for n in "$@"; do grep -E "^REPORT|Error|error:|line [0-9]+" ../logs/$n.log; done
