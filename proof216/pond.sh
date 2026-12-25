#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)" out="$1" list="$2"
export PROOF_VARIANTS="${3:-edged1,newnear}"
export PROOF_SCALES="${4:-0.03125,0.09375}"
export PYTHONPATH="$here/../tools"
mkdir -p "$out"
PYTHONUNBUFFERED=1 python3 "$here/make.py" nv "$out" "$list"
echo drawn
