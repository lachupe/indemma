#!/usr/bin/env bash
# The iGPU reruns of TODO P.8, for the ThinkPad T14 (Intel Arrow Lake-U). Round 1 (2026-09-30/10-01,
# archive: perf/igpu-2026-09-30.md (git tag docs-archive-2026-10-21) "Reruns (2026-10-01)"): Forward+'s GPU time went from 33 ms (b76cf65) to 55 (balanced)
# / 44 (performance) at d5b5b24, and stubbing the colour conversions made it slower. Round 2 (--round=2, the
# default set): bisect b76cf65..d5b5b24, and on 10d794d switch its suspects off one at a time. Round 3 (--round=3):
# on 10d794d, revert one group of its shader edits at a time to b76cf65's files, and main with a cheaper floor hash. Everything runs off screen in
# tools/headless_gpu_run.sh's headless compositor, at NICE, with scratch caches.
#
#   tools/igpu_rerun.sh [--map=$(tools/store_paths.py map)] [--out=<storage>/perf/igpu-rerun-<date>] [--runs=3]
#       [--variants=list] [--profile=balanced|performance|power-saver|keep] [--toggle-base=10d794d] [--hud]
#       [--expect=Intel] [--gpu-args="--gpu=auto"] [--min-draws=200] [--round=2|3|4] [--probe-ref=bdfa13a]
#
# Variants, each in a detached worktree under .claude/worktrees/igpu-rerun-<variant> (made here, removed at the end):
#   p1          b76cf65, Forward+ plumbing only (33 ms)
#   c350        10d794d, the colours and the sun (P2/P3): colour_space.gdshaderinc, sun gain 2.3, floors in one pass
#   c393        2e1ed3e, the fire's glow, smoke and sparks
#   p3          d5b5b24, the floor grain's hash (55 ms balanced)
#   main        origin/main
#   main-stub   origin/main with srgb_in()/to_output() returning c (round 1; not in the default set)
#   On --toggle-base (10d794d, as the doc proposes), one change each (a patch applied in the variant's worktree):
#   t-gain1     RenderPath.sun_gain() returns 1 (the sun as on P1)
#   t-noglow    the fires' additive halos hidden (fire_view.gd add_glow(); the Environment has no glow at all)
#   t-split     the land's sun split into its own pass on Forward+ too (flat_light()'s "split" without srgb_output())
#   t-nofog     environment.fog_enabled = false
#   t-noshadow  the sun's shadow off (sun.shadow_enabled = false)
# Default (--round=2): p1,c350,c393,p3,main,t-gain1,t-noglow,t-split,t-nofog,t-noshadow (70-80 minutes at --runs=3).
#   Round 3: on 10d794d, one group of files each checked out at b76cf65 (`git checkout b76cf65 -- <files>`), the
#   groups being b76cf65..10d794d's shader edits (no .gd of world_terrain/world_surface changed in that range):
#   r-terrain   terrain.gdshader (the rooms' floors)
#   r-world     world_terrain.gdshader, world_surface.gdshaderinc (the land round the rooms)
#   r-palette   palette.gdshader, palette.gdshaderinc, palette_both/_canopy/_fade.gdshader (colour_space.gdshaderinc
#               is new in 10d794d and every other group includes it, so it stays)
#   r-sky       sky.gdshader, horizon.gdshader, horizon_relief.gdshader
#   r-water     water_surface.gdshader
#   r-fx        eyes.gdshader, fire.gdshader, spirit.gdshader
#   tf-<commit>   main with src/world/shaders/terrain.gdshader as it was at <commit> (round 4: the bisect of the
#                 floor shader's edits since e89a09f; round 3 found main's floor shader +30 ms on the iGPU)
#   ts-<commit>   main with every file under src/world/shaders/ that differs between main and <commit> as it is at
#                 <commit> (added and changed files checked out, files <commit> lacks removed): a shader change
#                 that spans several files and includes, e.g. the cliffs' terrain.gdshader + edge_wander.gdshaderinc
#                 + world_terrain.gdshader (round 7). <commit> must be on origin; the GDScript stays main's.
#   br-<commit>   the whole tree at <commit>, GDScript included, with main's perf_probe.gd: a change that needs
#                 its code as well as its shaders, e.g. the cliff variant that MapTerrain picks for cliff rooms only
#                 (round 7b, c9064e29). <commit> must be on origin.
#   main-oldhash  main with terrain.gdshader as it was before the cheaper floor-grain hash landed (88994e6; the file
#               at e89a09f): the A/B for the hash on one tree. `hash` is kept as an alias of main
#   A reverted group whose shaders then call a function no longer defined in them (or their includes) fails before
#   the import, listed under FAILURES. --round=3: c350,r-terrain,r-world,r-palette,r-sky,r-water,r-fx,main,main-oldhash
#   (about 30-40 minutes at --runs=3; round 2 took 36 for 10 variants). Every run also fails on a "SHADER ERROR" in its godot.log.
#
# Each variant: `git worktree add`, tools/worktree_setup.sh, then `godot --headless --import` in it, so its class
# cache is its own (round 1's main runs failed on the shared checkout's stale cache); a class_name the cache still
# lacks fails the variant. Then main's tools/perf_probe.gd (copied in) at 1920x1080, Bree 117089, --steps=0, --runs
# times on one cache (run 1 is the cold one and is not counted). A run fails when headless_gpu_run.sh does or when
# render_start_draws_median < --min-draws (an empty scene: a script that did not parse). --profile sets the power
# profile with powerprofilesctl for the whole set and restores the old one at the end. OUT/summary.txt has the table.
set -uo pipefail
cd "$(dirname "$0")/.."
source tools/machine.sh   # the machine's settings: NICE, SCRATCH (TMPDIR), GATE_JOBS (tools/machine.sh)
repo="$PWD"
common="$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null || echo "$repo/.git")"
map="${MUME_MAP:-$(dirname "$(dirname "$common")")/adra.xml}"
out="$(dirname "$(dirname "$common")")/storage/perf/igpu-rerun-$(date +%F-%H%M)"
runs=3 hud=0 profile=balanced toggle_base=10d794d expect=Intel gpu_args="" min_draws=200
variants="" round=2 probe_ref=bdfa13a
godot="$(engine_path)"
for a in "$@"; do
  case "$a" in
    --map=*) map="${a#*=}" ;; --out=*) out="${a#*=}" ;; --runs=*) runs="${a#*=}" ;;
    --variants=*) variants="${a#*=}" ;; --hud) hud=1 ;; --no-hud) hud=0 ;; --profile=*) profile="${a#*=}" ;;
    --toggle-base=*) toggle_base="${a#*=}" ;; --expect=*) expect="${a#*=}" ;; --gpu-args=*) gpu_args="${a#*=}" ;;
    --min-draws=*) min_draws="${a#*=}" ;; --round=*) round="${a#*=}" ;; --probe-ref=*) probe_ref="${a#*=}" ;;
    *) echo "igpu_rerun: unknown option $a" >&2; exit 2 ;;
  esac
