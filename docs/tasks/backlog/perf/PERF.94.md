---
id: "PERF.94"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.94 — Side dressing's tree pull reads the baked field: delete SideFalloff's port of the shader's edge pull
## Goal and scope

Side dressing (side_dress.gd and SideFalloff) still finds a wood's soft side, its edge kind and the pull's falloff by a
GDScript port of the land shader's `cover_edge_pull()`, reading CoverCells' base image with the shader's wander and edge
noise. PERF.15's CoverPlan slice moved the near cover pieces onto the baked ground field; the trees' pull is the last port
of the shader in the game. The bake writes the pull (share and edge kind) into the ground field, the shader and SideFalloff
read it, and the port is deleted.

Fact and owner: the edge pull at a point; owner bake/cover_field.py (new row in docs/contracts/facts.json).

## Acceptance

- No GDScript computes the edge pull: SideFalloff.pull(), wander() and edge_noise() are gone; a rule test forbids them.
- Trees thin toward a soft side as they do now (same band per edge kind, same keep()), from the field.

## Validation

side_falloff_smoke, cover_plan_smoke, tests/test_cover_field.py; quick_gate; needs a bake.

## Decisions and evidence

Left out of the CoverPlan slice (feat/cover-plan-field, 2026-12-10) to keep it one problem long.

## Handoff / resume

Updated: 2026-12-10
Commit: none
Implemented: nothing yet
Validation: none
Next action: add the pull to the ground field's pictures and read it in SideFalloff
Blockers / unverified: lands after PERF.15's CoverPlan slice
