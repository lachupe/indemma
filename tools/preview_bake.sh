#!/usr/bin/env bash
# The one preview (trial) bake (FEAT.222; the user, 2026-11-09: "a trial or preview bake mode, which does not execute any tests. Just
# bake, start up the instance and check or run required one test - if the development went properly and desired result is present, and
# only if so, run a bake tests suite"). Bake what the branch changed into the worktree's scratch, look at it with ONE smoke or ONE
# capture, and only then run the bake's checks and suite on that same output.
#
#   tools/preview_bake.sh [--steps=edges,sides,land|--stale] [--rooms=ID,ID|--area=NAME] [--then=SMOKE|capture[:ROOMS[:DIR]]]
#                         [--verify] [--out=DIR] [--map=MAP] [--no-bake] [--dry-run]
#
# It builds on what is kept: the land step is bake/release.sh --out (a kept trial, seeded from the release's keep: each stage starts
# where the change is, stale.py plan; a hand height edit alone solves only the tiles it touches, FEAT.163/223). It runs the found
# refresh only when the branch changed a hand layer (below), never the store push, a census or a suite; the full checks stay with the landing package (or --verify, below).
#
#   --steps=LIST  what to bake: edges (tools/edges_bake.sh: the edge table, a Godot start, 2-4 minutes), sides (the python side
#                 pass on it: sides.json and side_pieces.bin, about a minute), land (the whole trial bake, bake/release.sh --out
#                 --no-verify, which includes edges and sides), play (the play zones alone, bake/play_zones.py: play_zones.json from
#                 the hand's rows and the cave hook, a second; FEAT.268; land includes it). props is not previewable (it writes data/overlays): refused.
#   --stale       the default: the steps bake/stale.py says the branch's changes make stale (fresh: nothing is baked; the
#                 output is the shipped data/world, linked). Only side rules changed: sides; the edge step's code: edges,sides;
#                 a Godot-only change (the probe is a release.sh matter): edges,sides; any input (a hand layer, layout_hand): land.
#   --rooms=ID,ID the edit's rooms (MMapper ids). Limits the edge step only: bake_edges.gd's rooms mode re-bakes the faces touching
#                 them and tools/edges_merge.py lays them into the shipped table (about half the edge step); where a room moved
#                 (frames or world differ) it falls back to the whole edge step. The side pass and the land bake are map-wide (the
#                 land limits itself to the touched tiles for a height edit, whatever --rooms says). Also the capture's rooms.
#   --area=NAME   the rooms of an MMapper area (<area> of the map, case ignored, "the " optional), as --rooms.
#   --then=SPEC   after the bake, ONE look: a smoke (NAME or NAME_smoke, tests/NAME.gd) on the output, or an off-screen capture
#                 `capture[:ROOM,ROOM[:DIR]]` (tools/render_capture_set.sh; rooms default to the first four of --rooms/--area, DIR
#                 to OUT/capture; views CAPTURE_VIEWS, default play,wide). Off screen only; it is the request CAPTURES=ask waits for.
#   --verify      the bake's checks and the bake test suite on the SAME output, no new bake: world_bake.py --verify where a land bake
#                 stands there, then the map tier against it (what land.sh and the old quick_gate --auto ran after a bake) compared
#                 with main's reds. Alone it bakes nothing; with --steps/--stale it bakes first. It refuses (exit 5) when the output
#                 is older than the branch's head or the tracked files changed since (the stamp, OUT/preview.stamp).
#   --out=DIR     the output folder. Default $SCRATCH/preview-<worktree name> (machine.sh SCRATCH, one per worktree); printed.
#   --no-bake     bake nothing: run the --then look on the output as it is.
#   --dry-run     print the planned commands and the layout; run and write nothing.
#
# The output is ONE COMPLETE bake folder: the steps' files are real, every other entry of data/world is a link to it, so the client
# reads it all through MUME_WORLD_FINE=OUT (BakeFolder, src/shared/map/bake_folder.gd: the one override for every kind, edges.json.gz and
# side_pieces.bin included; INDEMMA_SIDE_PIECES is gone). Layout:
#   OUT/                 the bake folder (world.json ..., links into data/world for what was not baked)
#   OUT/preview.stamp    head, tree hash, tracked-diff hash, steps, seconds: what --verify checks (and land.sh --bake-from)
#   OUT/preview.verified written when --verify passed on that bake (its head and time): what land.sh --bake-from=OUT reads
#   OUT/logs/            one log per step, smoke.log, capture.log, verify.log
#   OUT/verify-map/      the map tier's results (--verify)
# Never written: data/world, the store, another worktree (a step's own file is unlinked before it is written, so no link is written
# through), and a package is waited for BEFORE anything is locked or baked (tools/godot_slot.sh --package-wait, at most
# PREVIEW_PACKAGE_WAIT seconds, 7200 unless set; 0: no waiting, exit 75 at once). The run is a recorded job, preview-<worktree
# name> (tools/lib/job.sh): wait for it with tools/wait_for.sh, never with pgrep.
#
# Exit: 0 passed, 1 a step, the smoke or the verify failed, 2 usage, 5 refusal (stale output, unsafe --out, nothing to verify),
# 75 a landing package holds the machine or no Godot slot came: neither pass nor failure, run it again.
set -uo pipefail
cd "$(dirname "$0")/.."
root="$PWD"
source tools/machine.sh   # SCRATCH, NICE
source ./map.conf

