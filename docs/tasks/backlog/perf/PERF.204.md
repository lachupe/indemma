---
id: "PERF.204"
kind: "perf"
status: "open"
priority: "P3"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
topic_plan: "docs/plan/shader-track.md"
fast_check: "tools/facts.py check; tests/test_fact_owners.py"
deep_check: "one start with a cold cache: the minimap's first draw compiles no canvas pipeline after Play (the PERF.18 counter once it exists)"
---

# PERF.204 — Canvas and particle materials: CanvasItemMaterial and ParticleProcessMaterial keys have an owner and are warmed before Play
## Goal and scope

Request: the user, 2026-12-21 (brief of the Shaders track, <storage>/topics/shaders-1221/BRIEF.md): "warm up missing shaders and how to fix this once and for all. How to make sure this NEVER happens?". Found by PERF.176's second review (<storage>/topics/shaders-1221/176-review-r2.md, L5): CanvasItemMaterial (canvas_item_material.h) and ParticleProcessMaterial (particle_process_material.h) generate a shader per key, like BaseMaterial3D, but no contract row names them. On main one is made in code: src/runtime/hud/minimap.gd:200, a CanvasItemMaterial with BLEND_MODE_PREMULT_ALPHA for the cached map picture; none in tracked scenes (PERF.176's count, <storage>/topics/shaders-1221/176-notes.md "Fix round r2").
Outcome: the keyed canvas and particle materials the game uses have one owner each (or the base-materials owner), the warm-up draws each key before Play, and a contract row forbids new makers elsewhere (today's makers `known` with this ticket as remover, then removed).
Depends on: PERF.176 (the rows), PERF.126 (the held set).
Constraints: ADR 0478 (nothing compiles in play), ADR 0212 (one fact, one writer). No change of looks.

Fact and owner: new row, or render.base_materials widened (decide in refinement).

## Acceptance

- Every CanvasItemMaterial and ParticleProcessMaterial key the game draws is drawn by the warm-up before Play (Forward+, Mobile, Compatibility).
- A new maker outside the owner goes red in tools/facts.py check; today's makers are gone from `known`.

## Validation

Fast: tools/facts.py check; tests/test_fact_owners.py. Deep: one start with a cold cache: the minimap's first draw compiles no canvas pipeline after Play (the PERF.18 counter once it exists).

## Decisions and evidence

- 2026-12-22: filed by the Shaders track lead from PERF.176's second review (L5) and its worker's count.

## Handoff / resume

Updated: 2026-12-22
Commit: none
Implemented: none
Validation: none
Next action: refine after PERF.176 and PERF.126 land.
Blockers / unverified: whether the minimap's material is made before or after the warm-up gate is not measured.
