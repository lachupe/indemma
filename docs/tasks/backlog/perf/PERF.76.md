---
id: "PERF.76"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.76 — Planes and faces follow the 8-cell tile decision (ADR 0261): stage 2 redoes what the ledges touch, not 59 of 62 tiles
## Goal and scope

The user, 2026-12-09: "I thought we said we want to spit this into 8x8 room max or something".

ADR 0261 (the user, 2026-12-05) made the land tiles 8 cells with 4 of overlap; the surface solve and the paint step follow it
(2,263 paint tiles). The planes and faces stage has its own tiling: 62 tiles over the whole map, and a changed ledge course
dirties every tile within `bake/planes_keep.py` MARGIN_CELLS (32 cells). Release stage 2 (the ledges notched) therefore marked
59 of 62 tiles dirty for 41 ledge courses and replayed 3: the rule of `bake/tile_pieces.py` works as written and saves nothing.
The same coarse tiles keep the tile solve at 2.7 cores of 12.

Wanted: planes and faces solved in pieces small enough that a ledge course, a moved room or a hand edit dirties its
neighbourhood only ("we expect the blast radius of changes to be rational and small"), either under ADR 0261's tile size or with
the reason it cannot be recorded here (its features are long: water reaches, cliffs, banks). First step: read why the stage kept
its own tiling and what the 32-cell margin stands for.

Owned paths: `bake/planes_keep.py`, `bake/planes_faces.py`, `bake/tile_pieces.py`, `bake/touched.py`.

Fact and owner: none new; the planes stage stays the one owner of its records.

## Acceptance

- Stage 2 of a release bake solves only the planes pieces a ledge course touches; the count is reported in the step log.
- A one-room hand edit dirties a bounded number of planes pieces, stated in this ticket.
- The baked planes and faces are the same within the verify's tolerances before and after (one cold bake compared with `bake/tools/compare.py`).

## Validation

The Python tests of the touched modules; one cold and one warm release bake as the proof (COORDINATOR.md R3: lands alone); timings warn, never fail.

## Decisions and evidence

Evidence: the release bake of package huntbake, 2026-12-09 on the test machine (12 cores, 30 GB): step logs `<storage>/bake-logs/20261209-182545-world` (first run, 48 min) and `<storage>/bake-logs/20261209-192609-world` (the resume, inputs unchanged). Stage 2: "59 of 62 tiles dirty (ledge 59), 3 replayed from planes.land"; "tiles 109.0s x2.7". Belongs to the bake reshaping (FEAT.517). Related: PERF.77, PERF.79.

## Handoff / resume

Updated: 2026-12-09
Commit: none
Implemented: nothing
Validation: none
Next action: read why the planes stage kept its own tiling
Blockers / unverified: none
