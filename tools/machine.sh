#!/usr/bin/env bash
# The settings of THIS MACHINE (the user, 2026-10-21: "make this a machine-dependent setting, this is the Xth time we
# get it wrong"): one untracked file, `<git common dir>/machine.conf`, shell KEY=value lines, read by every tool that
# needs one. Missing file or key: the default that is safe on a laptop. In shell `source tools/machine.sh`; Python
# tools call store_paths.machine(KEY), which reads `tools/machine.sh --export` (every key resolved, KEY=value lines):
# the file has ONE parser, conf_get in tools/lib/machine.sh (AGT.7), and ONE default per key, machine_default there.
#
#   GODOT_SLOTS   most Godots at a time, for every session together (tools/godot_slot.sh). Default 2. The environment's
#                 GODOT_SLOTS may only lower it for that caller.
#   GODOT_SLOT_GB GB one Godot may grow to (a full map: 3.5-5.6); the slot limit is at most MemTotal / this. Default 4.5,
#                 0 for no memory budget (tools/godot_slot.sh).
#   HEADLESS_GB   GB a --headless Godot is charged instead of GODOT_SLOT_GB (a headless test grows less than a full-map
#                 window; godot-slots/runs.log's peak= column holds what each run took, `tools/slot_peaks.py` sums it up).
#                 Default empty: GODOT_SLOT_GB for every Godot. Off-screen captures are not --headless and keep GODOT_SLOT_GB.
#   GODOT_SLOT_LOAD  no new Godot while the 1-minute load average is over this. Default 12 (the laptop's heat guard); a
#                 machine with many cores raises it (the work slice's CPU weight already keeps the user's game first); 0 = off.
#   GODOT_SLOT_PACKAGE_RESERVE  slots a running landing package keeps for its own jobs; others may take the rest. Default 2.
#   PLAYER_RESERVE_GB  GB kept for the user's game and desktop (FIX.827): the work slice's MemoryHigh is MemTotal less
#                 this; beside a busy slot another Godot starts only while
#                 MemAvailable less this holds a GODOT_SLOT_GB Godot. Default 8.
#   PRESSURE_MAX  no new Godot while /proc/pressure/memory `some avg10` is over this percent. Default 10; 0 turns it off.
#   WORK_SLICE    1: tests, gates, probes and jobs run in the systemd user slice indemma-work.slice (tools/godot_slot.sh,
#                 tools/job.sh); 0: outside it. Default 1; a machine without user systemd runs outside it and says so.
#   WORK_CPU_WEIGHT, WORK_IO_WEIGHT  the slice's CPUWeight and IOWeight (the desktop's are 100). Default 20 each. (IOWeight
#                 holds only where the user manager has the io controller; PLAYER_NICE's idle I/O class holds anyway.)
#   PLAYER_NICE   niceness of tests and jobs started while the user's game runs (a Godot that is not headless and not a
#                 slot's), with the idle I/O class (ionice -c 3); never below NICE. Default 15.
#   DISK_FLOOR_GB free GB a landing keeps: below it land.sh and land_package.sh make no new worktree and start no bake,
#                 and say so (FIX.789: the disk filled twice on 2026-12-01). Default 40; 0 turns the floor off.
#   VERIFY_TIMEOUT  seconds the one Godot of tools/verify_capture.sh may run (a cold start of the full map takes minutes).
#                 Default 600; a slow laptop sets 1500.
#   GATE_JOBS     tests a quick gate / land --gate runs at once (tests/run_all.sh --jobs). Default min(GODOT_SLOTS, 6).
#   STAGGER       seconds between two Godot starts (heat guard; 0 = none). Default 0.
#   PYTHON_JOBS   Python test modules at a time (tools/py_tests.sh: python_unittests and the gate's Python step; they need
#                 no Godot slot, one core each). Default 6.
#   NICE          niceness of tests, probes, builds and bakes. Default 0; 10-19 where the user plays while agents test.
#   SCRATCH       where gates, run_all, bakes and probes put temporary files (TMPDIR is set to it). Default
#                 <storage beside the checkout>/tmp, never /tmp (a RAM tmpfs that fills and takes the logs with it).
#   BAKE_WORKERS  processes of the surface bake (world_bake.py --surface-workers). Default: all cores.
#                 bake/baseline.sh pins 8 (MUME_BAKE_WORKERS) for determinism and keeps it.
#   BAKE_JOBS     processes of the bake's one-core passes run side by side (FEAT.107: the planes stage's tiles, each
#                 forked when the tiles before it that it reaches are written; the bytes are the same for any count).
#                 Default: all cores; a machine that runs hot sets fewer in its file (thermal).
#   GODOT_BIN     the Godot 4.7.2 executable (run.sh, tools/headless_gpu_run.sh). Default ~/.local/share/godot-4.7.2/...
#   BLENDER_BIN   the Blender executable (the tools/blender scripts, skill indemma-blender). Default ~/opt/blender/blender.
#   DEV_MODE      1: the game starts in developer mode (the Developer menu and the map editor's commands, FEAT.77), on
#                 the user's machines; run.sh passes it as INDEMMA_DEV_MODE to a game run, never to a --script run (tests
#                 and tools stay the same on every machine). Default 0; an exported release never reads it.
#   SCREEN        ask|ok: may an agent open a window, browser or viewer on the user's screen? Default ask (ask first and wait
#                 for the answer); ok on a machine whose screen the user gave to the agents.
#   CAPTURES      ask|ok: may an agent take off-screen pictures (xvfb, a GPU run) unasked? Default ask (only when requested).
#   ROLE          integrator|worker: whether sessions on this machine land and push main (tools/land.sh). Default worker.
#   TEST_HOST     the machine the tests, imports, captures and bakes run on, when it is not this one (an ssh name); empty
#                 = this one is the test machine (tools/finds.py, tools/channel.sh, tools/live_play_cmd.sh read it so). The
#                 tools that reach it from elsewhere (remote_gate.sh, verify_tickets.py, mapedit_batch.py) take
#                 `test_host` from tools/lib/machine.sh (`tools/machine.sh --test-host`): this key, else `arch`.
#
# An environment variable of the same name beats the file (except GODOT_SLOTS, above). After `source`, these are set:
# MACHINE_CONF (the file), GATE_JOBS (empty: the caller works it out from the slot limit), PYTHON_JOBS, NICE, SCRATCH, TMPDIR
# (=SCRATCH), BAKE_WORKERS and BAKE_JOBS (maybe empty); and the functions machine_conf_get KEY (the file's value, read anew),
# machine_slots and machine_stagger. A caller's TMPDIR other than /tmp is kept as the SCRATCH when neither the
# environment nor the file names one. `tools/machine.sh --show` prints each setting, its value and where it comes from.
source "$(dirname "${BASH_SOURCE[0]}")/lib/machine.sh"
# The project's old variable names (FEAT.441); a copy of these tools without the file (a test's scratch) does without.
[[ ! -f "$(dirname "${BASH_SOURCE[0]}")/env_names.sh" ]] || source "$(dirname "${BASH_SOURCE[0]}")/env_names.sh"
MACHINE_CONF="$(conf_path)"; machine_conf_file="$MACHINE_CONF"
machine_conf_get() { conf_get "$1"; }
# The machine's slot limit before the environment's lowering: the file's GODOT_SLOTS, else 2.
machine_slots() { machine_resolve GODOT_SLOTS; echo "$machine_value"; }
machine_stagger() { machine_resolve STAGGER; echo "$machine_value"; }
if [[ "${BASH_SOURCE[0]}" == "$0" && "${1:-}" == --export ]]; then machine_export; exit 0; fi
if [[ "${BASH_SOURCE[0]}" == "$0" && "${1:-}" == --test-host ]]; then test_host; exit 0; fi
for machine_key in NICE GATE_JOBS PYTHON_JOBS BAKE_WORKERS BAKE_JOBS DEV_MODE SCRATCH; do
  machine_resolve "$machine_key"
  printf -v "$machine_key" '%s' "$machine_value"
  printf -v "from_$machine_key" '%s' "$machine_from"