steps="" stale=0 then="" rooms="" area="" verify=0 out="" map="$MUME_MAP" nobake=0 dry=0
for argument in "$@"; do
  case "$argument" in
    --steps=*) steps="${argument#--steps=}" ;;
    --stale) stale=1 ;;
    --then=*) then="${argument#--then=}" ;;
    --rooms=*) rooms="${argument#--rooms=}" ;;
    --area=*) area="${argument#--area=}" ;;
    --verify) verify=1 ;;
    --out=*) out="${argument#--out=}" ;;
    --map=*) map="${argument#--map=}" ;;
    --no-bake) nobake=1 ;;
    --dry-run) dry=1 ;;
    *) echo "preview_bake.sh: unknown argument $argument (see the head of the script)" >&2; exit 2 ;;
  esac
done
[[ -z "$rooms" || -z "$area" ]] || { echo "preview_bake.sh: --rooms and --area are exclusive" >&2; exit 2; }
[[ -z "$rooms" || "$rooms" =~ ^[0-9]+(,[0-9]+)*$ ]] || { echo "preview_bake.sh: --rooms is a comma list of room ids, got '$rooms'" >&2; exit 2; }
[[ -z "$steps" || "$stale" == 0 ]] || { echo "preview_bake.sh: --steps and --stale are exclusive" >&2; exit 2; }
(( ! nobake )) || [[ -z "$steps" && "$stale" == 0 ]] || { echo "preview_bake.sh: --no-bake takes no --steps/--stale" >&2; exit 2; }

[[ -n "$out" ]] || out="$SCRATCH/preview-$(basename "$root")"
mkdir -p "$(dirname "$out")" 2>/dev/null || true
out="$(realpath -m "$out")"
# Where it may write: not data/world, not the store, not inside the checkout's tracked tree, not another worktree's folder.
store="$(python3 tools/store_paths.py storage 2>/dev/null | head -n1)"
case "$out/" in
  "$root/data/"*|"$root/src/"*|"$root/bake/"*|"$root/tools/"*|"$root/tests/"*|"$root/"|"$root/.git/"*)
    echo "preview_bake.sh: refused: --out=$out is inside the checkout's tracked tree (data/world and the store are never written)" >&2; exit 5 ;;
esac
common="$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null)"
for other in $(git worktree list --porcelain 2>/dev/null | sed -n 's/^worktree //p'); do
  [[ "$other" == "$root" ]] && continue
  case "$out/" in "$other/"*) echo "preview_bake.sh: refused: --out=$out is inside another worktree ($other)" >&2; exit 5 ;; esac