done
[[ -f "$map/map.txt" ]] || { echo "igpu_rerun: no map at '$map' (pass --map=)" >&2; exit 2; }
[[ -x "$godot" ]] || { echo "igpu_rerun: no Godot at $godot (set GODOT=)" >&2; exit 2; }
case "$round" in
  2) : "${variants:=p1,c350,c393,p3,main,t-gain1,t-noglow,t-split,t-nofog,t-noshadow}" ;;
  3) : "${variants:=c350,r-terrain,r-world,r-palette,r-sky,r-water,r-fx,main,main-oldhash}" ;;
  4) : "${variants:=main,tf-e89a09f,tf-e62d2265,tf-5210fcf7,tf-8e05a326,tf-a430ae33,tf-e608b3a4}" ;;
  *) echo "igpu_rerun: --round is 2 or 3" >&2; exit 2 ;;
esac
declare -A commit=([p1]=b76cf65 [c350]=10d794d [c393]=2e1ed3e [p3]=d5b5b24 [main]=origin/main [main-stub]=origin/main [main-oldhash]=origin/main [hash]=origin/main)
# main-oldhash: the floor shader from before the cheaper hash (88994e6), on main.
oldhash_from=e89a09f oldhash_file=src/world/shaders/terrain.gdshader
# Round 3's groups: reverted to $revert_from on $revert_base.
revert_from=b76cf65 revert_base=10d794d sh=src/world/shaders
declare -A revert=(
  [r-terrain]="$sh/terrain.gdshader"
  [r-world]="$sh/world_terrain.gdshader $sh/world_surface.gdshaderinc"
  [r-palette]="$sh/palette.gdshader $sh/palette.gdshaderinc $sh/palette_both.gdshader $sh/palette_canopy.gdshader $sh/palette_fade.gdshader"
  [r-sky]="$sh/sky.gdshader $sh/horizon.gdshader $sh/horizon_relief.gdshader"
  [r-water]="$sh/water_surface.gdshader"
  [r-fx]="$sh/eyes.gdshader $sh/fire.gdshader $sh/spirit.gdshader"
)
IFS=, read -ra vs <<< "$variants"
for v in "${vs[@]}"; do
  case "$v" in
    t-gain1|t-noglow|t-split|t-nofog|t-noshadow) commit[$v]="$toggle_base" ;;
    r-*) [[ -n "${revert[$v]:-}" ]] || { echo "igpu_rerun: unknown variant $v" >&2; exit 2; }; commit[$v]="$revert_base" ;;
    tf-*) commit[$v]=origin/main ;;
    ts-*) commit[$v]=origin/main ;;
    br-*) commit[$v]="${v#br-}" ;;
    *) [[ -n "${commit[$v]:-}" ]] || { echo "igpu_rerun: unknown variant $v" >&2; exit 2; } ;;
  esac
