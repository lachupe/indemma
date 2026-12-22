---
id: "FEAT.373"
kind: "feature"
status: "superseded"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
superseded_by: "FEAT.625"
closed: "2026-12-21"
---

# FEAT.373 — Bounce light trial: SSAO/SSIL and SDFGI as graphics options
## Goal and scope

The user, 2026-11-27, after the engine comparison (Unreal's Lumen and Nanite): "Shall we enable them anyway?" -- try
Godot's own indirect light. The game had none: a flat ambient colour and hand fills (`MapLighting`). A trial row in
Graphics, Bounce light: Off (as before, the default), Shading (SSAO + SSIL), Full (Shading + SDFGI). Forward+ only;
Mobile and Compatibility draw none. Applies at once. `INDEMMA_BOUNCE_LIGHT=off|shading|full` holds for a run (captures).
Owned paths: `src/runtime/render/graphics_settings.gd`, `src/runtime/render/map_lighting.gd`,
`src/runtime/hud/graphics_dialog.gd`, `src/runtime/app/main_menu.gd`, `tests/graphics_settings_smoke.gd`.

## Acceptance

- Off draws exactly as before; Shading and Full change only the environment's SSAO/SSIL/SDFGI.
- Nothing becomes unreadably dark (readability over atmosphere): intensities below Godot's defaults.
- Off-screen captures on arch of the same rooms (open land, town street, house interior, cave) Off / Shading / Full,
  with frame cost, for the user to choose whether one becomes a default or a preset row.

## Validation

`graphics_settings_smoke` (row, store, Forward+ only, environment flags); quick gate on arch (`tools/remote_gate.sh`).

## Decisions and evidence

- Strengths kept under Godot's defaults: SSAO 1.2, SSIL 0.8, SDFGI energy 0.8 (readability rule).
- In no preset while a trial; the default stays Off until the user has seen the pictures.
- Known SDFGI risks: walls faded for the camera still block bounce light; leaks through thin walls; GPU cost on
  integrated GPUs (Forward+ only, so the iGPU's automatic Mobile choice never draws it).
- Cost (perf train 2026-11-28, Forward+, 5 runs, a57b46ef5): frame time unchanged (CPU-bound, ~72 ms); GPU SSIL +5.3 ms, SDFGI +3.5 ms,
  SSAO +1.8 ms, all three +6.2 ms; **SDFGI +3.6 GB RSS (7.2 → 10.8 GB)**. Report: ~/mume/storage/perf/train-2026-11-27/report.md (PERF.45, PERF.46).

## Handoff / resume

Updated: 2026-11-27 Europe/Berlin
Commit: see branch feat/373-bounce-light
Implemented: the Bounce light row, store, MapLighting hook, test checks.
Validation: pending
Next action: gate on arch, then A/B captures.
Blockers / unverified: the look itself (captures).

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-11-27; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: feat/373-bounce-light@7e90629dd
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Superseded 2026-12-21 by FEAT.625

FEAT.625 reconciles the bounce light trial by name and carries its measured costs. Audit 2026-12-21, reviewed by Fable.