done
case "$out/" in "$(dirname "$root")/indemma-store/"*|"$(dirname "$root")/mume3d-store/"*)  # rename_repos: keep
  echo "preview_bake.sh: refused: --out=$out is inside the store" >&2; exit 5 ;; esac

# --- what to bake ----------------------------------------------------------------------------------------------------------
only_verify=0
(( verify )) && [[ -z "$steps" && "$stale" == 0 ]] && only_verify=1
(( nobake || only_verify )) && plan="" || plan="$steps"
reason="named"
if (( ! nobake && ! only_verify )) && [[ -z "$steps" ]]; then
  # the default: what bake/stale.py says the branch's changes make stale
  mapfile -t said < <(python3 - <<'EOF'
import json, subprocess, sys
r = subprocess.run([sys.executable, "bake/stale.py", "--json"], capture_output=True, text=True)
try:
    s = json.loads(r.stdout)
except ValueError:
    print("land"); print("stale.py said nothing readable: the whole bake"); sys.exit(0)
if s.get("fresh"):
    print(""); print("fresh: data/world is current against the tree, nothing to bake"); sys.exit(0)
code = s.get("code") or {}
files = {f for step, fs in code.items() for f in (fs or [])}
sides = ("bake/side_", "bake/closed_sides", "bake/open_sides", "bake/coarse_bodies")
only_side = bool(code) and not s.get("inputs") and not s.get("knobs") and set(code) <= {"planes"} and files \
    and all(f.startswith(sides) for f in files)
if s.get("probe") and not s.get("inputs") and not s.get("knobs"):
    print("edges,sides"); print("only the Godot steps' code changed: " + s.get("reason", ""))
elif only_side:
    print("sides"); print("only the side rules changed (%d files)" % len(files))
elif set(code) <= {"world"} and set(files) <= {"bake/play_zones.py"} and set(s.get("inputs") or []) <= {"data/overlays/play_zones_hand.json"} and not s.get("knobs") and (code or s.get("inputs")):
    print("play"); print("only the play zones changed")
elif set(code) <= {"edges"} and code and not s.get("inputs") and not s.get("knobs"):
    print("edges,sides"); print("the edge step's code changed")
else:
    print("land"); print(s.get("reason", "stale"))
EOF
)
  plan="${said[0]:-}"; reason="stale.py: ${said[1]:-}"
fi
IFS=',' read -ra want <<< "$plan"
land=0 edges=0 sides=0 play=0
for name in "${want[@]}"; do
  case "$name" in
    "") ;;
    land) land=1 ;;
    edges) edges=1 ;;
    sides) sides=1 ;;
    play) play=1 ;;
    props) echo "preview_bake.sh: props is not previewable: tools/props_bake.sh writes data/overlays/props.json.gz and the client has no scratch override for it" >&2; exit 2 ;;
    *) echo "preview_bake.sh: unknown step $name (edges, sides, play, land)" >&2; exit 2 ;;
  esac
done
(( land )) && edges=0 sides=0 play=0     # the whole trial bake includes them

[[ -f "$map" ]] || { echo "preview_bake.sh: no map at $map (--map=)" >&2; exit 2; }

if [[ -n "$area" ]]; then
  # the area's rooms (bake/mapxml.py, the one reader of the map)
  rooms="$(python3 -c '
import sys
from bake import mapxml
def plain(name):
    name = name.strip().lower()
    return name[4:] if name.startswith("the ") else name
print(",".join(r.id for r in mapxml.rooms_of(sys.argv[1]) if plain(r.area) == plain(sys.argv[2])))' "$map" "$area")"
  [[ -n "$rooms" ]] || { echo "preview_bake.sh: no room of the map has the area '$area'" >&2; exit 2; }
  echo "preview_bake: --area=$area: $(tr ',' '\n' <<< "$rooms" | wc -l) rooms"
fi

