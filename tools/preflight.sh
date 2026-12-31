#!/usr/bin/env bash
# The package preflight (FEAT.357; the user, 2026-11-25: "preflight ~30 s after the merge in land_package: cheap tests + every map-bound
# file made from the landing's map"). tools/land_package.sh runs it after the merge, the specs and the found refresh, before tools/land.sh
# and its bake: a red that needs no bake fails the package in about a minute (s1126a, 2026-11-26: two such reds cost two resumes and a
# rebake). It runs on the tree as it stands; anyone may run it by hand.
#
#   tools/preflight.sh [--out=DIR] [--map=PATH] [--dry-run] [--sides-probe=warn] [--checks-probe=warn] [--rehearsal=warn] [--since=SHA] [--owe=FILE] [SPEC ...]
#   tools/preflight.sh --owed=FILE [--out=DIR] [--map=PATH] [--checks-probe=warn] [--rehearsal=warn]     (docs/manual/landing.md, "Checks owed")
#
# Together, in about the slowest module's time:
#   1. the preflight tier's Python modules (tools/preflight.py modules: by rule, those that read committed data and no baked file),
#      through tools/py_tests.sh, the one Python runner; when a bake follows (bake/needs.py), every Python module that needs no baked world;
#   2. every map-bound file made from the map (tools/preflight.py map-bound; --map, else the store's map, as the found step uses);
#   3. each SPEC (the hand specs the package applied) through `tools/place_by_hand.py check` (one Godot probe of the shipped layers for all of them):
#      a STALE, LOST or CLASH line fails, the hand line did not take, and so does a hand space that binds no room (UNBOUND, FIX.660, said once);
#      exits that do not meet are counted, not failed (layout state);
#   4. the bake's input guards (python3 tools/input_guards.py, under a second): every stage's refusal of an input it cannot trust, run on
#      the tree as the found step left it (Fable's exits3 review R4 (a): attempt 2 stopped 13 minutes into its bake on found.json
#      without facts.masonry, which this says at once);
#   5. when bake/needs.py says data/world is not the bake of this tree (a bake follows), the side rules T0-T10 with this tree's code
#      on the kept release's world (tools/preflight.py sides, about two and a half minutes, beside the Python tier; a fresh world needs
#      no bake, so the probe would only repeat the last one: the line says "sides: no bake needed"; R4 (b): attempt 1 stopped 33 minutes in on T10, which this says in the same words). A branch that changes
#      the land itself can still fail only in the bake: the rest risk. Its line names the world it ran on (the release's key, or data/world
#      as a failed bake left it). Where it cannot run (no copy of the bake-only files with the recorded bytes, <storage>/preflight-sides/ or
#      a release keep), the last line says "SIDES PROBE NOT RUN (why)": the bake is unprobed. --sides-probe=warn (the coordinator's
#      recorded override, tools/land_package.sh --sides-probe=warn:REASON) turns its red into a WARN line;
#   6. when a bake follows, this tree's bake checks on the kept release's world (tools/preflight.py checks, about a minute and a half,
#      beside the side probe): a check this tree tightened and that world breaks fails here by its name; --checks-probe=warn
#      (tools/land_package.sh --checks-probe=warn:REASON) turns that red into a WARN line. A narrowed run (--since) owes them, but runs
#      them when the check code or a check's limits changed;
#   7. when a bake follows, the rehearsal bake (tools/rehearsal.py): the release's own steps on a made-up map of a few rooms, in a scratch
#      folder: a first run, one told to run again, an edited one and a cold one. A step that stops or breaks its folder rule
#      fails here by its name; --rehearsal=warn (the coordinator's recorded override, tools/land_package.sh --rehearsal=warn:REASON) turns
#      that red into a WARN line. Results that differ between the runs, or a step with nothing to make, are a WARN line and "REHEARSAL DIFFERS" in the last one, never a
#      red. Where it cannot run (no bwrap) the last line says "REHEARSAL NOT RUN (why)". A tree that passed before runs nothing. A stopped
#      preflight stops it.
# Every part is held or asked by itself: one that passed is held for 24 hours while nothing it read has moved (tools/part_cache.py for the
# Python modules, the guards, the map-bound files and the side probe; the rehearsal by its own sum, tools/rehearsal.py, without
# an age limit), so a resume asks only what a repair touched. The spec check is always asked. A line `part: NAME asked` or `part: NAME held from HH:MM` says each, a line
# `preflight: parts: N asked, N held` counts them. No red stops the others: every part finishes and every fault is named.
# PY_TEST_REUSE=0 asks everything but the rehearsal.
# --dry-run prints what it would run and runs nothing. Logs in DIR (default $TMPDIR/indemma-preflight-PID); the last line says PASSED or
# FAILED and the folder. Exit 0 passed, 1 failed, 5 usage, 75 no slot (neither pass nor failure; a red beside it wins).
set -uo pipefail
cd "$(dirname "$0")/.."
source tools/machine.sh   # NICE, SCRATCH (TMPDIR), PYTHON_JOBS
out="" map="" dry=0 specs=() sides_warn=0 checks_warn=0 rehearsal_warn=0 since="" owe="" owed=""
for argument in "$@"; do
  case "$argument" in
    --out=*) out="${argument#--out=}" ;;
    --map=*) map="${argument#--map=}" ;;
    --dry-run) dry=1 ;;
    --sides-probe=warn) sides_warn=1 ;;
    --checks-probe=warn) checks_warn=1 ;;
    --rehearsal=warn) rehearsal_warn=1 ;;
    --since=*) since="${argument#--since=}" ;;
    --owe=*) owe="${argument#--owe=}" ;;
    --owed=*) owed="${argument#--owed=}" ;;
    -*) echo "preflight.sh: unknown argument $argument" >&2; exit 5 ;;
    *) [[ -f "$argument" ]] || { echo "preflight.sh: no spec $argument" >&2; exit 5; }; specs+=("$argument") ;;
  esac
