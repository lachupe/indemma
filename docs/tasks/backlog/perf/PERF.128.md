---
id: "PERF.128"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "The tour counts 0 mesh copies and 0 far-level builds at run time", "visual": "The same views look the same before and after"}
topic_plan: "docs/plan/loading-track.md"
fast_check: "A contract check forbids runtime far-level builds and mesh copies for models"
deep_check: "The perf tour before and after and pictures of the Dwarven Halls and Bree views"
---

# PERF.128 — Ready meshes from the bake: far LODs and mirrored, boxed and re-looked kit meshes stored in the packs
## Goal and scope

Request: the user, 2026-12-16: "Slow loading of the walls is still an immense issue. And sometimes models." and "Kits, walls, some of the most used models should be preloaded always. Before we release the game as "ready to be played"." The proposal naming this ticket was accepted: "Sounds good, file tickets (see new methods), start first tickets". All four quotes: [the plan](../../../plan/loading-track.md). The user asked to "possibly even load and create ready static meshes" and that "construct, prepare and keep
models ready should work well even if memory gets swapped out".
Outcome: the meshes the game derives at run time today (far levels by FarLevels.with_levels, mesh copies by
GpuReadback.copy, the mirrored, boxed and re-looked kit pieces of WallPieces and ModelMeshes) are made in the bake and
stored in the packs as ready resources. The game loads them; it builds none.
Depends on: PERF.127 (the models cache holds them). Coordinate with PERF.105 (wall batches) and PERF.36 (room tiles).
Constraints: ADR 0404 item 4, ADR 0328 (the game reads binary only), ADR 0140 (workers do not bake; the coordinator's
package bakes it).

Fact and owner: the far levels' and derived meshes' fact rows (`tools/facts.py who far_levels`); the bake becomes the
one writer and the runtime builders are deleted.

## Acceptance

- In a tour, the COPIES line counts 0 mesh copies for models and FarLevels builds nothing at run time.
- `kit.mesh` and `readback.source` leave the long-frame owners near walls.
- The same rooms look the same before and after (pictures of the Dwarven Halls and Bree).
- A model evicted or swapped out comes back by a file read, without a far-level or copy build.

## Validation

- Fast: a contract check that forbids runtime calls to the far-level builder and GpuReadback.copy for models (ratchet 0).
- Deep: the perf tour before and after; pictures of the same views.

Capture rooms: local:85 local:117089

## Decisions and evidence

- Study section 3: far levels 5.7 ms median a model, 27 ms p95; copies 0.14 s for the top 95 % set.

## Handoff / resume

Updated: 2026-12-16 (CET)
Commit: ticket only (records/loading-1216)
Implemented: nothing yet
Validation: none
Next action: design the pack layout with the bake owner
Blockers / unverified: needs a coordinator bake to land

## Refresh 2026-12-22

PERF.127 (all models kept from Loading) and PERF.138 (far levels and copies made in Loading, a stop-gap) have both landed. This ticket replaces the worker of PERF.138: delete it in the same change.