done
mkdir -p "$SCRATCH" 2>/dev/null || true
export NICE SCRATCH TMPDIR="$SCRATCH" MACHINE_CONF
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  if [[ "${1:-}" == --show ]]; then
    echo "machine settings (file: ${MACHINE_CONF:-none}$([[ -f "$MACHINE_CONF" ]] || echo ", not there"))"
    for machine_key in GODOT_SLOTS GODOT_SLOT_GB HEADLESS_GB GODOT_SLOT_LOAD GODOT_SLOT_PACKAGE_RESERVE PLAYER_RESERVE_GB PRESSURE_MAX WORK_SLICE WORK_CPU_WEIGHT WORK_IO_WEIGHT PLAYER_NICE DISK_FLOOR_GB VERIFY_TIMEOUT STAGGER GATE_JOBS PYTHON_JOBS NICE SCRATCH BAKE_WORKERS BAKE_JOBS DEV_MODE GODOT_BIN BLENDER_BIN SCREEN CAPTURES ROLE TEST_HOST; do
      machine_resolve "$machine_key"
      shown="$machine_value"
      case "$machine_key" in
        GATE_JOBS) [[ -n "$shown" ]] || shown="min(GODOT_SLOTS, 6)" ;;
        BAKE_WORKERS|BAKE_JOBS) [[ -n "$shown" ]] || shown="all cores" ;;
      esac
      printf '  %-17s %-40s %s\n' "$machine_key" "$shown" "$machine_from"
    done
  else echo "usage: tools/machine.sh --show | --export | --test-host (or source it)" >&2; exit 2; fi
fi
