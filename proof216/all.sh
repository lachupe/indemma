#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)" out="$1" list="$2"
export PROOF_VARIANTS="${3:-live1,edgea1,edgeb1,edgec1}"
export PYTHONPATH="$here/../tools"
mkdir -p "$out"
python3 "$here/size.py" nv > "$out/size.txt" 2>&1 || true
PYTHONUNBUFFERED=1 python3 "$here/make.py" nv "$out" "$list"
for p in ${list//,/ }; do
	OMP_NUM_THREADS=1 python3 "$here/measure.py" "$out" 0.03125,0.09375,0.25 "$PROOF_VARIANTS" "$p" > "$out/measure_$p.log" 2>&1 &
done
OMP_NUM_THREADS=2 python3 "$here/spread.py" "$out" "$PROOF_VARIANTS" "$list" > "$out/spread.txt" 2>&1 &
wait
echo measured