smoke_name="" capture="" cap_room="" cap_dir=""
case "$then" in
  "") ;;
  capture|capture:*)
    spec="${then#capture}"; spec="${spec#:}"
    cap_room="${spec%%:*}"
    [[ "$spec" == *:* ]] && cap_dir="${spec#*:}"
    [[ -n "$cap_room" ]] || cap_room="$(cut -d, -f1-4 <<< "$rooms")"
    [[ -n "$cap_room" ]] || { echo "preview_bake.sh: --then=capture needs rooms: capture:ID,ID or --rooms" >&2; exit 2; }
    [[ "$cap_room" =~ ^[0-9]+(,[0-9]+)*$ ]] || { echo "preview_bake.sh: --then=capture:ROOMS[:DIR] takes room ids, got '$cap_room'" >&2; exit 2; }
    capture=1 ;;
  *)
    smoke_name="${then%.gd}"; smoke_name="${smoke_name#tests/}"
    [[ "$smoke_name" == *_smoke ]] || [[ -f "tests/$smoke_name.gd" ]] || smoke_name="${smoke_name}_smoke"
    [[ -f "tests/$smoke_name.gd" ]] || { echo "preview_bake.sh: --then=$then: no smoke tests/$smoke_name.gd (or capture[:ROOMS[:DIR]])" >&2; exit 2; } ;;
esac

# --- the commands ----------------------------------------------------------------------------------------------------------
logs="$out/logs"
cmd_land=(bake/release.sh --run "--out=$out" "--map=$map" --no-verify)
cmd_edges=(tools/edges_bake.sh "--map=$map" "--out=$out/edges.json.gz")
cmd_edge_rooms=(tools/godot_slot.sh ./run.sh --headless --script bake/steps/bake_edges.gd -- "--map=$map" "--rooms=$rooms" "--out=$logs/edges.patch.json" "--base=$root/data/world/edges.json.gz" --whole)
cmd_edge_merge=(python3 tools/edges_merge.py "$root/data/world/edges.json.gz" "$logs/edges.patch.json" "$out/edges.json.gz")
# the shipped land's coarse-body marks onto the edge step's table (the land is not baked again: its bodies stand as shipped)
cmd_edge_marks=(python3 tools/edges_merge.py --marks "$root/data/world/edges.json.gz" "$out/edges.json.gz" "$out/edges.json.gz")
cmd_compose=(python3 -m bake.side_compose --map "$map" --edges "$out/edges.json.gz" --heights "$out/heights.json" --out "$out/sides.json")
cmd_pieces=(python3 -m bake.side_pieces --map "$map" --world "$out" --edges "$out/edges.json.gz" --sides "$out/sides.json" --out "$out/side_pieces.bin")
cmd_smoke=(tools/godot_slot.sh ./run.sh --quiet --headless --script "tests/$smoke_name.gd" -- "--map=$map")
cmd_capture=()
if [[ -n "$capture" ]]; then
  cap_dir="$(realpath -m "${cap_dir:-$out/capture}")"
  cmd_capture=(tools/render_capture_set.sh "$cap_dir" forward_plus "$cap_room")
fi
cmd_worldverify=(python3 tools/world_bake.py --verify "$out")
cmd_maptier=(tests/run_all.sh --tier=map --jobs=JOBS "--out=$out/verify-map" "--map=$map" --no-cache)

show() { printf '    MUME_WORLD_FINE=%q' "$out"; printf ' %q' "$@"; echo; }
plain() { printf '    '; printf ' %q' "$@"; echo; }

echo "preview_bake: output $out (the client reads it with MUME_WORLD_FINE=$out)"
echo "preview_bake: worktree $root, head $(git rev-parse --short HEAD)"
if (( only_verify )); then echo "preview_bake: bake: none (--verify alone checks the output as it stands)"
elif (( nobake )); then echo "preview_bake: bake: none (--no-bake)"
else echo "preview_bake: bake: ${plan:-nothing} ($reason)"; fi