done
mkdir -p "$out"
out="$(cd "$out" && pwd)"
git fetch -q origin || echo "igpu_rerun: git fetch failed, using the local origin/main" >&2
skipped=() kept=()
for v in "${vs[@]}"; do
  kept+=("$v")
done
vs=("${kept[@]}")
# The probe: main's own for the variants on main; for the variants on older commits, the probe at --probe-ref
# (default bdfa13a, round 3's own commit), since main's names classes those commits lack (RoomSeeding, OverlayIO,
# LayoutLand, GroundModel) and does not parse there (the ThinkPad, 2026-10-01 13:12).
probe_src="$out/perf_probe.gd"; git show origin/main:tools/perf_probe.gd > "$probe_src"
probe_old="$out/perf_probe_old.gd"; git show "$probe_ref":tools/perf_probe.gd > "$probe_old"
read -ra extra <<< "$gpu_args"
failures=()

# The power profile, restored at the end whatever happens.
profile_was=""
if [[ "$profile" != keep ]]; then
  if command -v powerprofilesctl >/dev/null; then
    profile_was="$(powerprofilesctl get)"
    powerprofilesctl set "$profile" || failures+=("power profile: 'powerprofilesctl set $profile' failed")
    trap '[[ -n "$profile_was" ]] && powerprofilesctl set "$profile_was"' EXIT
  else
    echo "igpu_rerun: powerprofilesctl is not installed; the profile '$profile' is not set" >&2
  fi
fi
profile_now() { command -v powerprofilesctl >/dev/null && powerprofilesctl get || echo "unknown (no powerprofilesctl)"; }
profile_start="$(profile_now)"


