#!/usr/bin/env bash
# Runs every tests/*_smoke.gd with the map, six at a time (--jobs; NICE, machine.conf: the user's game may be running), and
# writes one log per test and a results line per test (name, exit code, seconds, and TIMEOUT when it was cut off)
# under OUT.
#
#   tests/run_all.sh [--map=/path/to/arda.xml] [--jobs=6] [--out=DIR] [--tier=TIER] [--no-cache] [--coarse]
#                    [--first=a_smoke,b_smoke] [name_smoke ... | height_checks]
#
# height_checks names the height field's invariant checks on both bake modes (shape + placement contract + height
# audit, the eye, ways on the ground; tiers.txt), the @quick ones after making the quick bake current.
#
# --first names tests to START first, in that order, before the others' longest first (tools/verifier.sh: the tests
# red last time and those a landing changed, so that their answer comes early in a long run); a name not among the
# tests of this run is passed over, and a serial test comes before them.
#
# --tier picks the tests by tests/tiers.txt (fast, map, capture, live, nightly, parked; a test not listed there is map):
# fast is the tests needing no map (seconds each), all is every test but the live, the nightly and the parked ones
# (nightly: the timing checks and the long full runs, once a day on an idle machine, never in a gate unless named;
# parked: kept in the tree, run only by name; tiers.txt says why each is). Without names or --tier, the same as all.
# WAYLAND_DISPLAY is unset for the tests (geo_tool_smoke's off-screen capture fails with it).
# A test whose tiers.txt line says `serial` runs alone, before the others. One whose line says `idle` (it checks
# wall-clock time: FEAT.37, 2026-10-15) runs alone after those, each only once the machine is idle: the 1-minute load
# at most INDEMMA_IDLE_LOAD (5) and no Godot process running, waited for up to TEST_IDLE_WAIT seconds (3600; the wait is
# printed and kept in waits.txt as `name@idle seconds`). Where it never comes the test runs anyway and its timing
# checks say "SKIPPED: machine busy (...)" instead of failing (tests/test_support.gd's timing_check()). Each Godot
# uses about one core, so six at a time suits the 12-core machine (the user, 2026-10-01); --jobs=1 on a busy one.
#
# Every test is killed after TEST_TIMEOUT seconds (600 by default; run.sh's own timeout, with a hard kill 30 s later)
# and its line says TIMEOUT: nothing here can wait for ever. A tiers.txt line may give one test its own limit with a
# word `timeout=SECONDS` (it replaces TEST_TIMEOUT for that test, and so its watchdog, INDEMMA_TIMEOUT; a fast-tier test
# in a shared Godot ignores it). The longest tests start first, by the times of the last
# run (kept in the repository's common git directory, test-durations, shared by every worktree), so that the run ends
# when the longest test does rather than when the last one started does. Without names, the Python unittests
# (tests/test_*.py) run too, as `python_unittests`, in the fast tier and the whole suite, but for the modules listed in
# tests/python_on_demand.txt; `tests/run_all.sh test_x.py ...` runs the named modules (those too) and nothing else.
#
# A tiers.txt line `name_smoke@variant TIER [serial] [xvfb] [engine arguments] [-- test arguments]` is one more run of
# tests/name_smoke.gd, named name_smoke@variant: with `xvfb` off screen (xvfb-run on a display number of its own from
# 291 up, --display-driver x11, never the real display) instead of headless, the engine arguments before --script and
# the test's own after --map. A variant runs only when its tier is asked for by name (--tier=capture), or it is named.
#
# --cold runs each test twice in a user:// of its own that starts EMPTY (a fresh temporary directory, removed at the
# end; never the game's, never the shared ~/.local/share/indemma-tests): the first pass finds no space rules cache and
# no shader cache, the second what the first left. Both must pass. tools/cold_report.py then prints each pass's
# seconds and the load's stages from StartupMonitor's startup.jsonl, cold beside warm, and fails the run where a cold
# pass read its spaces from a cache. The logs are NAME.log (cold) and NAME.warm.log; the times of the last run
# (test-durations) stay as they were.
#
# Leaks fail a test. At exit Godot reports the objects still alive ("N ObjectDB instances were leaked at exit"),
# the resources still in use and the RIDs never freed; a test that passed but left more objects than its allowance
# in tests/leaks.txt (50 for a test not listed) fails, its results line saying
# LEAK n>limit. Every test's counts (objects, resources, RIDs, and the "did not unpair geometries from light" lines;
# under --cold the larger object and resource counts of the two passes) are written to OUT/leaks.txt, which is what to
# read when lowering an allowance. A test that passed but whose log has an unpair line fails too (UNPAIR n): the
# engine prints it only where the scene is drawn, so it can only fail a test that draws.
#
# The fast tier's tests share Godots (TODO T.13): most of a fast test's seconds went to compiling the project's
# scripts, which tests/shared_runner.gd does once for many. Those not serial, not `own` (tiers.txt) and not a variant
# are packed, longest first, into SHARED_GROUPS lists (one fewer than the machine's slots, `tools/godot_slot.sh --limit`, and at least one); each list runs in one Godot under one slot, and
# tests/shared_split.py turns its output into each test's log and results line as before. A test that ends the
# runner's process (a quit() instead of end_test()) fails or passes on its own exit code and the runner starts again
# after it. Their leaks.txt counts are the objects each left alive, not the engine's exit report, and do not fail a
# test. --no-shared (and --cold) runs every test in a Godot of its own, as before.
# The map tier's tests share Godots too (PERF.57), in lists of their own (OUT/shared-map-N.txt, MAP_GROUPS of them, the
# fast rule's count by default): a map test is pooled when its tiers.txt line is `name map` and nothing more (no `own`,
# `serial`, `idle`, `timeout=`, engine or test arguments; a header asking for more than the pool gives runs alone).
# Their Godots charge godot_slot.sh under the key tests/shared_runner.gd@map (GODOT_SLOT_KEY), get the room-buffer
# ceiling TEST_ROOM_BUDGET_GB (2) as every map test's Godot does, and end cleanly between two tests past MAP_RSS_CAP_MB
# resident (9000) or MAP_GROUP_SECONDS since their start (870 less TEST_TIMEOUT: godot_slot.sh stops a light job at
# 900 s), the rest of the list started again. OUT/rss.txt holds each pooled test's resident MB after it. Pooled tests
# fail on no leak allowance (leaks.txt counts them only). tools/map_own.py marks the tests that need a Godot of their
# own from a machine's slot log: over 8500 MB or 200 s.
# Every test Godot runs with glibc's MALLOC_MMAP_THRESHOLD_ fixed at 128 KB (PERF.58): the allocator's own threshold
# climbs to 32 MB as large blocks are freed, after which a freed world's tables stay in the heap; fixed, each large
# block is its own mapping and goes back to the system when it is freed.
# A test whose second line is `# world: readonly` (PERF.59) shares the world LayoutPipeline holds for the process with the
# other such tests of its Godot; they stand first in each map list, and the first test without the header lets the world go.
#
# --record-deps (TODO T.12) runs every test in a Godot of its own with the ENGINE under strace (run.sh's
# INDEMMA_ENGINE_WRAP; not run.sh itself, which reads every script) and keeps what it touched inside the repository in
# the common git directory's test-deps/NAME.txt: the files it opened (scripts too, since 2026-10-07), the folders it
# listed and the paths it only asked about. tools/pick_tests.py reads it to pick the tests a landing's data changes
# need, and for a test that passed tools/test_cache.py seals it (test-deps/sealed/NAME/<key>.txt): that test's cache
# key is then made of those files alone and no longer of the whole tree. A record run never reads the cache, stores
# its passes, and leaves test-durations alone (a traced test is slower).
#
# The wait for a slot is kept apart from the run (the dev-speed report, measure 1, 2026-10-07). A results line is
# `name code SECONDSs [TIMEOUT | RUNAWAY | LEAK n>limit | NOSLOT [STARVED]] [errors=N] [late=N] [wait=SECONDSs]` (errors and late for a
# test in a shared Godot: the engine's plain ERROR lines while it ran, which fail nothing, and the SCRIPT ERRORs
# logged after its verdict, which fail it; tests/shared_runner.gd): the seconds are the test's own, counted from
# when its slot came, and the wait follows at the end for a test in a Godot of its own. OUT/waits.txt has every wait,
# a line `name seconds` per slot asked for (`@shared-N` for a shared Godot's list). A test that never got a slot within
# GODOT_SLOT_WAIT is `name 75 0s NOSLOT`: it did not run, is named apart from the failed ones, leaves test-durations
# alone, and the run's exit code is 75 when nothing else failed. Every run appends a line to the common git directory's
# test-runs.log: when it began, the worktree, HEAD, whether the tree was clean, the wall seconds, the seconds waited
# (summed over the tests, so above the wall time where several waited at once), the counts and the tests.
#
# The result cache (the dev-speed report, measure 3, 2026-10-07; tools/test_cache.py has the key and what is NOT in
# it): a test that passed on the same inputs, in any worktree, is not run again. Its results line is
# `name 0 0s CACHED`, the summary counts it, and it keeps its time in test-durations. The passes of this run are stored
# when it ends, unless an input changed meanwhile. --no-cache (or TEST_CACHE=0) runs every test and stores the passes
# anew: the nightly and the full run use it. --coarse (or TEST_CACHE_COARSE=1) keys every test on the whole tree, as
# before the recorded lists were used. Serial and idle tests, the capture, live and nightly tiers and the variants are
# never cached;
# --cold neither reads the cache nor writes it.
#
# The map defaults to map.conf's. The tests' user:// is their own (run.sh): the game's is not touched. Exit
# code 0 when every requested test has one passing verdict, 1 for failure/incomplete results, 75 for NOSLOT,
# and 5 for invalid arguments; session_live_smoke needs a live MMapper link and fails without one.
set -uo pipefail
cd "$(dirname "$0")/.."
source ./map.conf
source tools/machine.sh   # NICE, SCRATCH (TMPDIR), GATE_JOBS: tools/machine.sh
map="$MUME_MAP"
jobs=6
out="$TMPDIR/indemma-tests-$$"
tier=""
cold=0
shared=1
record=0
python=0
first=""
cache="${TEST_CACHE:-1}"
names=()
pymodules=()
for argument in "$@"; do
  case "$argument" in
    --map=*) map="${argument#--map=}" ;;
    --jobs=*) jobs="${argument#--jobs=}" ;;
    --out=*) out="${argument#--out=}" ;;
    --tier=*) tier="${argument#--tier=}" ;;
    --cold) cold=1 ;;
    --no-shared) shared=0 ;;
    --no-cache) cache=0 ;;
    --first=*) first="${argument#--first=}" ;;
    --coarse) export TEST_CACHE_COARSE=1 ;;
    --record-deps) record=1; shared=0 ;;
    python_unittests) python=1 ;;
    # A Python module by name (tests/python_on_demand.txt lists those the plain python_unittests skips).
    test_*.py) python=1; pymodules+=("$argument") ;;
    # The height field's invariant checks on both bake modes (docs/tasks/archive/height-field/tests.md).
    height_checks) names+=(height_invariants_smoke height_invariants_smoke@quick ways_ends_smoke ways_ends_smoke@quick) ;;
    -*) echo "run_all.sh: unknown argument $argument" >&2; exit 5 ;;
    *) names+=("${argument%.gd}") ;;
  esac