if (( dry )); then
  echo "preview_bake: dry run, planned commands (nothing is written):"
  if (( land )); then plain "${cmd_land[@]}"; fi
  if (( edges )) && [[ -n "$rooms" ]]; then plain "${cmd_edge_rooms[@]}"; plain "${cmd_edge_merge[@]}"; echo "     (a room moved: the whole edge step instead)"
  elif (( edges )); then plain "${cmd_edges[@]}"; plain "${cmd_edge_marks[@]}"; fi
  if (( sides )); then plain "${cmd_compose[@]}"; plain "${cmd_pieces[@]}"; fi
  [[ -n "$smoke_name" ]] && show "${cmd_smoke[@]}"
  [[ -n "$capture" ]] && { printf '    CAPTURE_VIEWS=%q MUME_WORLD_FINE=%q' "${CAPTURE_VIEWS:-play,wide}" "$out"; printf ' %q' "${cmd_capture[@]}"; echo; }
  if (( verify )); then
    (( land || ! only_verify )) && plain "${cmd_worldverify[@]}" "   (when a land bake stands in the output)"
    show "${cmd_maptier[@]}"
  fi
  echo "preview_bake: layout: $out/{preview.stamp,logs/,verify-map/}, links into data/world for what is not baked"
  echo "preview_bake: DRY RUN: nothing was run"
  exit 0
fi

# --- the package lock ------------------------------------------------------------------------------------------------------
# Waited for here, holding nothing: a preview that held the bake lock while it waited for the package's slots, and the package's
# bake waiting for that lock, stood still together (2026-11-14).
package_wait="${PREVIEW_PACKAGE_WAIT:-7200}"
# A package waiting for the bake lock (tools/package_locks.sh's marker) goes first: a preview started now waits for it, holding
# nothing, instead of taking the lock ahead of it; then the running package is waited for below as before.
# The marker stands beside the bake lock tools/package_locks.sh takes: BAKE_LOCK names it (a test points it at its scratch, FIX.842), else
# <storage>/bake.lock.
waiting_mark="$(dirname "${BAKE_LOCK:-$(python3 tools/store_paths.py storage)/bake.lock}")/package-waiting"
if [[ -f "$waiting_mark" ]] && kill -0 "$(cut -d" " -f1 "$waiting_mark" 2>/dev/null)" 2>/dev/null; then
  if [[ "$package_wait" == 0 ]]; then echo "preview_bake: refused, a landing package waits for the bake lock ($(cut -d" " -f3- "$waiting_mark")); run it again after it" >&2; exit 75; fi
  echo "preview_bake: a landing package waits for the bake lock ($(cut -d" " -f3- "$waiting_mark")); it goes first"
  waited=0
  while [[ -f "$waiting_mark" ]] && kill -0 "$(cut -d" " -f1 "$waiting_mark" 2>/dev/null)" 2>/dev/null; do
    (( waited >= package_wait )) && { echo "preview_bake: the package still waits after $package_wait s (not a failure; run it again)" >&2; exit 75; }
    sleep 15; waited=$(( waited + 15 ))
  done
  sleep 5   # the package marks itself live (godot_slot.sh --package) right after it took the locks
fi
if busy="$(tools/godot_slot.sh --package-status)"; then
  if [[ "$package_wait" == 0 ]]; then echo "preview_bake: refused, $busy; run it again after the package's ENDED line" >&2; exit 75; fi
  echo "preview_bake: $busy; waiting for its end ($package_wait s at most), nothing locked meanwhile"
  tools/godot_slot.sh "--package-wait=$package_wait" || { echo "preview_bake: the package still runs after $package_wait s (not a failure; run it again)" >&2; exit 75; }
fi
source tools/lib/job.sh
job_record "preview-$(basename "$root")" - "preview_bake $*"

mkdir -p "$out" "$logs" || { echo "preview_bake: cannot make $out" >&2; exit 5; }
began=$(date +%s)
declare -a times=()
fail() { echo "preview_bake: FAILED: $*" >&2; echo "preview_bake: VERDICT: FAILED ($*); output $out, logs $logs"; exit 1; }

