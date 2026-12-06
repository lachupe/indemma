#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
exec tools/godot_slot.sh ./run.sh --headless --script tools/material_kinds.gd -- "$@"