done
[[ "$jobs" =~ ^[1-9][0-9]*$ ]] || { echo "run_all.sh: --jobs must be a positive integer" >&2; exit 5; }
case "$tier" in
  ""|fast|map|capture|live|nightly|parked|all) ;;
  *) echo "run_all.sh: unknown tier $tier" >&2; exit 5 ;;
esac
[[ -n "$out" ]] || { echo "run_all.sh: --out must name a directory" >&2; exit 5; }
for groups_var in SHARED_GROUPS MAP_GROUPS; do
  if [[ -n "${!groups_var:-}" && ! "${!groups_var}" =~ ^[1-9][0-9]*$ ]]; then
    echo "run_all.sh: $groups_var must be a positive integer" >&2; exit 5
  fi
done
# A test's tier, once even where tiers.txt lists it twice (offline_avatar_smoke, 2026-11-06).
tier_of() { awk -v n="$1" '$1 == n { t = $2 } END { print (t == "" ? "map" : t) }' tests/tiers.txt; }
export -f tier_of
export TEST_ROOM_BUDGET_GB="${TEST_ROOM_BUDGET_GB:-2}"
export MALLOC_MMAP_THRESHOLD_="${MALLOC_MMAP_THRESHOLD_:-131072}"
export MAP_RSS_CAP_MB="${MAP_RSS_CAP_MB:-9000}"
export MAP_GROUP_SECONDS="${MAP_GROUP_SECONDS:-$(( 870 - ${TEST_TIMEOUT:-600} > 60 ? 870 - ${TEST_TIMEOUT:-600} : 60 ))}"
# Only python_unittests named: that and nothing more.
if (( ${#names[@]} == 0 )) && ! (( python )); then
  for path in tests/*_smoke.gd; do
    name="$(basename "$path" .gd)"
    of="$(tier_of "$name")"
    if [[ -z "$tier" || "$tier" == all ]]; then [[ "$of" == live || "$of" == nightly || "$of" == parked ]] || names+=("$name")
    elif [[ "$of" == "$tier" ]]; then names+=("$name")
    fi
  done
  [[ -z "$tier" || "$tier" == all || "$tier" == fast ]] && python=1
  while read -r name of; do
    [[ "$of" == "$tier" ]] && names+=("$name")
  done < <(awk '$1 ~ /@/ { print $1, $2 }' tests/tiers.txt)
fi
for name in "${names[@]}"; do
  if [[ ! "$name" =~ ^[a-zA-Z0-9_]+(@[a-zA-Z0-9_-]+)?$ || ! -f "tests/${name%%@*}.gd" ]]; then
    echo "run_all.sh: no test named $name" >&2; exit 5
  fi
  if [[ "$name" == *@* ]] && ! awk -v n="$name" '$1 == n { found = 1 } END { exit !found }' tests/tiers.txt; then
    echo "run_all.sh: no variant named $name" >&2; exit 5
  fi
done
# FIX.384: in a worktree, what every test needs is there first (tools/worktree_setup.sh --check: the import cache, the
# store's packs and the world pack, the native libraries built from this tree's sources), else the setup runs once, else
# the run stops with one NOT READY line and exit 75 (not a test failure) instead of a dozen reds (native_*, gag_*,
# water_*: 15 in the 2026-11-07 audit). quick_gate.sh checks the same before it calls this (ready_or_stop, tools/lib/machine.sh).
mkdir -p "$out" || exit 1
ready_or_stop "$out/ready.txt" run_all.sh
# A test on the quick bake (`-- --bake=quick` in tiers.txt) reads tools/height_quick_world.sh's world: made current first
# (nothing to do when its stamp is the release's; about 4 minutes when data/world or the bake tools changed).
if printf '%s\n' "${names[@]}" | grep -q '@quick$'; then
  tools/height_quick_world.sh || echo "run_all.sh: the quick bake could not be made; the @quick tests will say so" >&2
fi
# Repeated names request one verdict, whether the test runs or is cached.
mapfile -t names < <(printf '%s\n' "${names[@]}" | awk 'NF && !seen[$0]++')
mkdir -p "$out" || exit 1
run_began=$(date +%s)
: > "$out/results.txt"
: > "$out/leaks.txt"
: > "$out/waits.txt"
durations="$(git rev-parse --git-common-dir 2>/dev/null)/test-durations"
rmdir "$out"/.display-* 2> /dev/null
cold_root=""
if (( cold )); then
  cold_root="$(mktemp -d "$TMPDIR/indemma-cold-XXXXXX")"
  trap 'rm -rf "$cold_root"' EXIT
  : > "$out/cold.txt"
fi
deps_dir="$(git rev-parse --git-common-dir 2>/dev/null)/test-deps"
(( record )) && mkdir -p "$deps_dir"
export map out cold cold_root record deps_dir
total=$(( ${#names[@]} + python ))
wanted=("${names[@]}")
(( python )) && wanted+=(python_unittests)
printf '%s\n' "${wanted[@]}" | awk 'NF' > "$out/wanted.txt"
# The tests stored green on these inputs are not run (tools/test_cache.py); the keys of the rest are kept for the end.
(( cold )) && cache=-1
# A trial bake (MUME_WORLD_FINE, INDEMMA_HEIGHTS) is not in the cache's key: a pass on it must not stand for the
# shipped land, nor the shipped land's pass for it (2026-10-29: a trial's red came back CACHED green).
[[ -n "${MUME_WORLD_FINE:-}" || -n "${INDEMMA_HEIGHTS:-}" ]] && cache=-1
(( record && cache == 1 )) && cache=0
cached=0
if (( cache >= 0 )) && python3 tools/test_cache.py lookup "--map=$map" "--keys-out=$out/cache-keys.txt" "${wanted[@]}" > "$out/cache-hits.txt" 2> "$out/cache.log"; then
  if (( cache == 1 )) && [[ -s "$out/cache-hits.txt" ]]; then
    awk '{ print $1, "0 0s CACHED" }' "$out/cache-hits.txt" >> "$out/results.txt"
    cached=$(grep -c . "$out/cache-hits.txt")
    left=()
    for name in "${names[@]}"; do
      grep -q -x -F -e "$name" <(awk '{ print $1 }' "$out/cache-hits.txt") || left+=("$name")
    done
    names=("${left[@]}")
    grep -q '^python_unittests ' "$out/cache-hits.txt" && python=0
  fi
else
  (( cache < 0 )) || echo "run_all.sh: the result cache could not be read ($out/cache.log); running everything" >&2
  rm -f "$out/cache-keys.txt"
fi
export TEST_TIMEOUT="${TEST_TIMEOUT:-600}"
# The seconds a test may take: its tiers.txt word `timeout=SECONDS` (any word after the tier), else TEST_TIMEOUT.
timeout_of() {
  local seconds
  seconds="$(awk -v n="$1" '$1 == n { for (i = 3; i <= NF; i++) if ($i ~ /^timeout=[0-9]+$/) { sub(/^timeout=/, "", $i); print $i } }' tests/tiers.txt | tail -n 1)"
  echo "${seconds:-$TEST_TIMEOUT}"
}
export -f timeout_of
one() {
  local started=$(date +%s) code word past=0 display=291 pass at log limit asked waited=0 noslot=0
  limit="$(timeout_of "$1")"
  local launch=() engine=(--headless) extra=() passes=(run) data=()
  # What tiers.txt says after the test's tier: `serial`, `xvfb`, engine arguments, `--`, the test's own arguments.
  for word in $(awk -v n="$1" '$1 == n { for (i = 3; i <= NF; i++) print $i }' tests/tiers.txt); do
    case "$past:$word" in
      0:serial|0:own|0:idle|0:timeout=*) ;;
      0:xvfb)
        until mkdir "$out/.display-$display" 2> /dev/null && [[ ! -e "/tmp/.X$display-lock" && ! -e "/tmp/.X11-unix/X$display" ]]; do
          display=$(( display + 1 ))
        done
        launch=(xvfb-run -n "$display" -s "-screen 0 1280x800x24")
        engine=(--display-driver x11) ;;
      0:--) past=1 ;;
      0:*) engine+=("$word") ;;
      *) extra+=("$word") ;;
    esac
  done
  local trace=() budget=()
  [[ "$(tier_of "$1")" == map ]] && budget=("INDEMMA_ROOM_BUDGET_GB=${INDEMMA_ROOM_BUDGET_GB:-$TEST_ROOM_BUDGET_GB}")
  (( record )) && trace=("INDEMMA_ENGINE_WRAP=strace -f -qq --kill-on-exit -e trace=%file -e signal=none -o $out/$1.strace")
  if (( cold )); then
    passes=(cold warm)
    data=("XDG_DATA_HOME=$cold_root/$1" "INDEMMA_TEST_DATA=$cold_root/$1")
    mkdir -p "$cold_root/$1"
  fi
  for pass in "${passes[@]}"; do
    at=$(date +%s.%N)
    log="$out/$1.log"
    [[ "$pass" == warm ]] && log="$out/$1.warm.log"
    # One machine-wide slot per pass (tools/godot_slot.sh: GODOT_SLOTS, and a wait while the load is high), so several
    # sessions' runs together stay within the limit whatever their --jobs; the time counts from when the slot came,
    # and the wait for it is kept apart.
    asked=$at
    python3 tools/lib/log_guard.py "$log" -- env GODOT_SLOT_TIMEOUT=0 tools/godot_slot.sh bash -c 'date +%s.%N > "$0"; exec "$@"' "$out/$1.started" \
      "${launch[@]}" env -u WAYLAND_DISPLAY INDEMMA_TIMEOUT="$limit" "${data[@]}" "${trace[@]}" "${budget[@]}" ./run.sh "${engine[@]}" --script "tests/${1%%@*}.gd" -- "--map=$map" "${extra[@]}"
    code=$?
    if [[ -f "$out/$1.started" ]]; then
      at=$(cat "$out/$1.started")
      rm -f "$out/$1.started"
    elif (( code == 75 )); then
      # No slot within GODOT_SLOT_WAIT: the test never started.
      noslot=1
      at=$(date +%s.%N)
    fi
    waited=$(awk -v w="$waited" -v a="$asked" -v b="$at" 'BEGIN { printf "%d", w + b - a + 0.5 }')
    [[ "$pass" == warm ]] || started=${at%.*}
    if (( cold )); then
      cp "$cold_root/$1"/godot/app_userdata/*/logs/startup.jsonl "$out/$1.$pass.jsonl" 2> /dev/null
      echo "$1 $pass $code $(awk -v a="$at" -v b="$(date +%s.%N)" 'BEGIN { printf "%.1f", b - a }')" \
        "$(find "$cold_root/$1" -path '*/cache/spaces/*' -type f | wc -l)" \
        "$(find "$cold_root/$1" \( -path '*/shader_cache/*' -o -path '*/vulkan/*' \) -type f | wc -l)" >> "$out/cold.txt"
    fi
    (( code == 0 )) || break
  done
  if (( record )) && [[ -f "$out/$1.strace" ]]; then
    python3 tools/pick_tests.py --record="$out/$1.strace" > "$deps_dir/$1.txt" && rm -f "$out/$1.strace"
  fi
  echo "$1 $waited" >> "$out/waits.txt"
  if (( noslot )); then
    echo "$1 75 0s NOSLOT wait=${waited}s" >> "$out/results.txt"
    return
  fi
  if (( code == 124 || code == 137 )) && ! grep -q '^Godot Engine v' "$log"; then
    echo "run_all.sh: STARVED: cut off before the engine started (the machine, not the test)" >> "$log"
    echo "$1 75 0s NOSLOT STARVED wait=${waited}s" >> "$out/results.txt"
    return
  fi
  local mark="" counts objects limit unpaired
  (( code == 124 || code == 137 )) && mark=" TIMEOUT"
  (( code == 141 )) && mark=" RUNAWAY"
  # The engine's exit report, from every pass's log: the largest of each count.
  counts="$(cat "$out/$1.log" "$out/$1.warm.log" 2> /dev/null | awk '
    /ObjectDB instances? (were|was) leaked/ { for (i = 1; i < NF; i++) if ($(i + 1) == "ObjectDB") o = ($i > o ? $i : o) }
    /resources? still in use at exit/ { for (i = 1; i < NF; i++) if ($(i + 1) ~ /^resources?$/) r = ($i > r ? $i : r) }
    /RIDs? (allocations )?(of type .*)?(were|was) leaked/ { for (i = 1; i < NF; i++) if ($(i + 1) ~ /^RIDs?$/) d += $i }
    /BUG, indexing did not unpair geometries from light/ { u++ }
    END { printf "%d %d %d %d", o, r, d, u }')"
  objects="${counts%% *}"
  unpaired="${counts##* }"
  echo "$1 $counts" >> "$out/leaks.txt"
  # The test's own line, else (for name@variant) its test's, else 50.
  limit="$(awk -v n="$1" -v t="${1%%@*}" '$1 == n { own = $2 } $1 == t { base = $2 }
    END { print (own != "" ? own : (base != "" ? base : 50)) }' tests/leaks.txt)"
  if (( code == 0 && objects > limit )); then
    code=1
    mark=" LEAK $objects>$limit"
  fi
  # A light that left the tree with geometry it was not unpaired from (Godot #121989; RenderLayers.UNDRAWN_LAYER): the
  # game's own doing wherever it is printed, which is only where a test draws (the capture tier). None is allowed.
  if (( code == 0 && unpaired > 0 )); then
    code=1
    mark=" UNPAIR $unpaired"
  fi
  echo "$1 $code $(( $(date +%s) - started ))s$mark wait=${waited}s" >> "$out/results.txt"
}
export -f one
# Longest first, by the last run's seconds; a test never timed counts as long.
by_length() {
  local name seconds
  for name in "$@"; do
    seconds="$(awk -v n="$name" '$1 == n { s = $2 } END { print (s == "" ? 100000 : s) }' "$durations" 2>/dev/null)"
    echo "${seconds:-100000} $name"
  done | sort -k1,1nr | awk '{ print $2 }'
}
word_of() { awk -v n="$1" -v w="$2" '$1 == n { for (i = 3; i <= NF; i++) { if ($i == "--") break; if ($i == w) found = 1 } } END { exit !found }' tests/tiers.txt; }
world_readonly_of() { [[ "$(sed -n '2p' "tests/$1.gd" 2>/dev/null)" == "# world: readonly" ]]; }
serial_of() { word_of "$1" serial; }
idle_of() { word_of "$1" idle; }
shared_of() { awk -v n="$1" 'BEGIN { ok = 0 } $1 == n { t = $2; ok = (t == "map" && NF >= 3) ? 0 : 1; for (i = 3; i <= NF; i++) { if ($i == "--") break; if ($i == "serial" || $i == "own" || $i == "idle") ok = 0 } } END { exit !(ok && (t == "fast" || t == "map")) }' tests/tiers.txt; }
# Waits until the machine is idle for a test that checks wall-clock time (the header's `idle`), at most TEST_IDLE_WAIT
# seconds; says what it waited for. Never fails: a test run on a busy machine skips its timing checks itself.
idle_wait() {
  local began=$SECONDS load godots limit="${INDEMMA_IDLE_LOAD:-5}" most="${TEST_IDLE_WAIT:-3600}" said=0
  while true; do
    load="$(cut -d' ' -f1 /proc/loadavg 2>/dev/null || echo 0)"
    godots="$(ps -eo comm= 2>/dev/null | grep -i '^godot' | grep -civ '^godot_slot')"
    if awk -v l="$load" -v m="$limit" 'BEGIN { exit !(l <= m) }' && (( godots == 0 )); then break; fi
    if (( SECONDS - began >= most )); then
      echo "run_all.sh: $1: the machine never went idle in $most s (load $load, $godots Godot process(es)); it runs, its timing checks skipped" >&2
      break
    fi
    (( said++ % 10 == 0 )) && echo "run_all.sh: $1 waits for an idle machine (load $load over $limit, or $godots Godot process(es) running)" >&2
    sleep "${TEST_IDLE_POLL:-30}"
  done
  echo "$1@idle $(( SECONDS - began ))" >> "$out/waits.txt"
}
export -f idle_wait
# One list of tests run in one Godot after another (the header); again for those after a test that ended it.
group() {
  local list="$1" log code=0 asked at name tag previous
  local pool=() cap=0 cap_s=0
  tag="@$(basename "$list" .txt)"
  if [[ "$tag" == @shared-map-* ]]; then
    pool=(GODOT_SLOT_KEY=tests/shared_runner.gd@map "INDEMMA_ROOM_BUDGET_GB=${INDEMMA_ROOM_BUDGET_GB:-$TEST_ROOM_BUDGET_GB}")
    cap="$MAP_RSS_CAP_MB"
    cap_s="$MAP_GROUP_SECONDS"
  fi
  while [[ -s "$list" ]]; do
    log="$list.$(date +%s%N).log"
    asked=$(date +%s.%N)
    python3 tools/lib/log_guard.py "$log" -- env "${pool[@]}" GODOT_SLOT_TIMEOUT=0 tools/godot_slot.sh bash -c 'date +%s.%N > "$0"; exec "$@"' "$list.started" \
      env -u WAYLAND_DISPLAY INDEMMA_TIMEOUT="$(( TEST_TIMEOUT * 4 ))" SHARED_RSS_CAP_MB="$cap" SHARED_TIME_CAP_S="$cap_s" \
      TEST_DEADLINE="$TEST_TIMEOUT" ./run.sh --headless --script tests/shared_runner.gd -- "--tests=$list" "--map=$map"
    code=$?
    at=$(date +%s.%N)
    if [[ -f "$list.started" ]]; then
      at=$(cat "$list.started")
      rm -f "$list.started"
    elif (( code == 75 )); then
      # No slot within GODOT_SLOT_WAIT: none of the list's tests started.
      echo "$tag $(awk -v a="$asked" -v b="$at" 'BEGIN { printf "%d", b - a + 0.5 }')" >> "$out/waits.txt"
      while read -r name; do
        [[ -z "$name" ]] || echo "$name 75 0s NOSLOT" >> "$out/results.txt"
      done < "$list"
      : > "$list"
      break
    fi
    echo "$tag $(awk -v a="$asked" -v b="$at" 'BEGIN { printf "%d", b - a + 0.5 }')" >> "$out/waits.txt"
    previous="$(cat "$list")"
    python3 tests/shared_split.py "$log" "$list" "$code" "$out" || return 1
    if [[ "$(cat "$list")" == "$previous" ]]; then
      echo "run_all.sh: shared results made no progress for $list" >&2
      return 1
    fi
  done
}
export -f group
work() { if [[ "$1" == @* ]]; then group "${1#@}"; else one "$1"; fi; }
export -f work
# FIX.385: the compile check first. A script that does not compile turned dozens of tests red at once (42 tests of the
# 2026-11-07 audit were only ever red on such a head), each with the same SCRIPT ERROR. When scripts_compile_smoke is
# among the tests to run, it runs alone before the other Godot tests; red, those are not run (each would only repeat its
# error), are left out of wanted.txt and the count, and the run reports the compile errors and nothing else of Godot's.
# The Python modules do not compile GDScript and run as asked.
not_compiled=0
if printf '%s\n' "${names[@]}" | grep -qx scripts_compile_smoke && (( ${#names[@]} > 1 )); then
  one scripts_compile_smoke
  left=()
  for name in "${names[@]}"; do [[ "$name" == scripts_compile_smoke ]] || left+=("$name"); done
  names=("${left[@]}")
  # Red only: a compile check that got no slot (NOSLOT, code 75) says nothing of the scripts, and the others run.
  if awk '$1 == "scripts_compile_smoke" && $2 != 0 && $4 != "NOSLOT" { bad = 1 } END { exit !bad }' "$out/results.txt"; then
    not_compiled=${#names[@]}
    printf '%s\n' "${names[@]}" > "$out/not-compiled.txt"
    awk 'FILENAME == ARGV[1] { skip[$1] = 1; next } !($1 in skip)' "$out/not-compiled.txt" "$out/wanted.txt" > "$out/wanted.txt.new"
    mv "$out/wanted.txt.new" "$out/wanted.txt"
    total=$(( total - not_compiled ))
    names=()
    echo "run_all.sh: the scripts do not compile (scripts_compile_smoke); $not_compiled other Godot test(s) not run (listed in $out/not-compiled.txt)" >&2
  fi
fi
together=() alone=() pooled=() pooled_map=() idle=()
for name in "${names[@]}"; do
  if idle_of "$name"; then idle+=("$name")
  elif serial_of "$name"; then alone+=("$name")
  elif (( shared && ! cold )) && [[ "$name" != *@* ]] && shared_of "$name"; then
    if [[ "$(tier_of "$name")" == map ]]; then pooled_map+=("$name"); else pooled+=("$name"); fi
  else together+=("$name"); fi
done
# Those --first names, in its order, then the rest longest first.
in_order() {
  { tr ',' '\n' <<< "$first" | grep . | grep -x -F -f <(printf '%s\n' "$@"); by_length "$@"; } | awk '!seen[$0]++'
}
lists=()
pack() {
  local prefix="$1" count="$2" name
  shift 2
  for name in $(in_order "$@"); do
    awk -v n="$name" '$1 == n { s = $2 } END { print (s == "" ? 5 : s), n }' "$durations" 2>/dev/null || echo "5 $name"
  done | awk -v k="$count" -v out="$out" -v prefix="$prefix" '{ best = 0; for (i = 1; i < k; i++) if (load[i] < load[best]) best = i
    load[best] += ($1 < 1 ? 1 : $1); print $2 > (out "/" prefix best ".txt") }'
  for (( i = 0; i < count; i++ )); do [[ -s "$out/$prefix$i.txt" ]] && lists+=("@$out/$prefix$i.txt"); done
}
slots="$(tools/godot_slot.sh --limit 2>/dev/null)"
[[ "$slots" =~ ^[0-9]+$ ]] || slots=2
if (( ${#pooled[@]} > 1 )); then
  count="${SHARED_GROUPS:-$(( slots > 2 ? slots - 1 : 1 ))}"
  (( count > ${#pooled[@]} )) && count=${#pooled[@]}
  pack shared- "$count" "${pooled[@]}"
else
  together+=("${pooled[@]}")
fi
if (( ${#pooled_map[@]} > 1 )); then
  count="${MAP_GROUPS:-$(( slots > 2 ? slots - 1 : 1 ))}"
  (( count > ${#pooled_map[@]} )) && count=${#pooled_map[@]}
  pack shared-map- "$count" "${pooled_map[@]}"
  for list in "$out"/shared-map-*.txt; do
    [[ -s "$list" ]] || continue
    { while read -r name; do world_readonly_of "$name" && echo "$name"; done < "$list"
      while read -r name; do world_readonly_of "$name" || echo "$name"; done < "$list"; } > "$list.ordered"
    mv "$list.ordered" "$list"
  done
else
  together+=("${pooled_map[@]}")
fi
python_pid=""
if (( python )); then
  # Beside the Godots: it needs no slot. tools/py_tests.sh, the one Python runner (the gate's too): one process per
  # module, PYTHON_JOBS (machine.conf) at a time, the slowest of the last run first, each with its own timeout.
  ( started=$(date +%s)
    selected=()
    for path in tests/test_*.py; do
      module="$(basename "$path")"
      if (( ${#pymodules[@]} )); then [[ " ${pymodules[*]} " == *" $module "* ]] || continue
      else grep -qx "$module" <(grep -v '^#' tests/python_on_demand.txt 2>/dev/null) && continue; fi
      selected+=("$module")
    done
    mkdir -p "$out/python"
    tools/py_tests.sh "$out/python" "${selected[@]}" > "$out/python/runner.log" 2>&1; code=$?
    cp "$out/python/python.log" "$out/python_unittests.log" 2>/dev/null
    cat "$out/python/runner.log" >> "$out/python_unittests.log" 2>/dev/null
    echo "python_unittests $code $(( $(date +%s) - started ))s" >> "$out/results.txt" ) &
  python_pid=$!
fi
schedule_bad=0
# The serial tests first, with nothing beside them (they were the tail of the run, after the pool; the pool's own time no longer
# decides when they can start).
if (( ${#alone[@]} != 0 )); then
  by_length "${alone[@]}" | xargs -P 1 -I{} bash -c 'one {}' || schedule_bad=1
fi
if (( ${#together[@]} + ${#lists[@]} != 0 )); then
  { printf '%s\n' "${lists[@]}"; (( ${#together[@]} == 0 )) || in_order "${together[@]}"; } \
    | xargs -P "$jobs" -I{} bash -c 'work {}' || schedule_bad=1
fi
if (( ${#idle[@]} != 0 )); then
  by_length "${idle[@]}" | xargs -P 1 -I{} bash -c 'idle_wait {}; one {}' || schedule_bad=1
fi
[[ -z "$python_pid" ]] || wait "$python_pid" || schedule_bad=1
# A successful exit is evidence only when every requested test has exactly one well-formed verdict.
# Check before updating durations or storing any passes: a broken worker/splitter must not bless a partial run.
incomplete=$schedule_bad
awk 'FILENAME == ARGV[1] { wanted[$1] = 1; next }
  NF {
    if (!($1 in wanted)) { print "run_all.sh: unexpected result for " $1; bad = 1 }
    if (++seen[$1] > 1) { print "run_all.sh: duplicate result for " $1; bad = 1 }
    if (NF < 3 || $2 !~ /^[0-9]+$/ || $3 !~ /^[0-9]+([.][0-9]+)?s$/) {
      print "run_all.sh: malformed result: " $0; bad = 1
    }
  }
  END {
    for (name in wanted) if (!(name in seen)) { print "run_all.sh: missing result for " name; bad = 1 }
    exit bad
  }' "$out/wanted.txt" "$out/results.txt" > "$out/completeness.txt" || incomplete=1
if (( incomplete )); then
  (( schedule_bad == 0 )) || echo "run_all.sh: scheduling or worker failed" >> "$out/completeness.txt"
  echo "run_all.sh: INCOMPLETE results; no passes from this run will be cached" >&2
  cat "$out/completeness.txt" >&2
fi
# The times of this run replace the old ones (a test not run, or one that got no slot, keeps its time): the test's
# own seconds, never the wait for its slot.
if (( ! incomplete && ! cold && ! record )) && [[ -n "$(git rev-parse --git-common-dir 2>/dev/null)" ]]; then
  { awk '$4 != "NOSLOT" && $4 != "CACHED" { sub(/s$/, "", $3); print $1, $3 }' "$out/results.txt"
    if [[ -f "$durations" ]]; then cat "$durations"; fi
  } | awk '!seen[$1]++' > "$durations.new.$$"
  mv "$durations.new.$$" "$durations"
fi
failed=$(awk '$2 != 0 && $4 != "NOSLOT"' "$out/results.txt")
noslot=$(awk '$4 == "NOSLOT"' "$out/results.txt")
passed=$(awk '$2 == 0' "$out/results.txt" | wc -l)
# The passes are stored for the next run, whoever makes it.
if (( ! incomplete )) && [[ -f "$out/cache-keys.txt" ]]; then
  seal=()
  (( record )) && seal=("--seal-from=$deps_dir")
  python3 tools/test_cache.py store "--map=$map" "--keys=$out/cache-keys.txt" "--results=$out/results.txt" "${seal[@]}" 2>> "$out/cache.log" \
    || echo "run_all.sh: the results could not be stored in the cache ($out/cache.log)" >&2
fi
waited=$(awk '{ s += $2 } END { print s + 0 }' "$out/waits.txt")
wall=$(( $(date +%s) - run_began ))
summary_line="$passed of $total passed in $wall s ($cached of them CACHED, not run; waited for slots: $waited s, summed over the tests); logs in $out"
echo "$summary_line"
# summary.json beside results.txt: the same, as fields (tools/gate_json.py; tools/quick_gate.sh reads them).
python3 tools/gate_json.py summary "$out" --total="$total" --cached="$cached" --wall="$wall" --waited="$waited" \
  --incomplete="$incomplete" "--line=$summary_line" 2>> "$out/cache.log" || true
common="$(git rev-parse --git-common-dir 2>/dev/null)"
if [[ -n "$common" ]]; then
  tree=clean
  [[ -z "$(git status --porcelain --untracked-files=no 2>/dev/null | head -n 1)" ]] || tree=dirty
  printf '%(%Y-%m-%dT%H:%M:%S)T wt=%s sha=%s tree=%s tier=%s jobs=%s wall=%s waited=%s passed=%s cached=%s failed=%s noslot=%s incomplete=%s tests=%s\n' \
    "$run_began" "$PWD" "$(git rev-parse --short HEAD 2>/dev/null || echo -)" "$tree" "${tier:--}" "$jobs" "$wall" "$waited" \
    "$passed" "$cached" "$(grep -c . <<< "$failed")" "$(grep -c . <<< "$noslot")" "$incomplete" "$(IFS=,; echo "${wanted[*]}")" >> "$common/test-runs.log"
fi
not_cold=0
if (( cold )); then
  python3 tools/cold_report.py "$out" || not_cold=1
fi
if [[ -n "$noslot" ]]; then
  echo "No slot within ${GODOT_SLOT_WAIT:-7200} s, or STARVED before the engine started (not run; not failures):"
  echo "$noslot"
fi
(( incomplete == 0 )) || exit 1
(( not_compiled == 0 )) || echo "Not run: $not_compiled Godot test(s), the scripts do not compile (scripts_compile_smoke below)"
if [[ -n "$failed" ]]; then
  echo "Failed:"
  echo "$failed"
  # Up to 8 error lines of each failed test's log (as tools/quick_gate.sh shows them), so no one greps the logs.
  while read -r name _; do
    [[ -f "$out/$name.log" ]] || continue
    grep -E '^(ERROR|SCRIPT ERROR|test_support: FAIL|FAILED CHECK|  at:)' "$out/$name.log" | head -n 8 | sed "s/^/  $name: /"
  done <<< "$failed"
  exit 1
fi
[[ -z "$noslot" ]] || exit 75
exit "$not_cold"