# One change per variant, in the variant's worktree: file, pattern, replacement, expected count.
patch_variant() {
  python3 - "$1" "$2" <<'EOF'
import re, sys
v, wt = sys.argv[1], sys.argv[2]
P = {
  "main-stub": [("src/world/shaders/colour_space.gdshaderinc", r"(vec3 srgb_in\(vec3 c\) \{)[^}]*\}", r"\1\n\treturn c;\n}", 1),
                ("src/world/shaders/colour_space.gdshaderinc", r"(vec3 to_output\(vec3 c\) \{)[^}]*\}", r"\1\n\treturn c;\n}", 1)],
  "t-gain1": [("src/render/render_path.gd", r"return 1\.0 if srgb_output\(\) else SUN_GAIN_RD", "return 1.0", 1)],
  "t-noglow": [("src/bodies/fire_view.gd", r"\n\tadd_child\(glow\)\n", "\n\tglow.visible = false\n\tadd_child(glow)\n", 1)],
  "t-split": [("src/render/map_lighting.gd", r'"split": 1\.0 if RenderPath\.srgb_output\(\) and sun\.shadow_enabled', '"split": 1.0 if sun.shadow_enabled', 1)],
  "t-nofog": [("src/render/map_lighting.gd", r"environment\.fog_enabled = true", "environment.fog_enabled = false", 2)],
  "t-noshadow": [("src/render/map_lighting.gd", r"sun\.shadow_enabled = true", "sun.shadow_enabled = false", 1)],
}
for f, pat, rep, want in P.get(v, []):
    p = wt + "/" + f
    s = open(p).read()
    s, n = re.subn(pat, rep, s)
    if n != want:
        sys.exit("patch %s: %s matched %d times, expected %d" % (v, f, n, want))
    open(p, "w").write(s)
    print("patched %s: %s (%d)" % (v, f, n))
EOF
}

# Every shader in the worktree must define (itself or through its includes) each function it calls that some shader
# of the tree or of $revert_base defines: a reverted group may call one that moved, or drop the include of one.
shader_calls_check() {
  python3 - "$1" "$revert_base" <<'EOF'
import os, re, subprocess, sys
wt, base = sys.argv[1], sys.argv[2]
d = os.path.join(wt, "src/world/shaders")
DEF = re.compile(r"^\s*(?:[iu]?vec[234]|float|u?int|bool|void|mat[234])\s+(\w+)\s*\(", re.M)
def clean(t): return re.sub(r"(?<!:)//[^\n]*|/\*.*?\*/", "", t, flags=re.S)
def expand(p, seen):
    if p in seen or not os.path.exists(p): return ""
    seen.add(p); t = clean(open(p).read())
    return re.sub(r'#include\s+"res://([^"]+)"', lambda m: expand(os.path.join(wt, m.group(1)), seen), t)
known = set()
for f in os.listdir(d):
    if f.endswith((".gdshader", ".gdshaderinc")): known |= set(DEF.findall(clean(open(os.path.join(d, f)).read())))
out = subprocess.run(["git", "-C", wt, "grep", "-h", "-E", "^\\s*[a-z0-9]+\\s+\\w+\\s*\\(", base, "--", "src/world/shaders"],
                     capture_output=True, text=True).stdout
known |= set(DEF.findall(out))
bad = []
for f in sorted(os.listdir(d)):
    if not f.endswith(".gdshader"): continue
    t = expand(os.path.join(d, f), set())
    for p in re.findall(r'#include\s+"res://([^"]+)"', open(os.path.join(d, f)).read()):
        if not os.path.exists(os.path.join(wt, p)): bad.append("%s includes the missing %s" % (f, p))
    have = set(DEF.findall(t))
    miss = sorted({c for c in re.findall(r"\b(\w+)\s*\(", t) if c in known and c not in have})
    if miss: bad.append("%s calls %s, defined nowhere it includes" % (f, ", ".join(miss)))
print("; ".join(bad))
sys.exit(1 if bad else 0)
EOF
}

