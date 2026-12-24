#!/usr/bin/env bash
set -uo pipefail
views="$(realpath "$1")"; out="$(realpath -m "$2")"
checkout="${3:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." 2>/dev/null && pwd)}"
cd "$checkout" || { echo "verify_capture.sh: no checkout $checkout" >&2; exit 5; }
source ./map.conf
source ./tools/machine.sh; machine_resolve VERIFY_TIMEOUT; timeout_s="${machine_value:-600}"
count="$(grep -cv -e '^\s*$' -e '^#' -e '^@' "$views")"
tools/godot_slot.sh "--package-wait=${VERIFY_PACKAGE_WAIT:-7200}" || exit $?
echo "VERIFY HEAD $(git rev-parse HEAD)"
report() { python3 -B tools/status.py notify --report capture "$*" || true; }
mapfile -t specs < <(grep -v -e '^\s*$' -e '^#' "$views")
read -ra extra <<< "${VERIFY_FLAGS:-}"
mkdir -p "$out"
setup=()
for f in "${extra[@]}"; do
  case "$f" in
    --hour=*|--season=*|--weather=*) w="${f#--}"; setup+=("#${w%%=*} ${w#*=}") ;;
    --theory-mobs) setup+=("#mobs theory") ;;
    --third-person) setup+=("#cam third") ;;
    --doors=open) setup+=("#doors open") ;;
    *) echo "verify_capture.sh: VERIFY_FLAGS $f is no console set-up (hour, season, weather, theory-mobs, third-person, doors=open)" >&2; exit 2 ;;
  esac
done
for s in "${specs[@]}"; do
  if [[ "$s" == @* ]]; then
    [[ "$s" =~ ^@(hour|season|weather|hud|open|close|mobs|ground|discovery|doors|grid|hide|gemrow)\ [^[:space:]] ]] || { echo "verify_capture.sh: unknown set-up line: $s" >&2; exit 2; }
  fi
done
gpu=(tools/headless_gpu_run.sh --out="$out/run" --method=forward_plus --gpu=auto --size="${CAPTURE_SIZE:-1280x800}")
cap="${GODOT_SLOT_TIMEOUT_MAX:-900}"
if [[ -n "${GODOT_SLOT_PACKAGE:-}" || "${GODOT_SLOT_UNCAPPED:-}" == 1 || "$cap" == 0 ]]; then per_run="$count"
else per_run=$(( (cap - 240) / 45 )); (( per_run >= 1 )) || per_run=1; fi
runs=() run="" in_run=0 seen=()
for s in "${specs[@]}"; do
  if [[ "$s" == @* ]]; then seen+=("#${s#@}"); run+="#${s#@}"$'\n'; continue; fi
  if (( in_run == per_run )); then
    runs+=("$run"); run="" in_run=0
    [[ ${#seen[@]} -eq 0 ]] || run+="## replayed set-up lines"$'\n'
    for l in "${seen[@]}"; do run+="$l"$'\n'; done
    [[ "$s" == warmup:* ]] || run+="#view warmup:$(cut -d: -f2 <<< "$s"):orbit:0:1.1:120"$'\n'
  fi
  run+="#view $s"$'\n'
  [[ "$s" == warmup:* ]] || in_run=$(( in_run + 1 ))
done
[[ -z "$run" ]] || runs+=("$run")
report "Starting $count off-screen views"
code=0 n=0 refused_setup=6
for run in "${runs[@]}"; do
  n=$(( n + 1 ))
  views_here="$(grep -c '^#view ' <<< "$run")"
  limit=$(( timeout_s > 240 + 45 * views_here ? timeout_s : 240 + 45 * views_here ))
  script="$out/capture-script.txt"
  (( ${#runs[@]} == 1 )) || script="$out/capture-script.$n.txt"
  { echo "## verify_capture.sh, $(date +%F' '%H:%M), run $n of ${#runs[@]}, $views_here views"; for l in "${setup[@]}"; do echo "$l"; done
    printf '%s' "$run"; } > "$script"
  STAGGER=0 timeout "$((limit + 60 + ${CAPTURE_IGPU_BOOT_S:-660}))" tools/godot_slot.sh "${gpu[@]}" --timeout="$limit" --done='^Capture console: done' -- \
    --fixed-fps "${CAPTURE_FPS:-30}" --script res://tools/capture_console.gd -- --map="$MUME_MAP" --out="$out" --size="${CAPTURE_SIZE:-1280x800}" --capture-script="$script"
  part=$?
  (( ${#runs[@]} == 1 )) || [[ ! -f "$out/run/godot.log" ]] || mv -f "$out/run/godot.log" "$out/run/godot.$n.log"
  (( code != 0 )) || code="$part"
  (( part == refused_setup )) && break
done
taken="$(find "$out" -maxdepth 1 -name '*.png' | wc -l)"
report "Capture ended with rc=$code, $taken of $count pictures"
echo "verify_capture.sh: rc=$code, $taken of $count pictures in $out"
exit "$code"