done
[[ -z "$since" || -n "$owe" ]] || { echo "preflight.sh: --since=SHA goes with --owe=FILE" >&2; exit 5; }
[[ -z "$owed" || -z "$since$owe${specs[*]+"${specs[*]}"}" ]] || { echo "preflight.sh: --owed=FILE goes with no SPEC, --since or --owe" >&2; exit 5; }
began=$(date +%s)
modules=() needs="" bake_follows=0 guards=1 map_bound=1 checks=0 rehearse=0 narrow=0 tier=()
owed_of() { sed -n "s/^$1 //p" "$owed"; }
if [[ -n "$owed" ]]; then
  [[ -s "$owed" ]] || { echo "preflight: PASSED: nothing owed"; exit 0; }
  guards=0
  grep -qx map-bound "$owed" || map_bound=0
  ! grep -qx checks "$owed" || checks=1
  ! grep -qx rehearsal "$owed" || rehearse=1
  while IFS= read -r module; do [[ ! -f "tests/$module" ]] || modules+=("$module"); done < <(owed_of python)
  while IFS= read -r s; do [[ ! -f "$s" ]] || specs+=("$s"); done < <(owed_of spec)
else
  needs="$(python3 -m bake.needs ${map:+"--map=$map"} 2>&1)"; bake_follows=$?
  (( bake_follows == 0 )) || tier=(--bake) rehearse=1
  mapfile -t modules < <(python3 tools/preflight.py modules "${tier[@]}")
