#!/usr/bin/env bash
# Exports Indemma for Linux with its tools and tests inside, so that the probes can be run by an export template's
# binary instead of the editor's (TODO P.11, docs/current/world-streaming.md, "How to verify"; archive: performance.md, "Release builds and threads"): GDScript on several
# threads runs differently in the two.
#
#   tools/export_bench.sh <out_dir> [release] [debug]        (both when neither is named)
#
# It writes <out_dir>/indemma_release.x86_64 and/or indemma_debug.x86_64, each with its .pck (about 170 MB each: everything
# the project imports, the gitignored packs included where they are installed) and an override.cfg that makes
# tools/export_runner.gd the main loop, since an exported binary has no --script. A probe then runs as
#
#   cd <out_dir> && XDG_DATA_HOME=<a scratch folder> timeout 900 ./indemma_release.x86_64 --headless -- \
#       --script=res://tools/perf_probe.gd --map=/path/to/arda.xml --layout-only
#
# with the working directory at <out_dir>: override.cfg is read from there. Without XDG_DATA_HOME the build shares
# the game's user:// (settings, caches). <out_dir> must lie outside the project: an export into it would be imported
# as part of it. The preset is "Linux probe" in export_presets.cfg; the templates are 4.7.2's
# (~/.local/share/godot/export_templates/4.7.2.stable). Headless, at NICE, each export under a 900 s timeout.
#
# --baked=forward_plus|mobile (first argument; PERF.39): the preset "Linux probe baked" instead, the same with the export's
# shader baker on. The baker needs a rendering device and bakes for the renderer the exporting editor runs, so this
# export is not --headless: it runs under Xvfb (DISPLAY and WAYLAND_DISPLAY unset, nothing on the user's screen) with
# Vulkan and that renderer. Run it through tools/godot_slot.sh like the plain one.
set -euo pipefail
cd "$(dirname "$0")/.."
source tools/machine.sh   # the machine's settings: NICE, SCRATCH (TMPDIR), GATE_JOBS (tools/machine.sh)
preset="Linux probe" baked=""
case "${1:-}" in
  --baked=forward_plus|--baked=mobile) baked="${1#--baked=}"; preset="Linux probe baked"; shift ;;
  --baked*) echo "export_bench.sh: --baked=forward_plus|mobile" >&2; exit 2 ;;
esac
(( $# )) || { echo "usage: tools/export_bench.sh [--baked=forward_plus|mobile] <out_dir> [release] [debug]" >&2; exit 2; }
mkdir -p "$1"
out="$(cd "$1" && pwd)"
shift
case "$out/" in
  "$PWD"/*) echo "export_bench.sh: $out is inside the project; name a folder outside it" >&2; exit 2 ;;
esac
kinds=("$@")
(( ${#kinds[@]} )) || kinds=(release debug)
for kind in "${kinds[@]}"; do
  case "$kind" in
    release|debug) ;;
    *) echo "export_bench.sh: $kind is neither release nor debug" >&2; exit 2 ;;
  esac
  echo "export_bench.sh: exporting the $kind build to $out (minutes)" >&2
  if [[ -n $baked ]]; then
    display=(env -u DISPLAY -u WAYLAND_DISPLAY xvfb-run -a -s "-screen 0 1280x720x24")
    godot_args=(--display-driver x11 --rendering-driver vulkan --rendering-method "$baked")
  else
    display=() godot_args=(--headless)
  fi
  ${display[@]+"${display[@]}"} nice -n "$NICE" timeout -k 30 "${INDEMMA_TIMEOUT:-900}" ./run.sh "${godot_args[@]}" "--export-$kind" "$preset" "$out/indemma_$kind.x86_64" > "$out/export_$kind.log" 2>&1 \
    || { echo "export_bench.sh: the $kind export failed; see $out/export_$kind.log" >&2; exit 1; }
  [[ -x "$out/indemma_$kind.x86_64" && -s "$out/indemma_$kind.pck" ]] \
    || { echo "export_bench.sh: no $kind build came out; see $out/export_$kind.log" >&2; exit 1; }
done
cat > "$out/override.cfg" <<'CFG'
[application]

run/main_loop_type="ExportRunner"
run/main_scene="res://tools/export_runner.tscn"
CFG
echo "export_bench.sh: done: $(ls "$out" | tr '\n' ' ')" >&2
