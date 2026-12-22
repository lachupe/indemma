---
id: "FEAT.566"
kind: "feature"
status: "superseded"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-12-18"
---

# FEAT.566 — A plain land shader for Minimum and Compatibility
## Goal and scope

A small land shader of its own (heights, class colours, relief light, water level; under 8 texture inputs) drawn in place of
the live land on the Minimum preset and on the Compatibility renderer, so the weakest machines never compile or run the full
land. The sampled land's stand-in colours come from the same function.

Why: macOS OpenGL 4.1 allows 16 textures a fragment shader on every Mac and the live land on Compatibility uses 21, so the
Compatibility land cannot be bound correctly on any Mac (ADR 0293, `tests/shader_inputs_ratchet.json`); on the bar Mac the
AMD OpenGL driver aborted while translating a fragment program (FIX.996). Lead: the land study's placer (PERF.15) reading
shipped far levels.

Fact and owner: the land's material per preset and renderer, `src/runtime/world/world_terrain.gd`; new row when built.

From the old-GPU hardening plan (docs/plan/hardening-old-gpus-draft.md, section 10, ticket T3); goal row "Old GPUs" in docs/plan/goals.md; the lowest bar is ADR 0292.

## Acceptance

- On Compatibility and on Minimum no land material uses `world_terrain`'s full body (a check on what is bound).
- The land meets the rooms' floors without a visible height step; water stands at its level.
- The user passes the look on pictures of three places (open land, a coast, mountains).

## Validation

A rule test on the bound material per preset and renderer; test_shader_inputs with the plain land under 8; off-screen pictures of three places for the user; quick gate.

## Decisions and evidence

- Decided (the user, 2026-12-09, ADR 0298): the look, flat class colours with relief light: "Sounds ok", judged on pictures. Compatibility on the bar Mac: "Land shader goes to separate session, i hope we will resolve the 16 limitation there": this ticket belongs to the land shader's session, with PERF.15 and PERF.62.
- Lands after PERF.15's placer or with it: both replace the land's on-screen body.

## Handoff / resume

Updated: 2026-12-09 CET
Commit: none
Implemented: nothing; filed from the plan's draft text
Validation: none
Next action: the land shader's session takes it; a prototype picture set of three places
Blockers / unverified: PERF.15 not landed

## Decision (the user, 2026-12-17)

Asked whether the plain land shader is still wanted now that every shader variant is within the 16 texture inputs (PERF.15 and PERF.62
closed 2026-12-10), the user chose "Drop it". Superseded by PERF.15 and PERF.62: old GPUs use the normal land shader within the limit.