# The stamp --verify holds the output to: the head, and the tracked files (and the untracked names) as they were at the bake.
# found.json is left out: the preview refreshes it for a moved room and puts it back (below), so it is not the branch's state.
state_hash() { local x=':(exclude)data/overlays/found.json'; { git rev-parse HEAD; git diff HEAD -- . "$x" | sha256sum; git status --porcelain=v1 --untracked-files=all -- . "$x" | sha256sum; } | sha256sum | cut -d' ' -f1; }
# the tracked diff alone (no untracked names): tools/bake_from.py takes a land bake for a landing only when it is the sum of nothing
tracked_hash() { git diff HEAD -- . ':(exclude)data/overlays/found.json' | sha256sum | cut -d' ' -f1; }
stamp_get() { sed -n "s/^$1=//p" "$out/preview.stamp" 2>/dev/null | head -n1; }

# Every entry of data/world that the output does not hold becomes a link to it (read only use: a step unlinks before it writes).
link_world() {
  local entry name
  for entry in "$root"/data/world/*; do
    [[ -e "$entry" ]] || continue
    name="$(basename "$entry")"
    [[ -e "$out/$name" || -L "$out/$name" ]] || ln -s "$entry" "$out/$name"
  done
}
# A link left from an earlier preview that data/world no longer has (or that a step is about to replace) goes; real files stay.
unlink_output() { local name; for name in "$@"; do [[ -L "$out/$name" ]] && rm -f "$out/$name"; done; return 0; }

# The found layer for a branch that moves rooms (FIX.543, 2026-11-16): the bake and the client take room places from
# data/overlays/found.json, which only a landing package refreshes. A preview of a hand move baked the land for the OLD places
# (MAPEDIT.850: a plate and pooled water where the moved rooms were not). So when the branch changed a hand layer, found.json is
# refreshed here for the run and the shipped copy put back when the script ends, whatever happens: never commit the refreshed one.
found_back=""
restore_found() { [[ -n "$found_back" && -f "$found_back" ]] && cp -f "$found_back" "$root/data/overlays/found.json"; return 0; }
# (the play step alone moves no room: no refresh for it)
if (( ! nobake && ! only_verify )) && (( land || edges || sides )); then
  fbase="$(git merge-base HEAD origin/main 2>/dev/null)"
  fx=(':(exclude)data/overlays/found.json' ':(exclude)data/overlays/props.json.gz')
  if { [[ -n "$fbase" ]] && git diff --name-only "$fbase" -- data/overlays "${fx[@]}" | grep -q .; } \
     || git status --porcelain -- data/overlays "${fx[@]}" | grep -q .; then
    if ! git diff --quiet -- data/overlays/found.json; then
      echo "preview_bake: found.json has changes here already; left as it is (not refreshed, not put back)"
    else
      found_back="$logs/found.shipped.json"
      cp -f "$root/data/overlays/found.json" "$found_back"
      trap 'code=$?; restore_found; job_end "$code"' EXIT   # job.sh's own EXIT trap, kept
      echo "preview_bake: the branch changes a hand layer: refreshing found.json for this run (put back at the end)"
      tools/godot_slot.sh tools/found_refresh.sh "--map=$map" > "$logs/found-refresh.log" 2>&1 \
        || fail "found refresh (logs/found-refresh.log); the preview would bake the old room places"
    fi
  fi
fi

run_step() {   # run_step NAME COMMAND...: timed, logged
  local name="$1"; shift
  echo "[$name] $(printf '%q ' "$@")"
  local start=$(date +%s) code
  nice -n "$NICE" "$@" > "$logs/$name.log" 2>&1; code=$?
  local wall=$(( $(date +%s) - start ))
  times+=("$name ${wall}s")
  if (( code == 75 )); then echo "preview_bake: NO SLOT for $name (not a failure; run it again)" >&2; exit 75; fi
  if (( code != 0 )); then tail -n 15 "$logs/$name.log" | sed 's/^/      /' >&2; fail "$name (exit $code, $logs/$name.log)"; fi
  echo "    done in $wall s"
}

# --- bake ------------------------------------------------------------------------------------------------------------------
if (( land || edges || sides || play )); then
  rm -f "$out/preview.stamp" "$out/preview.verified"
  if (( land )); then
    [[ -z "$rooms" ]] || echo "preview_bake: --rooms does not narrow the land bake (map-wide; a height edit alone solves only its tiles)"
    find "$out" -maxdepth 1 -type l -delete
    run_step land "${cmd_land[@]}"
    link_world
  else
    link_world
    if (( edges )) && [[ -n "$rooms" ]]; then
      # the faces touching the rooms, laid into the shipped table; a moved room needs the whole table (edges_merge.py exit 3)
      run_step edges_rooms "${cmd_edge_rooms[@]}"
      echo "[edges_merge] $(printf '%q ' "${cmd_edge_merge[@]}")"
      "${cmd_edge_merge[@]}" > "$logs/edges_merge.log" 2>&1; code=$?
      sed 's/^/    /' "$logs/edges_merge.log"
      if (( code == 3 )); then unlink_output edges.json.gz; run_step edges "${cmd_edges[@]}"; run_step edge_marks "${cmd_edge_marks[@]}"
      elif (( code != 0 )); then fail "edges_merge (exit $code, $logs/edges_merge.log)"; fi
    elif (( edges )); then unlink_output edges.json.gz; run_step edges "${cmd_edges[@]}"; run_step edge_marks "${cmd_edge_marks[@]}"; fi
    if (( sides )); then
      [[ -f "$out/edges.json.gz" && ! -L "$out/edges.json.gz" ]] || echo "preview_bake: sides on the shipped edge table (no edge step in this output)"
      unlink_output sides.json side_pieces.bin frame_land.bin
      run_step compose "${cmd_compose[@]}"
      run_step pieces "${cmd_pieces[@]}"
    fi
    if (( play )); then unlink_output play_zones.json; run_step play python3 -m bake.play_zones "--out=$out"; fi
  fi
  {
    echo "head=$(git rev-parse HEAD)"
    echo "state=$(state_hash)"
    echo "tracked=$(tracked_hash)"
    echo "steps=$([[ $land == 1 ]] && echo land || echo "$plan")"
    echo "built=$(date +%s)"
    echo "seconds=$(IFS=,; echo "${times[*]}")"
  } > "$out/preview.stamp"
elif [[ -n "$plan" || ( $only_verify == 0 && $nobake == 0 ) ]]; then
  # stale.py said fresh: the output is the shipped world, linked, and says so in its stamp
  link_world
  rm -f "$out/preview.verified"
  { echo "head=$(git rev-parse HEAD)"; echo "state=$(state_hash)"; echo "tracked=$(tracked_hash)"; echo "steps=none (fresh)"; echo "built=$(date +%s)"; echo "seconds="; } > "$out/preview.stamp"
else
  link_world
fi

# --- one look --------------------------------------------------------------------------------------------------------------
verdict="baked"
[[ -n "$plan" ]] || verdict="no bake"
if [[ -n "$smoke_name" ]]; then
  echo "[smoke] $smoke_name on $out"
  start=$(date +%s)
  MUME_WORLD_FINE="$out" "${cmd_smoke[@]}" > "$logs/smoke.log" 2>&1; code=$?
  wall=$(( $(date +%s) - start ))
  tail -n 6 "$logs/smoke.log" | sed 's/^/      /'
  (( code == 75 )) && { echo "preview_bake: NO SLOT for the smoke (not a failure; run it again)" >&2; exit 75; }
  (( code == 0 )) || fail "smoke $smoke_name exit $code in $wall s ($logs/smoke.log)"
  verdict="$verdict, smoke $smoke_name passed in $wall s"
  times+=("smoke ${wall}s")
fi
if [[ -n "$capture" ]]; then
  echo "[capture] room $cap_room into $cap_dir"
  start=$(date +%s)
  CAPTURE_VIEWS="${CAPTURE_VIEWS:-play,wide}" MUME_WORLD_FINE="$out" "${cmd_capture[@]}" > "$logs/capture.log" 2>&1; code=$?
  wall=$(( $(date +%s) - start ))
  (( code == 75 )) && { echo "preview_bake: NO SLOT for the capture (not a failure; run it again)" >&2; exit 75; }
  (( code == 0 )) || fail "capture exit $code ($logs/capture.log)"
  verdict="$verdict, capture of $cap_room in $cap_dir"
  times+=("capture ${wall}s")
fi

# --- verify: the bake's checks and the suite, on this same output ----------------------------------------------------------
if (( verify )); then
  [[ -f "$out/preview.stamp" ]] || { echo "preview_bake: refused: no preview output at $out (bake first: tools/preview_bake.sh --steps=...)" >&2; exit 5; }
  if [[ "$(stamp_get head)" != "$(git rev-parse HEAD)" ]]; then
    echo "preview_bake: refused: the output was baked at $(stamp_get head | cut -c1-9), the branch head is now $(git rev-parse --short HEAD): bake again" >&2; exit 5
  fi
  if [[ "$(stamp_get state)" != "$(state_hash)" ]]; then
    echo "preview_bake: refused: tracked files changed since the bake (the inputs are not the output's): bake again" >&2; exit 5
  fi
  echo "[verify] on $out (no new bake)"
  rm -f "$out/preview.verified"
  world_verified=no
  if [[ -f "$out/world.json" && ! -L "$out/world.json" ]]; then
    run_step world_verify "${cmd_worldverify[@]}"
    world_verified=yes
  else
    echo "    world_bake.py --verify: left out (no land bake in this output; the side pass checked its own rules)"
  fi
  jobs="$GATE_JOBS"
  if [[ ! "$jobs" =~ ^[1-9][0-9]*$ ]]; then jobs="$(tools/godot_slot.sh --limit 2>/dev/null)"; [[ "$jobs" =~ ^[1-9][0-9]*$ ]] || jobs=1; (( jobs > 6 )) && jobs=6; fi
  start=$(date +%s)
  rm -rf "$out/verify-map"     # an earlier verify's results are not this one's
  MUME_WORLD_FINE="$out" tests/run_all.sh --tier=map --jobs="$jobs" "--out=$out/verify-map" "--map=$map" --no-cache > "$logs/verify.log" 2>&1; map_code=$?
  python3 tools/gate_json.py get "$out/verify-map/summary.json" line 2>/dev/null | sed 's/^/preview_bake: map tier: /'
  (( map_code == 75 )) && { echo "preview_bake: NO SLOT for the map tier (not a failure; run it again)" >&2; exit 75; }
  if [[ -s "$out/verify-map/results.txt" ]]; then
    python3 tools/gate_results.py compare "$out/verify-map/results.txt" | sed 's/^/preview_bake: /'
    compare_code=${PIPESTATUS[0]}
    (( compare_code == 1 )) && fail "the map tier has reds main does not ($logs/verify.log)"
    (( compare_code == 3 && map_code != 0 )) && echo "preview_bake: WARNING: the map tier's reds are uncompared (no stored main result); read them above"
  else
    fail "the map tier left no results ($logs/verify.log)"
  fi
  times+=("verify $(( $(date +%s) - start ))s")
  verdict="$verdict, verified (map tier)"
  # the record tools/land.sh --bake-from reads (tools/bake_from.py): this bake (the stamp's head and time) passed its verify
  { echo "head=$(stamp_get head)"; echo "built=$(stamp_get built)"; echo "world_verify=$world_verified"; echo "verified=$(date +%s)"; } > "$out/preview.verified"
fi

echo "preview_bake: timings: $(IFS=,; echo "${times[*]:-none}"); $(( $(date +%s) - began )) s in all"
echo "preview_bake: output $out; logs $logs$([[ -n "$capture" ]] && echo "; capture $cap_dir")"
python3 tools/entrance_report.py "$out" || true      # aloud: the ways in the bake gave no setting (a warning, never a failure)
echo "preview_bake: VERDICT: PASSED ($verdict)"
exit 0