fi
tier_size=${#modules[@]} concerned=()
if [[ -n "$since" ]] && ! git diff --name-only -z "$since" -- > /dev/null 2>&1; then
  echo "preflight: $since is no commit here: the whole preflight runs"; since=""
fi
if [[ -n "$since" ]]; then
  mapfile -d '' -t changed < <(git diff --no-renames --name-only -z "$since" --)
  said="$(python3 tools/preflight.py concerned "${tier[@]}" -- "${changed[@]}")" || { echo "preflight: FAILED: tools/preflight.py concerned"; exit 1; }
  mapfile -t concerned < <(grep . <<< "$said")
  narrow=1
fi
(( ${#modules[@]} )) || [[ -n "$owed" ]] || { echo "preflight: FAILED: the preflight tier is empty (tools/preflight.py modules --why)"; exit 1; }
if (( dry )); then
  echo "preflight: dry run, nothing run:"
  echo "preflight:   1. ${#modules[@]} Python modules of the preflight tier (tools/preflight.py modules ${tier[*]}) through tools/py_tests.sh"
  echo "preflight:   2. tools/preflight.py map-bound --map=${map:-$(python3 tools/store_paths.py map 2>/dev/null)}"
  if (( ${#specs[@]} )); then echo "preflight:   3. tools/place_by_hand.py check ${specs[*]}"
  else echo "preflight:   3. no spec applied: no place_by_hand check"; fi
  echo "preflight:   4. python3 tools/input_guards.py (the bake's input guards)"
  echo "preflight:   5. tools/preflight.py sides (the side rules T0-T10 with this code on the kept release's world) when bake/needs.py says a bake follows$( (( sides_warn )) && echo "; red held as a WARN (--sides-probe=warn)")"
  echo "preflight:   6. tools/preflight.py checks (the bake's checks with this code on the kept release's world) when bake/needs.py says a bake follows$( (( checks_warn )) && echo "; red held as a WARN (--checks-probe=warn)")"
  echo "preflight:   7. python3 tools/rehearsal.py (the release's steps on a made-up map) when bake/needs.py says a bake follows$( (( rehearsal_warn )) && echo "; red held as a WARN (--rehearsal=warn)")"
  exit 0
fi
out="${out:-$TMPDIR/indemma-preflight-$$}"
mkdir -p "$out" || exit 5
owe_these() { printf '%s\n' "$@" | grep . | sort -u > "$owe.new" && mv -f "$owe.new" "$owe" || { echo "preflight: FAILED: cannot write what is owed ($owe)"; exit 1; }; }
wide=("${modules[@]}")
if [[ -n "$owe" && -e "$owe" ]] && (( bake_follows == 0 )); then
  listed="$(python3 tools/preflight.py modules --bake)" && [[ -n "$listed" ]] || { echo "preflight: FAILED: cannot list what is owed (tools/preflight.py modules --bake)"; exit 1; }
  mapfile -t wide <<< "$listed"
fi
if (( narrow )); then
  bake_owed=(checks rehearsal)
  (( bake_follows )) || [[ -e "$owe" ]] || bake_owed=()
  if (( bake_follows )) && printf '%s\n' "${changed[@]+"${changed[@]}"}" | grep -E '^(bake/verification/|data/(count|verify)_bands\.json$)' > /dev/null; then
    checks=1 bake_owed=(rehearsal)
  fi
  owe_these "${wide[@]/#/python }" "${specs[@]/#/spec }" map-bound "${bake_owed[@]+"${bake_owed[@]}"}"
  modules=("${concerned[@]+"${concerned[@]}"}") rehearse=0
  mapfile -t specs < <(printf '%s\n' "${specs[@]+"${specs[@]}"}" | grep -Fx -f <(printf '%s\n' "${changed[@]}" | grep .))
  echo "preflight: ${#changed[@]} files changed since ${since:0:10}, when it passed: ${#modules[@]} of $tier_size Python modules and ${#specs[@]} specs before the bake; all $(wc -l < "$owe") parts are owed before the landing ($owe)"
elif [[ -n "$owe" && -e "$owe" ]] && (( bake_follows == 0 )); then
  owe_these "${wide[@]/#/python }" "${specs[@]/#/spec }" map-bound checks rehearsal
  echo "preflight: this package has owed checks since its last whole preflight: all $(wc -l < "$owe") are owed again before the landing ($owe)"
fi
rm -rf "$out/parts.txt" "$out/sides" "$out/checks"
part() { python3 tools/part_cache.py run "preflight.$1" "--log=$out/$1.log" "--said=$out/parts.txt" "${@:2}"; }
status=0 specs_code=0 noslot=() left=()
rm -rf "$out/python"
: > "$out/python-runner.log"
python_pid=""
if (( ${#modules[@]} )); then
  tools/py_tests.sh "$out/python" "${modules[@]}" > "$out/python-runner.log" 2>&1 &
  python_pid=$!
fi
sides_pid="" checks_pid="" rehearsal_pid=""
tree_of() { local child; echo "$1"; for child in $(ps -o pid= --ppid "$1"); do tree_of "$child"; done; }
stop_parts() {
  local pid all=()
  for pid in $sides_pid $checks_pid; do mapfile -t -O "${#all[@]}" all < <(tree_of "$pid"); done
  [[ -z "$rehearsal_pid$sides_pid$checks_pid" ]] || kill $rehearsal_pid "${all[@]+"${all[@]}"}" 2>/dev/null
}
trap stop_parts EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM
printf '%s\n' "$needs" > "$out/needs.log"
if [[ -n "$owed" ]]; then :
elif (( bake_follows == 0 )); then
  echo "preflight: sides: no bake needed, data/world is the bake of this tree (bake/needs.py): probe not run"
elif (( narrow )); then
  echo "preflight: sides: the bake that goes on runs the side rules itself: probe not run"
else
  part sides "--own=$out/sides" -- nice -n "$NICE" python3 tools/preflight.py sides ${map:+"--map=$map"} "--scratch=$out/sides" 2> "$out/sides-runner.log" &
  sides_pid=$!
  checks=1
fi
if [[ -n "$owed" ]]; then :
elif (( bake_follows == 0 )); then
  echo "preflight: checks: no bake needed, data/world is the bake of this tree (bake/needs.py): not run"
elif (( narrow && ! checks )); then
  echo "preflight: checks: owed, they run before the landing: not run now"
fi
if (( checks )); then
  part checks "--own=$out/checks" -- env PYTHONHASHSEED=0 OMP_NUM_THREADS=1 nice -n "$NICE" python3 tools/preflight.py checks ${map:+"--map=$map"} "--scratch=$out/checks" 2> "$out/checks-runner.log" &
  checks_pid=$!
fi
if (( rehearse )); then
  nice -n "$NICE" python3 tools/rehearsal.py > "$out/rehearsal.log" 2>&1 &
  rehearsal_pid=$!
fi
if (( ! guards )); then :
elif part input-guards -- python3 tools/input_guards.py ${map:+"--map=$map"}; then
  echo "preflight: $(tail -n 1 "$out/input-guards.log")"
else
  status=1
  echo "preflight: FAILED: the bake's input guards ($out/input-guards.log); the bake would stop on:"
  sed 's/^/preflight:   /' "$out/input-guards.log"
fi
if (( ! map_bound )); then :
elif part map-bound -- python3 tools/preflight.py map-bound ${map:+"--map=$map"}; then
  echo "preflight: $(tail -n 1 "$out/map-bound.log")"
else
  status=1 left+=(map-bound)
  echo "preflight: FAILED: map-bound files ($out/map-bound.log):"
  sed 's/^/preflight:   /' "$out/map-bound.log"
fi
rm -f "$out"/check-*.log
if (( ${#specs[@]} )); then
  python3 tools/place_by_hand.py check "${specs[@]}" "--logs=$out" > "$out/specs-check.log" 2>&1
  specs_code=$?
fi
if (( specs_code == 75 )); then
  noslot+=("place_by_hand check") left+=("${specs[@]/#/spec }")
  echo "preflight: NO SLOT: the place_by_hand check got none, the specs are not checked ($out/specs-check.log)"
fi
for s in "${specs[@]+"${specs[@]}"}"; do
  (( specs_code != 75 )) || break
  log="$out/check-$(basename "$s" .json).log"
  [[ -f "$log" ]] || log="$out/specs-check.log"
  if ! grep -qE '^stale, lost and clashing lines(,| and) exits that do not meet' "$log"; then
    status=1 left+=("spec $s"); echo "preflight: FAILED: place_by_hand check $s did not finish ($log):"; tail -n 4 "$log" | sed 's/^/preflight:   /'; continue
  fi
  bad="$(grep -cE '^ +(STALE|LOST OR CLASH) ' "$log")"
  meet="$(grep -c ': do not meet$' "$log")"
  if (( bad )); then
    status=1 left+=("spec $s"); echo "preflight: FAILED: $s: $bad stale, lost or clashing hand lines ($log):"
    grep -E '^ +(STALE|LOST OR CLASH) ' "$log" | sed 's/^ */preflight:   /'
  else
    echo "preflight: spec $s: no stale, lost or clashing line; $meet exits that do not meet (noted)"
  fi
done
unbound="$(cat "$out"/check-*.log 2>/dev/null | grep '^UNBOUND hand space ' | sort -u)"
if [[ -n "$unbound" ]]; then
  status=1 left+=("${specs[@]/#/spec }"); echo "preflight: FAILED: $(wc -l <<< "$unbound") hand spaces of the layers bind no room of the map, so they are not drawn:"
  sed 's/^/preflight:   /' <<< "$unbound"
fi
probe_not_run="" probe_layout=""
probe_said() {
  local probe="$1" code="$2" warn="$3" rules="$4" why
  checks_lines() { [[ "$probe" != checks ]] || grep "^checks: " "$out/checks.log" | sed 's/^/preflight: /'; }
  red_lines() { if [[ "$probe" == checks ]]; then checks_lines; else grep -v "^$probe: note" "$out/$probe.log" | sed 's/^/preflight:   /'; fi; }
  if (( code == 0 )); then
    if [[ "$probe" == checks ]]; then checks_lines
    else grep "^$probe: " "$out/$probe.log" | tail -n 3 | sed 's/^/preflight: /'; fi
  elif (( code == 3 )); then
    probe_layout+="; $probe: layout changed: $rules run in the bake"
    if [[ "$probe" == checks ]]; then checks_lines
    else grep -m 1 "^$probe: LAYOUT CHANGED: " "$out/$probe.log" | sed 's/^/preflight: /'; fi
  elif (( code == 2 )); then
    why="$(grep -m 1 "^$probe: NOT RUN: " "$out/$probe.log" | sed "s/^$probe: NOT RUN: //")"
    why="${why:-no reason said; $out/$probe.log}"
    probe_not_run+="; ${probe^^} PROBE NOT RUN ($why)"
    echo "preflight: ${probe^^} PROBE NOT RUN: $why"
  elif (( warn )); then
    echo "preflight: WARN: $rules are red with this code on the kept world, held as a warning (--$probe-probe=warn, the coordinator's override; $out/$probe.log):"
    red_lines
  else
    status=1
    [[ "$probe" != checks ]] || left+=(checks)
    echo "preflight: FAILED: $rules with this code on the kept world ($out/$probe.log):"
    red_lines
  fi
}
sides_code=0 checks_code=0
[[ -z "$sides_pid" ]] || { wait "$sides_pid"; sides_code=$?; sides_pid=""; probe_said sides "$sides_code" "$sides_warn" "the side rules"; }
[[ -z "$checks_pid" ]] || { wait "$checks_pid"; checks_code=$?; checks_pid=""; probe_said checks "$checks_code" "$checks_warn" "the bake checks"; }
rehearsal_code=0 rehearsal_said=""
rehearsed="$rehearsal_pid"
[[ -z "$rehearsed" ]] || { wait "$rehearsed"; rehearsal_code=$?; rehearsal_pid=""; }
rehearsal_lines() { grep -vE '^rehearsal: (known|note|not reached)' "$out/rehearsal.log" | sed 's/^/preflight:   /'; }
[[ -z "$rehearsed" ]] || grep '^rehearsal: note: ' "$out/rehearsal.log" | sed 's/^/preflight: /'
if [[ -z "$rehearsed" ]]; then :
elif (( rehearsal_code == 0 )); then
  echo "preflight: $(grep '^rehearsal: passed' "$out/rehearsal.log" | tail -n 1)"
elif (( rehearsal_code == 3 )); then
  rehearsal_said="$(sed -n 's/^rehearsal: NOT RUN: //p' "$out/rehearsal.log" | head -n 1)"
  echo "preflight: REHEARSAL NOT RUN: $rehearsal_said"
  rehearsal_said="REHEARSAL NOT RUN ($rehearsal_said)"
elif (( rehearsal_code == 4 )); then
  held="$( (( rehearsal_warn )) && echo ", known to the coordinator (--rehearsal=warn)")"
  rehearsal_said="REHEARSAL DIFFERS$held"
  echo "preflight: WARN: REHEARSAL DIFFERS: every step ran, and a step gives other results on another run$held ($out/rehearsal.log):"
  rehearsal_lines
elif (( rehearsal_warn )); then
  rehearsal_said="REHEARSAL FAILED, held as a warning"
  echo "preflight: WARN: REHEARSAL FAILED, held as a warning (--rehearsal=warn, the coordinator's override; $out/rehearsal.log):"
  rehearsal_lines
else
  status=1 left+=(rehearsal)
  echo "preflight: FAILED: the rehearsal bake ($out/rehearsal.log):"
  rehearsal_lines
fi
python_code=0
[[ -z "$python_pid" ]] || wait "$python_pid" || python_code=$?
if (( python_code )); then
  mapfile -t unproved < <(cat "$out/python/failed.txt" "$out/python/noslot.txt" 2>/dev/null)
  (( ${#unproved[@]} && (python_code == 1 || python_code == 75) )) || unproved=("${modules[@]}")
  left+=("${unproved[@]/#/python }")
fi
if [[ -s "$out/python/noslot.txt" ]]; then
  noslot+=("python")
  echo "preflight: NO SLOT: python ($(sed 's/\.py$//' "$out/python/noslot.txt" | paste -sd ' ')); the logs are in $out/python"
fi
if [[ -z "$python_pid" ]]; then echo "preflight: python: no module to run"
elif (( python_code == 75 )); then [[ -s "$out/python/noslot.txt" ]] || { noslot+=("python"); echo "preflight: NO SLOT: python, no module named; the logs are in $out/python"; }
elif (( python_code == 0 )); then
  skipped=0
  [[ ! -s "$out/python/skipped.txt" ]] || skipped=$(wc -l < "$out/python/skipped.txt")
  echo "preflight: python: $(( ${#modules[@]} - skipped )) modules passed ($(tail -n 1 "$out/python-runner.log" | sed 's/^py_tests.sh: //'))"
else
  status=1
  echo "preflight: FAILED: python ($(sed 's/\.py$//' "$out/python/failed.txt" 2>/dev/null | paste -sd ' ')); the logs are in $out/python:"
  while read -r module; do
    grep -E '^(FAIL|ERROR):|Error: |^AssertionError' "$out/python/$module.log" 2>/dev/null | sed "s/^/preflight:   ${module%.py}: /"
  done < "$out/python/failed.txt" 2>/dev/null
  tail -n 1 "$out/python-runner.log" | sed 's/^/preflight:   /'
fi
{
  cat "$out/python/parts.txt" "$out/parts.txt" 2>/dev/null
  if [[ -n "$rehearsed" ]]; then
    since="$(sed -n 's/^rehearsal: passed before, held from \([0-9:]*\),.*/\1/p' "$out/rehearsal.log" | tail -n 1)"
    echo "preflight.rehearsal ${since:+held from $since}$([[ -n "$since" ]] || echo asked)"
  fi
  for s in "${specs[@]+"${specs[@]}"}"; do echo "preflight.spec:$s asked"; done
} | sort > "$out/all-parts.txt"
sed 's/^/part: /' "$out/all-parts.txt"
echo "preflight: parts: $(grep -c '^[^ ]* asked' "$out/all-parts.txt") asked, $(grep -c '^[^ ]* held from ' "$out/all-parts.txt") held (each by name in this log, 'part: ')"
if [[ -n "$owed" ]]; then
  if (( ${#left[@]} )); then owe="$owed"; owe_these "${left[@]}"; echo "preflight: still owed: $(wc -l < "$owed") parts ($owed)"
  else : > "$owed"; fi
elif [[ -n "$owe" ]] && (( bake_follows && ! narrow && status == 0 && ! ${#noslot[@]} )); then rm -f "$owe"
fi
wall=$(( $(date +%s) - began ))
notice="$probe_not_run$probe_layout${rehearsal_said:+; $rehearsal_said}"
if (( status == 0 && ${#noslot[@]} )); then
  echo "preflight: NO SLOT in $wall s (neither pass nor failure; run it again)$notice; logs in $out"
  exit 75
fi
if (( status == 0 )); then echo "preflight: PASSED in $wall s$notice; logs in $out"; else echo "preflight: FAILED in $wall s$notice; logs in $out"; fi
exit "$status"
