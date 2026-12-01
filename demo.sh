#!/usr/bin/env bash
# The demo studio (TODO 7.14): props and mobs as the game draws them, on a stage of their own; no map, MMapper or
# profile. Arguments after the script's own go to it, e.g. ./demo.sh --stage=cave. run.sh finds Godot and keeps
# the class cache current; --script keeps it from supplying the map.
set -euo pipefail
cd "$(dirname "$0")"
# No time limit: run.sh stops a --script run after INDEMMA_TIMEOUT (900 s) unless told otherwise, which is for tests.
export INDEMMA_TIMEOUT=0
exec ./run.sh --script tools/demo_studio.gd -- "$@"
