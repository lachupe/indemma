#!/usr/bin/env bash
# The animation lab: any model, any clip of any animation pack, a weapon, an opponent and a demo battle, on a bare
# floor (docs/current/animation-lab.md). No map, MMapper or profile. Arguments go to tools/animation_lab.gd, e.g.
# ./animlab.sh --model=Elf_Fingers_Tripo --pack=kevin_melee. run.sh finds Godot; --script keeps it from supplying the map.
set -euo pipefail
cd "$(dirname "$0")"
# No time limit: run.sh stops a --script run after INDEMMA_TIMEOUT (900 s) unless told otherwise, which is for tests.
export INDEMMA_TIMEOUT=0
exec ./run.sh --script tools/animation_lab.gd -- "$@"
