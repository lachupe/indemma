---
id: "PERF.94"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
closed: "2026-12-10"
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
Commit: perf/94-side-pull-field
Implemented: the ground field (version 3) carries a seventh picture, the pull share and its edge kind (bake/cover_field.py
edge_pull, the shader does not draw it). GroundFieldFile owns reading points (tile cache, point(), corners_of(), pull_at());
CoverPlan.read() and SideFalloff.Room.edge_at() both read through it. SideFalloff's pull(), wander() and edge_noise() are
deleted; it keeps the cell bits (edges_of, kind_of) and keep(). Fact row cover.edge_pull; tests/test_cover_bin_readers.py
forbids GDScript reading the shader's wander and grain constants.
Validation: tests/test_cover_field.py ThePull, side_falloff_smoke room_reads_the_field(), cover_plan_smoke; gate below.
Next action: land with a bake (every field tile redraws)
Blockers / unverified: none
