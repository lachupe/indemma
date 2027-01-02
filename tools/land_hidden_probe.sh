#!/usr/bin/env bash
set -uo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

usage() {
  cat <<'TEXT'
tools/land_hidden_probe.sh --method=forward_plus|mobile [--label=NAME] [--size=1920x1080]
    [--open=ROOM:CAMERA] [--open-far=ROOM:CAMERA] [--bree=ROOM:CAMERA] [--cave-mouth=ROOM:CAMERA] [--cut-away=ROOM:CAMERA] [--cave=ROOM:CAMERA] [--only=views] [--timeout=SECONDS]

Counts, per view, the screen pixels where the near-land shader runs and the pixel is not shown. One Godot, off screen.
CAMERA is the words of #cam joined by commas, several joined by +, for example third+orbit,90,0.27,36.

Default views:
  --open        15970:high                    Ruins of a Barn, Ancient Broken Road: fields and trails
  --open-far    15970:third+orbit,90,0.27,36  the same place seen low to the horizon: the seams between the land's rings
  --bree        117635:high                   South Mason Road, Bree: a street among houses (a town that is its own place
                                              draws no world land: the count says so)
  --cave-mouth  8604:third+orbit,90,0.27,36   High Ledge: a cave mouth to the east (tools/land_mask_probe.gd's room)
  --cut-away    8604:third+orbit,90,0.27,36+cut,on   the same with the cut-away forced open, reported as forced
  --cave        105888:high                   Hidden Cave above the Cavern: a cave's own shell with its near side cut away
The output says whether the land's cut-away was active in each view.

Each view also gets the GPU time of a frame (median of 120) and how full the land's cut grid is. --only=views takes the
pictures and those numbers and skips the counting.

Results: <storage>/perf/land-hidden/<label>/<method>/ (land_hidden.json, godot.log, one folder of pictures per view).
TEXT
}

method="" label="run" size="1920x1080" limit=900
views=()
for arg in "$@"; do
  case "$arg" in
    --method=*) method="${arg#*=}" ;;
    --label=*) label="${arg#*=}" ;;
    --size=*) size="${arg#*=}" ;;
    --timeout=*) limit="${arg#*=}" ;;
    --only=views|--open=*|--open-far=*|--bree=*|--cave-mouth=*|--cut-away=*|--cave=*) views+=("$arg") ;;
    -h|--help) usage; exit 0 ;;
    *) echo "land_hidden_probe: unknown $arg" >&2; usage >&2; exit 2 ;;
  esac
done
[[ "$method" == forward_plus || "$method" == mobile ]] || { echo "land_hidden_probe: --method=forward_plus or mobile" >&2; exit 2; }
jobs_now="$(tools/job.sh list 2>/dev/null | grep " RUNNING " || true)"
if grep -q '^package-' <<<"$jobs_now"; then
  echo "land_hidden_probe: a landing package runs on this machine (tools/job.sh list): not now" >&2
  exit 75
fi
storage="$(python3 tools/store_paths.py storage)" || exit 2
map="$(python3 tools/store_paths.py map)" || exit 2
out="$storage/perf/land-hidden/${label//\//_}/$method"
mkdir -p "$out/data" "$out/cache"
rm -f "$out/godot.log" "$out/land_hidden.json"
tools/godot_slot.sh tools/headless_gpu_run.sh --out="$out" --method="$method" --size="$size" --data="$out/data" \
  --cache="$out/cache" --timeout="$limit" --done='^Land hidden probe: (done|failed)' --gpu=auto -- \
  --fixed-fps 30 --script res://tools/land_hidden_probe.gd -- "--map=$map" "--out=$out" "--size=$size" ${views[@]+"${views[@]}"} \
  > "$out/runner.log" 2>&1
code=$?
sed -n '/^Land hidden probe: renderer/,$p' "$out/godot.log" 2>/dev/null | grep -v '^exit '
if grep -q '^Land hidden probe: done' "$out/godot.log" 2>/dev/null; then
  echo "land_hidden_probe: $out"
  exit 0
fi
grep -m 20 -E '^Land hidden probe: failed|SCRIPT ERROR|SHADER ERROR|^ERROR' "$out/godot.log" >&2
echo "land_hidden_probe: failed (runner exit $code); see $out/godot.log and $out/runner.log" >&2
exit $(( code ? code : 1 ))
