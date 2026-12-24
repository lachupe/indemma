#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)" out="$1" list="$2"
PYTHONUNBUFFERED=1 python3 "$here/make.py" nv "$out" "$list"
for p in ${list//,/ }; do
	OMP_NUM_THREADS=1 python3 "$here/measure.py" "$out" 0.03125,0.09375,0.25 spec2,near2,live2,live1,land2,land1 "$p" > "$out/measure_$p.log" 2>&1 &
done
wait
echo measured
