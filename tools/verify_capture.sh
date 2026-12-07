#!/usr/bin/env bash
# Off-screen Godot runs for the screenshot check (tools/verify_tickets.py capture, pipeline stage `shots`): every
# view in VIEWS (one `name:room:camera:...` spec a line, or an `@` set-up line) through the capture console
# (tools/capture_console.gd) into OUT, in runs that each fit godot_slot.sh's light-job cap (GODOT_SLOT_TIMEOUT_MAX, 900 s:
# 240 s boot and 45 s a view; each run replays the set-up lines before it and takes its own warm-up view; FIX.985; a
# package's own job or GODOT_SLOT_UNCAPPED=1 has one run), on this machine's GPU (headless_gpu_run.sh --gpu=auto), nothing on any
# screen. Self-contained, so verify_tickets.py can send it over ssh (`bash -s`) to a checkout that does not have it yet.
#
#   tools/verify_capture.sh VIEWS OUT [CHECKOUT]      CHECKOUT: the checkout whose world is drawn (default this one)
#
# A Light job: it waits while the laptop channel (<storage>/laptop-channel/FROM-LAPTOP.md) shows a "## Heavy job ... package
# NAME" without its "package NAME ENDED" (VERIFY_PACKAGE_WAIT seconds, default 7200), announces itself there and its end.
# VERIFY_FLAGS adds set-ups for every view (--hour=H, --theory-mobs, --third-person, --doors=open ...).
# The data program's banner never opens under a --script run (FindsShare.offer_on_start, FIX.514). The Godot
# goes through tools/godot_slot.sh and stops after VERIFY_TIMEOUT seconds (machine.conf key, default 600). Prints `VERIFY HEAD <sha>`.
set -uo pipefail
views="$(realpath "$1")"; out="$(realpath -m "$2")"
checkout="${3:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." 2>/dev/null && pwd)}"
cd "$checkout" || { echo "verify_capture.sh: no checkout $checkout" >&2; exit 5; }
source ./map.conf
storage="$(python3 tools/store_paths.py storage)"
channel="$storage/laptop-channel/FROM-LAPTOP.md"
source ./tools/machine.sh; machine_resolve VERIFY_TIMEOUT; timeout_s="${machine_value:-600}"
count="$(grep -cv -e '^\s*$' -e '^#' -e '^@' "$views")"
pending_package() {
  [[ -f "$channel" ]] || return 1
  python3 - "$channel" <<'EOF'
import re, sys
text = open(sys.argv[1]).read()
heavy = list(re.finditer(r"^## Heavy job [^\n]*?package (\S+)", text, re.M))
if heavy:
    name = heavy[-1][1]
    if not re.search(rf"package {re.escape(name)} ENDED", text[heavy[-1].end():]):
        print(name)
        raise SystemExit(0)
raise SystemExit(1)
EOF
}
waited=0
while package="$(pending_package)"; do
  (( waited < ${VERIFY_PACKAGE_WAIT:-7200} )) || { echo "verify_capture.sh: package $package still running after ${waited}s" >&2; exit 75; }
  (( waited % 600 == 0 )) && echo "verify_capture.sh: waiting for package $package to end (${waited}s)"
  sleep 60; waited=$((waited + 60))
done

echo "VERIFY HEAD $(git rev-parse HEAD)"   # after the wait: a package that ended may have moved the checkout
say() { [[ -f "$channel" ]] && printf '%s\n' "$*" >> "$channel"; return 0; }
say "- Light job (verify_tickets capture, $(date +%H:%M)): $count off-screen views of landed tickets on $(git rev-parse --short HEAD), one Godot"
mapfile -t specs < <(grep -v -e '^\s*$' -e '^#' "$views")
read -ra extra <<< "${VERIFY_FLAGS:-}"   # VERIFY_FLAGS: set-ups for every view (below); CAPTURE_SIZE=WxH the picture size (default 1280x800)
# CAPTURE_FPS: the engine's fixed step (--fixed-fps, default 30, FEAT.381): with the shots' pinned clock two runs of one view differ in 0.1-0.6 % of pixels over 8 (capture_diff.py --tolerance=1).
mkdir -p "$out"
# FEAT.355: the views go through the capture console (tools/capture_console.gd), one #view line each in one script, one
# boot for the list. VERIFY_FLAGS --hour=H, --season=S, --weather=W, --theory-mobs, --third-person and --doors=open become
# the script's first lines (#hour, #season, #weather, #mobs theory, #cam third, #doors open); any other flag is refused.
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
# A line `@hour 23`, `@season winter`, `@weather snow`, `@hud show`, `@open inventory`, `@close all`, `@mobs theory`,
# `@ground bulletin board, fireplace`, `@discovery on` or `@doors open` among the views (FEAT.355) changes the set-up for the
# views after it, in the same boot.
for s in "${specs[@]}"; do
  if [[ "$s" == @* ]]; then
    [[ "$s" =~ ^@(hour|season|weather|hud|open|close|mobs|ground|discovery|doors|grid)\ [^[:space:]] ]] || { echo "verify_capture.sh: unknown set-up line: $s" >&2; exit 2; }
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
    for l in "${seen[@]}"; do run+="$l"$'\n'; done
    [[ "$s" == warmup:* ]] || run+="#view warmup:$(cut -d: -f2 <<< "$s"):orbit:0:1.1:120"$'\n'
  fi
  run+="#view $s"$'\n'
  [[ "$s" == warmup:* ]] || in_run=$(( in_run + 1 ))
done
[[ -z "$run" ]] || runs+=("$run")
code=0 n=0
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
done
taken="$(find "$out" -maxdepth 1 -name '*.png' | wc -l)"
say "- ENDED Light job (verify_tickets capture, $(date +%H:%M)): rc=$code, $taken of $count pictures in $out"
echo "verify_capture.sh: rc=$code, $taken of $count pictures in $out"
exit "$code"
