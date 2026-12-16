---
id: "PERF.132"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
---

# PERF.132 — Shaders compiled for every graphics feature the player has on, and again on Apply; a LET ME IN button while they compile
## Goal and scope

Request: the user, 2026-12-16 (verbatim): "So, we've found out that not all shaders are precompiled during loading
phase. We nee to find out which shaders are in use and pre-compile all of them. Considering possible live graphics
change this becomes even more challenging." Then: "Shall we add a "LET ME IN" button, which allows user to play while
shaders still compile? Otherwise - do it!" Then: "And possibly in case minimal setting start up - we do not need all
the max, ultra settings..." and "On weak hardware all this ultra features will result in all possible shaders being
compiled, which takes minutes".

Outcome:
1. Measure which Game > Graphics rows make the renderer compile pipelines when changed in play (probe on a warm start:
   toggle each row, read the Surface/Draw/Specialization counters).
2. The warm-up's scope follows the machine, decided at the first start and kept. Godot learns screen-wide features
   when it first meets them and precompiles only meshes made afterwards (normal-roughness buffer for
   SSAO/SSR/SSIL/SDFGI/VoxelGI, SDFGI, motion vectors for TAA/FSR2, separate specular, MSAA level, 16/32-bit shadows,
   omni shadow mode, reflection probes, lightmaps), so the warm-up's own view shows the features of its scope first.
   Three scopes, from the preset the start pick (`StartPick`) chose for the machine at its first start, kept on later
   starts:
   - `minimum` start: the minimal scope, the features of the minimum preset only.
   - `laptop` start: the laptop scope, the features of the laptop and balanced presets (decided by Opus 2026-12-16:
     a laptop owner may step up one preset; the full pack's ultra features stay out).
   - `balanced` or `full` start (a desktop like the test machine): the full pack, every feature any Graphics row can
     switch on, so a later change compiles nothing.
   A feature outside the scope switched on later compiles on Apply (outcome 3).
   The user, 2026-12-16 (verbatim): "No, i do not mean only the setting he starts with. May be the first time we
   should check. If its minimal setting startup - do just minimal, and keep it this way. If its something like arch
   our around that - compile the full pack." Then: "May be we need minimal, laptop and the rest".
3. On Apply in Game > Graphics, a row that changes pipelines runs the warm-up again for what it adds, behind an
   "Applying… compiling shaders N/M" note in the dialog. Rows too costly for that (MSAA level; one level is all the
   engine tracks) say "applies after restart".
4. A LET ME IN button on the loading panel while the held warm-up runs: pressed, the hold ends, the rest of the kinds
   go to the tail (as on a stamped warm start, ADR 0242) and the player may see stutters until it finishes.
   Decided by Opus 2026-12-16: yes, as the user proposed; it is the same path a warm start already takes.

Excluded: the kinds the warm-up misses (PERF.18 owns those: the generated held set, ADR 0271), the shader baker
(on in every export preset; PERF.39 measures it).

Depends on: PERF.18 (held set, landed slice 2026-12-16)
Constraints: ADR 0242 (stamp, warm start holds nothing), ADR 0243 (held set and tail), ADR 0271 (held set generated);
no main-thread pause allowance (the user 12-09).

Fact and owner: the warm-up's scope (minimal, laptop or full) is decided once from the preset `StartPick` chose and stored with the
graphics settings; the features of a scope come from `GraphicsSettings`, no second copy. new: render.warm_features

## Acceptance

- A table in this ticket: each Graphics row, pipelines compiled when switched on in play, before and after.
- A `minimum` or `laptop` cold start: only its scope's features compiled (no ultra features), and the scope kept on
  later starts.
- A `balanced` or `full` cold start: the full pack compiled; switching any Graphics row in play compiles nothing.
- Switching SSAO, SSR, SSIL or SDFGI on in play: no Surface or Draw compile after Apply closes; the dialog shows its
  compiling note meanwhile.
- MSAA and shadow precision rows marked "applies after restart" if the probe shows they compile everything.
- LET ME IN visible on the loading panel only while the held warm-up runs; pressing it opens the world at once.

## Validation

Probe: `tools/pipeline_probe.gd` extended to toggle each Graphics row on a warm start (arch, Forward+, one Godot).
Cold-start time per preset before and after. Quick gate. A picture of the loading panel with LET ME IN and the
dialog's Applying note.

## Decisions and evidence

Research 2026-12-16: Godot's guide "Reducing stutter from shader (pipeline) compilations" (4.7): features are tracked
"as they're encountered for the first time"; "changing any of these features during gameplay will result in immediate
stutters"; advice: change them from configuration screens with loading screens; warm by rendering a simple scene in a
SubViewport outside the window. Debugger counters: Surface (first frame in tree), Draw ("should never happen"),
Specialization (background, harmless), Canvas (2D, no precompilation). The shader baker speeds the first start only.
Other games: most hold a "Compiling shaders" screen; some (Horizon Zero Dawn) compile in the menu and let the player
skip, with stutters after. Unreal skips the draw until the pipeline is ready; Godot waits instead.

## Handoff / resume

Updated: 2026-12-16 CET
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: the probe (outcome 1)
Blockers / unverified: none