make_worktree() {
  local v="$1" wt="$2" log="$3"
  python3 -B tools/worktree_remove.py --force --missing-ok "$wt" || { echo "could not clear worktree $wt"; return 1; }
  git worktree add -q --detach "$wt" "${commit[$v]}" >>"$log" 2>&1 || { echo "git worktree add ${commit[$v]} failed"; return 1; }
  (cd "$wt" && { [[ -x tools/worktree_setup.sh ]] && tools/worktree_setup.sh || { cp -a "$repo/.godot" .godot; [[ -e assets/emaceart ]] || ln -s "$repo/assets/emaceart" assets/emaceart; }; }) >>"$log" 2>&1
  if [[ "$v" == main || "$v" == main-* || "$v" == hash || "$v" == tf-* || "$v" == ts-* || "$v" == br-* ]]; then cp "$probe_src" "$wt/tools/perf_probe.gd"
  else cp "$probe_old" "$wt/tools/perf_probe.gd"; fi
  patch_variant "$v" "$wt" >>"$log" 2>&1 || { echo "the patch did not apply (import.log)"; return 1; }
  if [[ "$v" == tf-* ]]; then
    local at="${v#tf-}"
    git -C "$wt" checkout -q "$at" -- "$oldhash_file" >>"$log" 2>&1 || { echo "git checkout $at -- $oldhash_file failed"; return 1; }
    echo "terrain.gdshader at $at" >>"$log"
    local why1; why1="$(shader_calls_check "$wt")" || { echo "terrain.gdshader at $at breaks the shaders: $why1"; return 1; }
  fi
  if [[ "$v" == ts-* ]]; then
    local at_s="${v#ts-}" f_s
    git -C "$wt" fetch -q origin >>"$log" 2>&1
    while IFS=$'\t' read -r st f_s; do
      [[ -n "$f_s" ]] || continue
      if [[ "$st" == D* ]]; then
        rm -f "$wt/$f_s"
      else
        git -C "$wt" checkout -q "$at_s" -- "$f_s" >>"$log" 2>&1 || { echo "git checkout $at_s -- $f_s failed"; return 1; }
      fi
      echo "shader file at $at_s ($st): $f_s" >>"$log"
    done < <(git -C "$wt" diff --name-status --no-renames HEAD "$at_s" -- src/world/shaders/)
    local why_s; why_s="$(shader_calls_check "$wt")" || { echo "the shaders at $at_s break the shaders: $why_s"; return 1; }
  fi
  if [[ "$v" == main-oldhash ]]; then
    git -C "$wt" checkout -q "$oldhash_from" -- "$oldhash_file" >>"$log" 2>&1 || { echo "git checkout $oldhash_from -- $oldhash_file failed"; return 1; }
    echo "reverted to $oldhash_from: $oldhash_file" >>"$log"
    local why0; why0="$(shader_calls_check "$wt")" || { echo "the old floor shader breaks the shaders: $why0"; return 1; }
  fi
  if [[ -n "${revert[$v]:-}" ]]; then
    local f why
    for f in ${revert[$v]}; do
      git -C "$wt" checkout -q "$revert_from" -- "$f" >>"$log" 2>&1 || { echo "git checkout $revert_from -- $f failed"; return 1; }
    done
    echo "reverted to $revert_from: ${revert[$v]}" >>"$log"
    why="$(shader_calls_check "$wt")" || { echo "reverting breaks the shaders: $why"; return 1; }
  fi
  wait_godots
  echo "== $v: import ($(date +%T))" >&2
  timeout 1200 nice -n "$NICE" "$godot" --path "$wt" --headless --import >>"$log" 2>&1
  local missing
  missing="$(cd "$wt" && grep -rhoE '^class_name [A-Za-z0-9_]+' --include=*.gd src bake tools tests 2>/dev/null | awk '{print $2}' | sort -u |
    while read -r c; do grep -q "&\"$c\"" .godot/global_script_class_cache.cfg 2>/dev/null || echo "$c"; done | tr '\n' ' ')"
  [[ -z "$missing" ]] || { echo "class cache lacks after the import: $missing"; return 1; }
}

