#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")/.."
source ./map.conf
source tools/machine.sh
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
    test_*.py) python=1; pymodules+=("$argument") ;;
    height_checks) names+=(height_invariants_smoke ways_ends_smoke) ;;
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
tier_of() { awk -v n="$1" '$1 == n { t = $2 } END { print (t == "" ? "map" : t) }' tests/tiers.txt; }
export -f tier_of
export TEST_ROOM_BUDGET_GB="${TEST_ROOM_BUDGET_GB:-2}"
export MALLOC_MMAP_THRESHOLD_="${MALLOC_MMAP_THRESHOLD_:-131072}"
export MAP_RSS_CAP_MB="${MAP_RSS_CAP_MB:-9000}"
export MAP_GROUP_SECONDS="${MAP_GROUP_SECONDS:-$(( 870 - ${TEST_TIMEOUT:-600} > 60 ? 870 - ${TEST_TIMEOUT:-600} : 60 ))}"
declare -A tiers=() options=() drawn=()
variants=()
while read -r name of words; do
  [[ -n "$name" && "$name" != \#* ]] || continue
  tiers[$name]="$of"
  options[$name]="${words%%--*}"
  if [[ "$name" == *@* ]]; then
    variants+=("$name")
    [[ "$of" == capture ]] && drawn[${name%%@*}]=1
  fi
done < tests/tiers.txt
if (( ${#names[@]} == 0 && ! python )); then
  for path in tests/*_smoke.gd; do
    name="${path##*/}"; name="${name%.gd}"
    of="${tiers[$name]:-map}"
    if [[ -z "$tier" || "$tier" == all ]]; then
      [[ "$of" == fast || "$of" == map ]] && names+=("$name")
    elif [[ "$of" == "$tier" && ( "$tier" != capture || -z "${drawn[$name]:-}" ) ]]; then
      names+=("$name")
    fi
  done
  [[ -z "$tier" || "$tier" == all || "$tier" == fast ]] && python=1
  for name in "${variants[@]}"; do
    [[ "${tiers[$name]}" == "$tier" ]] && names+=("$name")
  done
fi
for module in "${pymodules[@]}"; do
  if [[ ! "$module" =~ ^test_[A-Za-z0-9_]+\.py$ || ! -f "tests/$module" ]]; then
    echo "run_all.sh: no test module $module" >&2; exit 5
  fi
done
for name in "${names[@]}"; do
  if [[ ! "$name" =~ ^[a-zA-Z0-9_]+(@[a-zA-Z0-9_-]+)?$ || ! -f "tests/${name%%@*}.gd" ]]; then
    echo "run_all.sh: no test named $name" >&2; exit 5
  fi
  if [[ "$name" == *@* ]] && ! awk -v n="$name" '$1 == n { found = 1 } END { exit !found }' tests/tiers.txt; then
    echo "run_all.sh: no variant named $name" >&2; exit 5
  fi
done
mkdir -p "$out" || exit 1
exec {out_lock}> "$out/run.lock" || exit 1
flock -n "$out_lock" || { echo "run_all.sh: another run is writing its results to $out; name another --out" >&2; exit 5; }
run_record started --kind=tests
ready_or_stop "$out/ready.txt" run_all.sh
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
total=$(( ${#names[@]} + python ))
wanted=("${names[@]}")
(( python )) && wanted+=(python_unittests)
printf '%s\n' "${wanted[@]}" | awk 'NF' > "$out/wanted.txt"
(( cold || ${#pymodules[@]} )) && cache=-1
[[ -n "${MUME_WORLD_FINE:-}" || -n "${INDEMMA_HEIGHTS:-}" ]] && cache=-1
(( record && cache == 1 )) && cache=0
within=()
if [[ "${TEST_RECORD:-0}" == 1 ]] && (( cache == 1 )); then
  within=(--within=86400)
  if command -v strace > /dev/null; then
    record=2 deps_dir="$out/deps"
  else
    echo "run_all.sh: no strace here, so nothing says what a test reads: a Godot pass is held only on the identical tree, and Python modules run again"
  fi
fi
(( record )) && mkdir -p "$deps_dir"
: > "$out/traced.txt"
export map out cold cold_root record deps_dir
cached=0
if (( cache >= 0 )) && python3 tools/test_cache.py lookup "--map=$map" "${within[@]}" "--keys-out=$out/cache-keys.txt" "${wanted[@]}" > "$out/cache-hits.txt" 2> "$out/cache.log"; then
  if (( cache == 1 )) && [[ -s "$out/cache-hits.txt" ]]; then
    awk '{ print $1, "0 0s CACHED" }' "$out/cache-hits.txt" >> "$out/results.txt"
    cached=$(grep -c . "$out/cache-hits.txt")
    declare -A hits=()
    while read -r name _; do hits[$name]=1; done < "$out/cache-hits.txt"
    left=()
    for name in "${names[@]}"; do
      [[ -n "${hits[$name]:-}" ]] || left+=("$name")
    done
    names=("${left[@]}")
  fi
else
  (( cache < 0 )) || echo "run_all.sh: the result cache could not be read ($out/cache.log); running everything" >&2
  rm -f "$out/cache-keys.txt"
fi
declare -A traced=()
if (( record == 2 )) && [[ -f "$out/cache-keys.txt" ]]; then
  awk '$3 != "-" { print $1 }' "$out/cache-keys.txt" > "$out/traced.txt"
  while read -r name; do traced[$name]=1; done < "$out/traced.txt"
fi
export TEST_TIMEOUT="${TEST_TIMEOUT:-600}"
timeout_of() {
  local seconds
  seconds="$(awk -v n="$1" '$1 == n { for (i = 3; i <= NF; i++) if ($i ~ /^timeout=[0-9]+$/) { sub(/^timeout=/, "", $i); print $i } }' tests/tiers.txt | tail -n 1)"
  echo "${seconds:-$TEST_TIMEOUT}"
}
export -f timeout_of
refused_import() { (( $1 == 75 )) && grep -q '^run\.sh: NO SLOT for the import' "$2"; }
export -f refused_import
one() {
  local started=$(date +%s) code word past=0 display=291 pass at log limit asked waited=0 noslot=0
  limit="$(timeout_of "$1")"
  local launch=() engine=(--headless) extra=() passes=(run) data=()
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
  local trace=() budget=() retried="" skipped=0
  [[ "$(tier_of "$1")" == map ]] && budget=("INDEMMA_ROOM_BUDGET_GB=${INDEMMA_ROOM_BUDGET_GB:-$TEST_ROOM_BUDGET_GB}")
  if (( record == 1 )) || grep -qxF -- "$1" "$out/traced.txt"; then
    trace=("INDEMMA_ENGINE_WRAP=strace -f --seccomp-bpf -q -y --kill-on-exit -e trace=%file,fchdir,connect,sendto -e signal=none -o $out/$1.strace")
  fi
  if (( cold )); then
    passes=(cold warm)
    data=("XDG_DATA_HOME=$cold_root/$1" "INDEMMA_TEST_DATA=$cold_root/$1")
    mkdir -p "$cold_root/$1"
  fi
  for pass in "${passes[@]}"; do
    at=$(date +%s.%N)
    log="$out/$1.log"
    [[ "$pass" == warm ]] && log="$out/$1.warm.log"
    while true; do
      asked=$(date +%s.%N)
      python3 tools/lib/log_guard.py "$log" -- env GODOT_SLOT_TIMEOUT=0 tools/godot_slot.sh bash -c 'date +%s.%N > "$0"; exec "$@"' "$out/$1.started" \
        "${launch[@]}" env -u WAYLAND_DISPLAY INDEMMA_TIMEOUT="$limit" "${data[@]}" "${trace[@]}" "${budget[@]}" ./run.sh "${engine[@]}" --script "tests/${1%%@*}.gd" -- "--map=$map" "${extra[@]}"
      code=$?
      (( record == 2 && ${#trace[@]} )) || break
      case "$code" in 0|75|129|130|143) break ;; esac
      mv "$log" "$out/$1.traced.log" 2> /dev/null
      rm -f "$out/$1.strace" "$out/$1.started"
      retried=$code
      trace=()
    done
    grep -q "^test_support: SKIPPED " "$log" && skipped=1
    if [[ -f "$out/$1.started" ]]; then
      at=$(cat "$out/$1.started")
      rm -f "$out/$1.started"
    elif (( code == 75 )); then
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
  refused_import "$code" "$log" && noslot=1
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
  if (( skipped && code == 0 )); then
    mark=" SKIPPED"
  elif [[ -n "$retried" ]] && (( code == 0 )); then
    mark+=" TRACED-RED=$retried"
    echo "run_all.sh: NOTE: $1 failed under strace (exit $retried) and passed without it; the pass is not held ($out/$1.traced.log)" >> "$out/notes.txt"
  fi
  counts="$(cat "$out/$1.log" "$out/$1.warm.log" 2> /dev/null | awk '
    /ObjectDB instances? (were|was) leaked/ { for (i = 1; i < NF; i++) if ($(i + 1) == "ObjectDB") o = ($i > o ? $i : o) }
    /resources? still in use at exit/ { for (i = 1; i < NF; i++) if ($(i + 1) ~ /^resources?$/) r = ($i > r ? $i : r) }
    /RIDs? (allocations )?(of type .*)?(were|was) leaked/ { for (i = 1; i < NF; i++) if ($(i + 1) ~ /^RIDs?$/) d += $i }
    /BUG, indexing did not unpair geometries from light/ { u++ }
    END { printf "%d %d %d %d", o, r, d, u }')"
  objects="${counts%% *}"
  unpaired="${counts##* }"
  echo "$1 $counts" >> "$out/leaks.txt"
  limit="$(awk -v n="$1" -v t="${1%%@*}" '$1 == n { own = $2 } $1 == t { base = $2 }
    END { print (own != "" ? own : (base != "" ? base : 50)) }' tests/leaks.txt)"
  if (( code == 0 && objects > limit )); then
    code=1
    mark=" LEAK $objects>$limit"
  fi
  if (( code == 0 && unpaired > 0 )); then
    code=1
    mark=" UNPAIR $unpaired"
  fi
  echo "$1 $code $(( $(date +%s) - started ))s$mark wait=${waited}s" >> "$out/results.txt"
}
export -f one
declare -A seconds_by_name=()
if [[ -f "$durations" ]]; then
  while read -r name seconds; do
    [[ -z "$name" ]] || seconds_by_name[$name]="$seconds"
  done < "$durations"
fi
by_length() {
  local name
  for name in "$@"; do
    echo "${seconds_by_name[$name]:-100000} $name"
  done | sort -k1,1nr | awk '{ print $2 }'
}
world_readonly_of() { [[ "$(sed -n '2p' "tests/$1.gd" 2>/dev/null)" == "# world: readonly" ]]; }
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
group() {
  local list="$1" log code=0 asked at name tag previous refused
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
    refused=0
    if [[ -f "$list.started" ]]; then
      at=$(cat "$list.started")
      rm -f "$list.started"
      refused_import "$code" "$log" && refused=1
    elif (( code == 75 )); then
      refused=1
    fi
    echo "$tag $(awk -v a="$asked" -v b="$at" 'BEGIN { printf "%d", b - a + 0.5 }')" >> "$out/waits.txt"
    if (( refused )); then
      while read -r name; do
        [[ -z "$name" ]] || echo "$name 75 0s NOSLOT" >> "$out/results.txt"
      done < "$list"
      : > "$list"
      break
    fi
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
not_compiled=0
if grep -qx scripts_compile_smoke <(printf '%s\n' "${names[@]}") && (( ${#names[@]} > 1 )); then
  one scripts_compile_smoke
  left=()
  for name in "${names[@]}"; do [[ "$name" == scripts_compile_smoke ]] || left+=("$name"); done
  names=("${left[@]}")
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
  words=" ${options[$name]:-} "
  of="${tiers[$name]:-map}"
  if [[ "$words" == *" idle "* ]]; then idle+=("$name")
  elif [[ "$words" == *" serial "* || "$of" == capture ]]; then alone+=("$name")
  elif (( shared && ! cold )) && [[ -z "${traced[$name]:-}" && "$name" != *@* && "$words" != *" own "* && -n "${tiers[$name]:-}" &&
      ( "$of" == fast || ( "$of" == map && -z "${options[$name]}" ) ) ]]; then
    if [[ "$of" == map ]]; then pooled_map+=("$name"); else pooled+=("$name"); fi
  else together+=("$name"); fi
done
in_order() {
  { tr ',' '\n' <<< "$first" | grep . | grep -x -F -f <(printf '%s\n' "$@"); by_length "$@"; } | awk '!seen[$0]++'
}
lists=()
pack() {
  local prefix="$1" count="$2" name
  shift 2
  for name in $(in_order "$@"); do
    echo "${seconds_by_name[$name]:-5} $name"
  done | awk -v k="$count" -v out="$out" -v prefix="$prefix" '{ best = 0; for (i = 1; i < k; i++) if (load[i] < load[best]) best = i
    load[best] += ($1 < 1 ? 1 : $1); print $2 > (out "/" prefix best ".txt") }'
  for (( i = 0; i < count; i++ )); do [[ -s "$out/$prefix$i.txt" ]] && lists+=("@$out/$prefix$i.txt"); done
}
slots="$(tools/godot_slot.sh --limit 2>/dev/null)"
[[ "$slots" =~ ^[0-9]+$ ]] || slots=2
default_groups=$(( slots > 2 ? slots - 1 : 1 ))
(( default_groups > jobs )) && default_groups=$jobs
if (( ${#pooled[@]} > 1 )); then
  count="${SHARED_GROUPS:-$default_groups}"
  (( count > ${#pooled[@]} )) && count=${#pooled[@]}
  pack shared- "$count" "${pooled[@]}"
else
  together+=("${pooled[@]}")
fi
pooled_world=() pooled_rest=()
for name in "${pooled_map[@]}"; do
  if world_readonly_of "$name"; then pooled_world+=("$name"); else pooled_rest+=("$name"); fi
done
if (( ${#pooled_world[@]} > 1 )); then
  in_order "${pooled_world[@]}" > "$out/shared-map-world.txt"
  lists+=("@$out/shared-map-world.txt")
else
  pooled_rest+=("${pooled_world[@]}")
fi
if (( ${#pooled_rest[@]} > 1 )); then
  count="${MAP_GROUPS:-$default_groups}"
  (( count > ${#pooled_rest[@]} )) && count=${#pooled_rest[@]}
  pack shared-map- "$count" "${pooled_rest[@]}"
else
  together+=("${pooled_rest[@]}")
fi
python_pid=""
if (( python )); then
  ( started=$(date +%s)
    selected=("${pymodules[@]}")
    if (( ! ${#selected[@]} )); then
      for path in tests/test_*.py; do selected+=("${path##*/}"); done
    fi
    (( cache == 1 )) || export PY_TEST_REUSE=0
    mkdir -p "$out/python"
    tools/py_tests.sh "$out/python" "${selected[@]}" > "$out/python/runner.log" 2>&1; code=$?
    cp "$out/python/python.log" "$out/python_unittests.log" 2>/dev/null
    cat "$out/python/runner.log" >> "$out/python_unittests.log" 2>/dev/null
    mark=""
    (( code != 75 )) || mark=" NOSLOT"
    if (( code == 0 )) && [[ -s "$out/python/skipped.txt" ]] && ! grep -vxF -f "$out/python/skipped.txt" <(printf '%s\n' "${selected[@]}") > /dev/null; then
      mark=" SKIPPED"
    fi
    echo "python_unittests $code $(( $(date +%s) - started ))s$mark" >> "$out/results.txt" ) &
  python_pid=$!
fi
schedule_bad=0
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
if (( ! incomplete && ! cold && record != 1 )) && [[ -n "$(git rev-parse --git-common-dir 2>/dev/null)" ]]; then
  { awk -v subset="${#pymodules[@]}" 'FILENAME == ARGV[1] { slow[$1] = 1; next } ($1 in slow) { next } subset && $1 == "python_unittests" { next } $4 != "NOSLOT" && $4 != "CACHED" { sub(/s$/, "", $3); print $1, $3 }' "$out/traced.txt" "$out/results.txt"
    if [[ -f "$durations" ]]; then cat "$durations"; fi
  } | awk '!seen[$1]++' > "$durations.new.$$"
  mv "$durations.new.$$" "$durations"
fi
failed=$(awk '$2 != 0 && $4 != "NOSLOT"' "$out/results.txt")
noslot=$(awk '$4 == "NOSLOT"' "$out/results.txt")
skipped=$(awk '$4 == "SKIPPED"' "$out/results.txt" | wc -l)
passed=$(awk '$2 == 0 && $4 != "SKIPPED"' "$out/results.txt" | wc -l)
if (( ! incomplete )) && [[ -f "$out/cache-keys.txt" ]]; then
  seal=()
  (( record )) && seal=("--seal-from=$deps_dir")
  python3 tools/test_cache.py store "--map=$map" "--keys=$out/cache-keys.txt" "--results=$out/results.txt" "${seal[@]}" 2>> "$out/cache.log" \
    || echo "run_all.sh: the results could not be stored in the cache ($out/cache.log)" >&2
fi
if [[ -s "$out/cache-hits.txt" ]] && (( cache == 1 )); then awk '{ print $1, "held from " substr($3, 12, 5) }' "$out/cache-hits.txt"; fi > "$out/parts.txt"
awk '$4 != "CACHED" && $1 != "python_unittests" { print $1, "asked" ($4 == "NOSLOT" ? " (no slot)" : $4 == "SKIPPED" ? " (skipped)" : "") }' "$out/results.txt" >> "$out/parts.txt"
[[ ! -f "$out/not-compiled.txt" ]] || awk '{ print $1, "not run (the scripts do not compile)" }' "$out/not-compiled.txt" >> "$out/parts.txt"
sort "$out/parts.txt" | sed 's/^/part: /'
[[ ! -f "$out/notes.txt" ]] || cat "$out/notes.txt"
waited=$(awk '{ s += $2 } END { print s + 0 }' "$out/waits.txt")
wall=$(( $(date +%s) - run_began ))
summary_line="$passed of $total passed in $wall s ($cached of them CACHED, not run; $skipped skipped; waited for slots: $waited s, summed over the tests); logs in $out"
echo "$summary_line"
python3 tools/gate_json.py summary "$out" --total="$total" --cached="$cached" --wall="$wall" --waited="$waited" \
  --incomplete="$incomplete" "--line=$summary_line" 2>> "$out/cache.log" || true
common="$(git rev-parse --git-common-dir 2>/dev/null)"
if [[ -n "$common" ]]; then
  tree=clean
  [[ -z "$(git status --porcelain --untracked-files=no 2>/dev/null | head -n 1)" ]] || tree=dirty
  printf '%(%Y-%m-%dT%H:%M:%S)T wt=%s sha=%s tree=%s tier=%s jobs=%s wall=%s waited=%s passed=%s cached=%s skipped=%s failed=%s noslot=%s incomplete=%s tests=%s\n' \
    "$run_began" "$PWD" "$(git rev-parse --short HEAD 2>/dev/null || echo -)" "$tree" "${tier:--}" "$jobs" "$wall" "$waited" \
    "$passed" "$cached" "$skipped" "$(grep -c . <<< "$failed")" "$(grep -c . <<< "$noslot")" "$incomplete" "$(IFS=,; echo "${wanted[*]}")" >> "$common/test-runs.log"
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
  while read -r name _; do
    [[ -f "$out/$name.log" ]] || continue
    grep -E '^(ERROR|SCRIPT ERROR|test_support: FAIL|FAILED CHECK|FAILED:|  at:)' "$out/$name.log" | head -n 8 | sed "s/^/  $name: /"
  done <<< "$failed"
  exit 1
fi
[[ -z "$noslot" ]] || exit 75
exit "$not_cold"
