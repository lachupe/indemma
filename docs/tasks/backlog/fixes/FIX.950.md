---
id: "FIX.950"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "fix/950-probe-compiled-1217@3ffbb53f16f470d655fade2f6ce594e4ff58e9ad"
stage_note: "review LAND; not handed over yet: needs PLEASE LAND (tools only, no bake)"
assignment: {"session": "db542ac0-5eb8-5e4d-b6e7-e5644d9a611e", "machine": "archalpha", "started": "2026-12-18T12:10:25Z"}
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

Updated: 2026-12-06 Europe/Berlin
Commit: none
Implemented: nothing
Validation: none
Next action: one start check, shared by the probes that open the world scene, that the scene's scripts compiled
Blockers / unverified: none

## Reconciled 2026-12-18 (Stabilize)

Waiting (stage gate), not landed and not handed over yet. fix/950-probe-compiled-1217 @
3ffbb53f16f470d655fade2f6ce594e4ff58e9ad (tools and tests only, no bake). Review: <storage>/ticket-analysis-1216/review-950-946.md,
re-review LAND. Needs its PLEASE LAND to the coordinator; once landed with review it closes (nothing to picture).
