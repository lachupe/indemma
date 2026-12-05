---
id: "PERF.52"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.52 — Profile editor: shader compilation blocks the rendering on Windows (the figure preview compiles on demand)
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
Commit: none
Implemented: nothing
Validation: none
Next action: list the profile editor's materials against the warm-up's held set on a cold cache
Blockers / unverified: none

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
