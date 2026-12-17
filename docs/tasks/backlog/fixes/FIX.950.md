---
id: "FIX.950"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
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
Implemented: one start check, `HeadlessWorld.game_compiles(tree, tool)` in tools/lib/headless_world.gd: it loads every
script under res://src and, if any does not compile, prints one error naming the count and the first broken script and
quits with 1. `HeadlessWorld.open_world(tree, tool)` runs it and only then instantiates scenes/world.tscn; all 52 tools
that opened the world scene (and boot()) now open it there and return at once on null; perf_quick's scene runner and
crowd_probe check before their first scene. tests/test_tools_conventions.py forbids loading scenes/world.tscn anywhere in
tools/ or bake/ outside headless_world.gd.
Validation: a deliberate parse error in src/runtime/app/startup_watch.gd (not committed): tools/reach_probe.gd ended in
15 s, exit 1, 1.4 KB of log, the line "reach_probe: the game's scripts do not compile (1 broken, first
res://src/runtime/app/startup_watch.gd)". Clean: reach_probe on data/map exit 0, no script error. scripts_compile_smoke
(tools) passed; test_tools_conventions passed.
Next action: none beyond landing; no bake needed (tools only).
Blockers / unverified: the tests that open the world scene (tests/) are not probes and stay as they are: the gate runs
scripts_compile_smoke before them.
