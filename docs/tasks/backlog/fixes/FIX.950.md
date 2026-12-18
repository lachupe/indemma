---
id: "FIX.950"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "fix/950-probe-compiled-1217"
stage_note: "gated, requeued 12-18"
assignment: {"session": "db542ac0-5eb8-5e4d-b6e7-e5644d9a611e", "machine": "archalpha", "started": "2026-12-17T15:09:52Z"}
---

# FIX.950 — A headless probe whose scripts do not compile still opens the world scene and loops errors
## Goal and scope

A headless probe whose scripts do not compile still opens the world scene and loops errors; the probe has no check that
its scene came up compiled. On 2026-12-06 00:25-00:58 two tools/long_frames_probe.gd runs from a PERF.54 worktree each wrote
16-28 GB of "SCRIPT ERROR: Invalid call. Nonexistent function 'watch_overlay' in base 'Nil'" (MapExplorer.process_frame_work(),
src/runtime/app/map_explorer.gd) into the tools' log folder and filled the test machine's disk to 0 bytes.
Owned paths: tools/long_frames_probe.gd and the other probes that instantiate scenes/world.tscn (tools/perf_tour.gd,
tools/reach_probe.gd, tools/startup_memory_probe.gd ...), tools/headless_world.gd.

Fact and owner: none new (whether a probe's world came up whole: the probes' own start).

## Acceptance

- A probe started on scripts that do not compile ends at once with a non-zero exit and one line naming the broken script,
  never a frame loop.
- The same for every probe that opens the world scene (one owner of the check, called by all).

## Validation

A probe run on a copy with a deliberate parse error ends within seconds and writes under a few KB; scripts_compile_smoke;
quick gate.

## Decisions and evidence

- Cause (PERF.54 worker, 2026-12-06): a type error in src/runtime/app/startup_watch.gd on branch perf/freeze-rest-1205
  ("The argument 1 of the function take_landmarks() requires the subtype Dictionary but the supertype Variant was provided",
  a warning treated as error) failed the compile of the scripts that depend on it; the probe script itself compiled,
  instantiated the world scene anyway, MapExplorer.document was never made, and every frame failed on
  document.watch_overlay() until the probe's --limit (900 s). The probe never checks that the scene it opened is whole.
- Evidence: <storage>/perf/freeze-rest-1205/flood-head.log, flood-tail.log, v1-after1.head.log (the first lines name the
  parse error).
- Not fixed in that job (coordinator, 2026-12-06): a guard or a log cap is not the fix; the probe must refuse to run.

## Handoff / resume

Updated: 2026-12-17 Europe/Berlin
Commit: fix/950-probe-compiled-1217
Implemented: one owner of "a script compiles", tools/lib/script_compiles.gd (the folder walk and the compile rule),
used by tests/scripts_compile_smoke.gd and by `HeadlessWorld.open_scene(tree, tool, path)`: it loads the scene, then
checks every script that load put in the cache (the scene's own closure, nothing more is compiled) and, if one does
not compile, prints one error naming the count and the first broken script and quits with 1. `open_world` opens
scenes/world.tscn through it (all 52 tools, live_play_driver, crowd_probe), perf_quick opens its --scene through it.
`boot()` never returns to its caller when the world cannot open (it waits for the quit), so its four callers cannot
use a null world. tests/test_tools_conventions.py forbids naming scenes/world.tscn in code anywhere in tools/ or bake/
outside tools/lib/headless_world.gd (any quoting, const, change_scene_to_file).
Validation: a deliberate type error in src/runtime/app/startup_watch.gd (not committed): reach_probe, hud_probe (boot),
model_door_check (boot) and perf_quick each ended in 11-12 s, exit 1, 1.4-2.9 KB of log, no Nil error, the line
"...: the scripts res://scenes/world.tscn loads do not compile (1 broken, first res://src/runtime/app/startup_watch.gd)".
Cost on a healthy run: the check reads 873 cached scripts in about 9 ms after the world loaded and compiles none (the
first version compiled all of src first: about 380 ms more, 26 scripts the world never loads). The start probes
therefore measure the same compile work as before. reach_probe clean runs (load average 9-10, walks off): main
35.8/32.0 s, first version 36.5/31.9 s, now 23.9/37.2 s; the noise is larger than the difference.
Next action: none beyond landing; no bake needed (tools only).
Blockers / unverified: the tests that open the world scene (tests/) are not probes and stay as they are: the gate runs
scripts_compile_smoke before them.