run_variant() {
  local v="$1" wt="$repo/.claude/worktrees/igpu-rerun-$1" why
  mkdir -p "$out/$v"
  if ! why="$(make_worktree "$v" "$wt" "$out/$v/import.log")"; then
    failures+=("$v: $why")
    python3 -B tools/worktree_remove.py --force --missing-ok "$wt" || failures+=("$v: worktree cleanup failed")
    return
  fi
  local data="$out/$v/data" cache="$out/$v/cache"; mkdir -p "$data" "$cache"
  # Seed the space-rules cache so the loader doesn't rerun the rules (4-5 s); shader caches start cold.
  local ud; ud="$(ls -d "$HOME/.local/share/godot/app_userdata/"*Room\ Playground* 2>/dev/null | head -1)"
  [[ -n "$ud" && -d "$ud/cache/spaces" ]] && { mkdir -p "$data/godot/app_userdata/$(basename "$ud")/cache"; cp -a "$ud/cache/spaces" "$data/godot/app_userdata/$(basename "$ud")/cache/"; }
  for i in $(seq 1 "$runs"); do
    echo "== $v run $i/$runs ($(date +%T))"; mkdir -p "$out/$v/run$i"
    tools/godot_slot.sh tools/headless_gpu_run.sh --out="$out/$v/run$i" --method=forward_plus --size=1920x1080 --expect="$expect" \
      "${extra[@]}" --project="$wt" --data="$data" --cache="$cache" -- \
      --script res://tools/perf_probe.gd -- --map="$map" --room=117089 --steps=0 --size=window
    local st=$? draws
    draws="$(grep -o 'PERF render_start_draws_median=[0-9.]*' "$out/$v/run$i/godot.log" 2>/dev/null | head -1 | cut -d= -f2)"
    if (( st != 0 )); then
      failures+=("$v run$i: headless_gpu_run.sh exited $st (see $v/run$i/meta.txt, godot.log)")
      echo "FAIL" > "$out/$v/run$i/FAILED"
    elif grep -q 'SHADER ERROR' "$out/$v/run$i/godot.log" 2>/dev/null; then
      failures+=("$v run$i: SHADER ERROR in godot.log ($(grep -m1 -A2 'SHADER ERROR' "$out/$v/run$i/godot.log" | tr '\n' ' ' | cut -c1-160))")
      echo "FAIL" > "$out/$v/run$i/FAILED"
    elif [[ -z "$draws" ]] || awk -v d="$draws" -v m="$min_draws" 'BEGIN{exit !(d < m)}'; then
      failures+=("$v run$i: EMPTY SCENE, draws ${draws:-none} < $min_draws (a script did not parse? see $v/run$i/godot.log)")
      echo "FAIL" > "$out/$v/run$i/FAILED"
    fi
  done
  python3 -B tools/worktree_remove.py --force "$wt" || failures+=("$v: worktree cleanup failed")
}

run_hud() {
  local wt="$repo/.claude/worktrees/igpu-rerun-hud"
  python3 -B tools/worktree_remove.py --force --missing-ok "$wt" || return 1
  git worktree add -q --detach "$wt" origin/main && (cd "$wt" && tools/worktree_setup.sh) &&
    nice -n "$NICE" "$godot" --path "$wt" --headless --import > "$out/hud-import.log" 2>&1
  echo "== hud_probe on main ($(date +%T))"
  tools/godot_slot.sh tools/headless_gpu_run.sh --out="$out/hud" --method=forward_plus --size=1920x1080 --expect="$expect" "${extra[@]}" \
    --project="$wt" --data="$out/hud/data" --cache="$out/hud/cache" --done='HUD nohud_top' -- \
    --script res://tools/hud_probe.gd -- --map="$map" --room=117089
  python3 -B tools/worktree_remove.py --force "$wt"
}

