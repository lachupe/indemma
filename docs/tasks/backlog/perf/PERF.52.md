---
id: "PERF.52"
kind: "perf"
status: "needs-verification"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
landed: "08f3d3ace770 2026-12-05"
asked_user: "2026-12-08 08f3d3ace770 42f95cf857fef47f the user decided 2026-12-08 to skip pictures for these tickets and take them to his acceptance page"
stage: "user"
branch: "perf/warm-figures-1205"
stage_note: "acceptance question (needs the user's Windows machine, cold shader cache): does the profile editor still freeze while you pick options?"
---

# PERF.52 — Profile editor: shader compilation blocks the rendering on Windows (the figure preview compiles on demand)

## User acceptance draft 2026-12-07

On the user's Windows machine with a cold shader cache:

- Open the profile editor and pick through bodies, hair, clothes and gear. Check for any frozen frame while the preview changes.
- Record the build and any pick that still stalls. If frame timings are collected, compare them with PERF.50's blocked-frame limit.

A still picture cannot answer this check. The implementation notes still leave a first-body cold-cache frame of 67 ms, model-load time and gear swapped onto an already shown figure unverified on Windows. This is a draft check list, not a pass or closure.

## Goal and scope

The user, 2026-12-05, on the published v0.0.1 on their Windows machine: "On the windows machine shader compilation
sometimes heavilly blocks the rendering in profile editor."