started="$(date '+%F %T')"
for v in "${vs[@]}"; do run_variant "$v"; done
if (( hud )); then
  run_hud || failures+=("hud: worktree setup or cleanup failed")
fi

val() { grep -o "PERF $1=[^ ]*" "$2" 2>/dev/null | head -1 | cut -d= -f2; }
median() { sort -g | awk '{a[NR]=$1} END{if (NR==0) print "-"; else if (NR%2) print a[(NR+1)/2]; else printf "%.2f\n", (a[NR/2]+a[NR/2+1])/2}'; }
{
  echo "iGPU rerun round $round, $started to $(date '+%T'), $(uname -n), map $map, runs $runs (run1 cold, not counted)"
  echo "power profile: $profile_start during the runs (asked: $profile; was: ${profile_was:-not changed}); now $(profile_now)"
  echo "toggles on $toggle_base; origin/main = $(git rev-parse --short origin/main)"
  for v in "${vs[@]}"; do [[ -n "${revert[$v]:-}" ]] && echo "$v: $revert_base with $revert_from's ${revert[$v]//$sh\//}"; done
  [[ " ${vs[*]} " == *" main-oldhash "* ]] && echo "main-oldhash: origin/main with $oldhash_from's ${oldhash_file##*/} (before the cheaper floor hash, 88994e6)"
  echo
  printf '%-11s %-9s %9s %9s %7s %9s  %s\n' variant commit gpu_ms cpu_ms draws prims "counted runs' render_start_gpu_ms_median"
  for v in "${vs[@]}"; do
    gpus=() cpus=() draws=() prims=()
    for i in $(seq 2 "$runs"); do
      f="$out/$v/run$i/godot.log"; [[ -f "$f" && ! -f "$out/$v/run$i/FAILED" ]] || continue
      gpus+=("$(val render_start_gpu_ms_median "$f")"); cpus+=("$(val render_start_cpu_ms_median "$f")")
      draws+=("$(val render_start_draws_median "$f")"); prims+=("$(val render_start_primitives_median "$f")")
    done
    printf '%-11s %-9s %9s %9s %7s %9s  %s\n' "$v" "$(git rev-parse --short "${commit[$v]}" 2>/dev/null)" \
      "$(printf '%s\n' "${gpus[@]}" | grep . | median)" "$(printf '%s\n' "${cpus[@]}" | grep . | median)" \
      "$(printf '%s\n' "${draws[@]}" | grep . | median)" "$(printf '%s\n' "${prims[@]}" | grep . | median)" "${gpus[*]}"
  done
  echo
  for v in "${vs[@]}"; do
    for i in $(seq 1 "$runs"); do
      f="$out/$v/run$i/godot.log"; [[ -f "$f" ]] || continue
      g="$out/$v/run$i/gpu.csv"
      clk="$([[ -f "$g" ]] && awk -F, 'NR>1 && $4!="" {print $4}' "$g" | median)"
      echo "$v run$i: $(grep -o 'PERF render_start_[a-z_]*median=[^ ]*\|PERF viewport_size=[^ ]*' "$f" | sed 's/PERF //' | tr '\n' ' ')freq_med=${clk:--} $(grep -m1 -o 'Using Device.*' "$f")"
    done
  done
  [[ -f "$out/hud/godot.log" ]] && { echo "hud_probe:"; grep '^HUD \(stand\|nohud\)_' "$out/hud/godot.log" | grep -v _top; }
  echo
  (( ${#skipped[@]} )) && { echo "SKIPPED:"; printf '  %s\n' "${skipped[@]}"; }
  if (( ${#failures[@]} )); then echo "FAILURES (${#failures[@]}):"; printf '  %s\n' "${failures[@]}"; else echo "FAILURES: none"; fi
} | tee "$out/summary.txt"
echo "Results: $out (summary.txt, each run's godot.log, meta.txt and gpu.csv, each variant's import.log)"
(( ${#failures[@]} == 0 ))