The profile editor's figure preview draws bodies, hair, clothes and gear whose materials are not in the warm-up's held
set, so each new pick compiles its pipelines on the render thread and the window freezes. Part of PERF.50 (blocked frame
time under 15 ms; FrameBudget is the one owner) and of the start-up track (FIX.821 keeps the world built behind the start
window; PERF.39 found the stalls are the driver's pipeline builds, and that most materials are made in code by
MaterialLibrary, outside the shader baker's set).

Remove the class: every material the profile editor can show is compiled before its window opens (in the start-up
warm-up, behind the logo screen, ADR 0209), or a preview swap waits for its pipelines off the render thread and shows the
old look until then. Never a frozen frame.

Fact and owner: the warm-up's held set (look up with `tools/facts.py who warmup`); the editor's preview is a reader.

## Acceptance

- Picking through every body, hair, clothing and gear option in the profile editor on a cold shader cache gives no
  frame over the PERF.50 limit.
- A check lists the materials the editor can show and fails if one is outside the warm-up's set.

## Validation

A perf run of the profile editor on a cold cache (Windows build or Wine), the frame times before and after.

## Decisions and evidence

- PERF.39 (shader-baker trial, 2026-12-05): driver pipeline builds; baked set covers about 10 of 52 scene shaders.
- Route: m821's start-up work (FIX.821, PERF.50).

## Handoff / resume

Updated: 2026-12-05 CET
Commit: perf/warm-figures-1205 (the fix; SHA in the hand-over)
Implemented: FigureStage (one owner of the figure stage, no MSAA, a new figure shown once its pipelines are through),
CompileWait (the warm-up's "compiled" rule as one owner both wait on), Medieval_Woman's kind in the held set, the check
that every player body's kinds are held (tests/figure_stage_smoke.gd)
Validation: tools/figure_preview_probe.gd before/after on the test machine (below); quick gate
Next action: the user's Windows machine (the acceptance's cold-cache run there)
Blockers / unverified: Windows (no worker-thread clocks there: CompileWait's timed settle stands in); the first body
on a cold cache still has one 67 ms frame; the doll's gear swapped onto a figure already shown is not staged

## Later findings (2026-12-05, perf/warm-figures-1205: the editor's figures against the warm-up's held set)

tools/figure_preview_probe.gd shows every player body (59, ProfileRaces over every race) in the profile editor's own
preview (ProfileScreen.update_preview()) and counts the pipelines each compiles (ShaderWarmup.pipelines_all()), the
longest frame, and the figure's kinds (ShaderWarmup.kinds_of()) outside the held set (shipped kinds, 77). arch,
Forward+, NVIDIA under Xvfb, cold user and cache dirs each run (storage/perf/perf-rest-1205/figprobe-*):

| run | preview MSAA | prewarm | pipelines | worst frame |
|---|---|---|---|---|
| cold | 4x (as shipped) | none | 30 | 1080 ms (first body), 1028 ms (Traveller_Female) |
| cold | off | none | 23 | 994 ms |
| prewarm | 4x | each body first drawn in an MSAA-off view | 18 | 59 ms |
| prewarm | off | same | 8 | 35 ms |

- Kinds: 58 of 59 bodies draw only kinds the shipped set holds; Medieval_Woman.gltf draws one it does not
  (std StandardMaterial3D, format 536870919). So the held set nearly covers the editor; the freezes are pipelines.
- MSAA: both figure stages (ProfileScreen.build_preview(), EquipmentDoll's figure_stage) draw at MSAA 4x in a world of
  their own; the warm-up's view (ShaderWarmup._make_view()) has none. The sample count is part of a pipeline, so even
  warmed kinds compile again in the preview (18 against 8). The previews already supersample (2x to 4x per axis).
- A cold editor (opened before the warm-up has reached these kinds, or with it off) freezes about a second on the
  first body on this NVIDIA machine; the Windows driver is slower.

Proposed fix (not built; for the next session): one owner of the figure stage (a FigureStage in src/runtime/render
that both previews use: own world, light, environment, no MSAA, the warm-up's sample count), its kinds warmed in the
held set before the editor can open (or the editor's preview waiting for them off the render thread), Medieval_Woman's
kind added through a --warm-record run, and a check over every body ProfileRaces lists that its kinds are in the held
set. Then the same probe before/after, and the user's Windows machine.

## Fix (2026-12-05, perf/warm-figures-1205)

- One owner of the stage: `src/runtime/render/figure_stage.gd` (FigureStage, a SubViewport): its own world, light and
  ambient, transparent, **no MSAA** (the warm-up's sample count; the previews already draw at 2-4x per axis). The profile
  editor's preview and the equipment doll's figure stand on it; their own SubViewport setups are deleted, and a facts row
  (`figure.stage`) forbids `own_world_3d = true` or MSAA 2x-8x in src/runtime/hud and bodies.
- Kinds ready before drawn: `FigureStage.present()` puts the new figure in the stage hidden (the renderer compiles its
  pipelines on the worker threads), waits two frames for the bind, then `CompileWait` (marker tasks behind the compiles,
  then the worker threads' clocks; a timed settle where the clocks cannot be read) and only then shows it, freeing the one
  shown before. Chosen over "warm before the editor opens" because the editor opens from the start window while the
  warm-up still runs (ADR 0209: first run, character select -> creation), so holding it would hold the player for the
  whole cold set; the wait covers the editor opened before the warm-up reaches the figure kinds, or with it off.
  Where nothing new was asked the quick rule (each thread broke off once) shows it within frames.
- `CompileWait` (`src/runtime/render/compile_wait.gd`) is ShaderWarmup's former MARK-stage rule (markers, settle,
  `_compiles_through`), moved out so both wait on one owner (facts row `start.batch_through`).
- Held set: Medieval_Woman.gltf's kind (std StandardMaterial3D on format 536870919) merged into
  `data/render/warm_kinds.json` from a `--warm-record` run of the probe over all 59 bodies (6 kinds met, 1 new; 77 -> 78).
- Check: `tests/figure_stage_smoke.gd` (fast): both previews on a FigureStage with no MSAA; a presented figure hidden
  while it compiles, the shown one kept until then, an overtaken one dropped; every body ProfileRaces lists draws only
  held kinds (red on Medieval_Woman before the merge).

Probe (tools/figure_preview_probe.gd, test machine, Forward+, NVIDIA under Xvfb, fresh data and cache dirs, a release
bake running beside; <storage>/perf/perf-rest-1205/figprobe-*). After the fix the probe splits the update call (model
load, script) from the frames after it and waits for the stage to show the figure:

| run | before (MSAA 4x, as shipped) | after |
|---|---|---|
| cold, no warm-up | 30 pipelines, worst frame 1080 ms | 23 pipelines, worst frame 67 ms (first body, shown after 216 frames), worst update call 192 ms |
| warmed (each body drawn first in an MSAA-off view) | 18 pipelines, worst 59 ms | 8 pipelines, worst frame 21 ms, worst call 19 ms |
| kinds outside the held set | 1 (Medieval_Woman) | 0 |

The cold worst frame after is the first body's; the update call's 192 ms is the model's load (a headless run of the
same probe has 293 ms there with no renderer at all), not compiling.

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture: the words are a render-thread freeze while the profile editor's figure preview compiles shaders on Windows; a still cannot show a frozen frame, and the fix's own note leaves the Windows cold-cache run open
Missing view: no room view answers it: the user's Windows machine, cold shader cache, profile editor, swap bodies/hair/clothes/gear and watch for a frozen frame (or tools/figure_preview_probe.gd frame times)
