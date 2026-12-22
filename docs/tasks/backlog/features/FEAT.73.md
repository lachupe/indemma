---
id: "FEAT.73"
kind: "feature"
status: "superseded"
priority: "P1"
area: "geometry/height-field"
legacy_id: "FEAT.73"
owner: "unassigned"
closed: "2026-10-26"
---

# FEAT.73 — Miniatures: one seat per miniature, held by the stage, a wandering edge, the client reading it
## Goal and scope

**Superseded by FEAT.118 (the user, 2026-10-26):** "mark FEAT.73's seat plan superseded". The miniatures study
(docs/tasks/archive/space-model/miniatures-2026-10-26.md) found that one flat seat per miniature cannot take steep footprints or
rooms on several levels: the square blocks and boulder walls of A Steep Slope. Every miniature room that does not stand
over another becomes a room of the bake at its own floor instead (FEAT.118 P1-P3). This record's root causes R1-R5 and
its measurements still stand as evidence.

The user, 2026-10-21: "when do we fix the miniatures? And how", then "write it down as todo for miniatures". The plan below
comes from an advisory read of main 607a1be20 (Fable 5.1, read-only), which the coordinator checked.

Why miniatures look wrong now (root causes, not symptoms):

- **R1. The seat is "whole cells at one level".** found.json gives a footprint as cells, and world_bake.py `laid()` sets every
  texel of them to one level. No edge line exists in the data, so the square edge is built in. That breaks K6 (nothing natural
  on a cell line) and "straight edges are for built things": a village's houses are built, its ground is not.
- **R2. Four owners decide the seat, none is the authority:**
  - the bake's `laid()` (`SEAT_LIMIT` 4.6);
  - the old solve's `surface_bake.miniature_terraces()` and its built plates, a terrace wandering `TERRACE_WANDER` 2.4, lost
    once the stage rewrites the land;
  - the stage's `FOOTPRINT_CELLS` hold in planes_faces.py, a soft `W_SIDE` target that gives way to rooms, side facts and
    catalogue walls, so the membrane flows over the rooms there;
  - the client's `LocalSpaceRoot.seated_space()`, which retests `SEAT_LIMIT` on the drawn land, and
    `GroundEdges.room_foot_gap()`, which reads a scalar `space.land`.
- **R3. The stage does not know a miniature is a thing.** room_planes.py solves per room. A nested room such as 8236 has no
  points of its own, and the side facts never see the seat.
- **R4. FEAT.71 makes 8236's square on purpose.** In massifs.py the `square = nested or small` rule gives a nested camp a
  square terrace cut on every edge.
- **R5. The client patches of MAPEDIT.27 and MAPEDIT.30 are not on main.** `LayoutLand.settled_heights()`, `edge_caps` and
  `ROOM_CAP_DROP` exist in no file, yet both records say needs-verification. The coordinator checked this on 2026-10-21: only
  a comment in ground_edges.gd still names them.

The target: one datum, the seat.

- **A node in room_planes.py.** A standing miniature's seat is one flat plane there. It shares sides with its anchor's way in
  and with every room its ways cross. It is solved together with the words and the side facts, and the stage holds its points
  hard as a stand area (K2), never at `W_SIDE`.
- **Outline.** The footprint rect wandered by the plate noise (`surface_bake.plate_sd()`, `TERRACE_WANDER`). Built ground (a
  city or a stated ground) stays near straight.
- **Edge.** A graded skirt by default, under the cone of 1.5 a unit. A cut face (`make_cut()`) along the wandering outline
  where a strong wall fact faces the seat or the seat lies in a massif. Never a cut across a walked side or over water.
- **Ownership.** The stage owns every height inside and around the seat. The client reads the seat's plane and outline from
  the world: `build_ground()` stays off for standing miniatures, `seated_space()` and the client's `SEAT_LIMIT` go, and
  `room_foot_gap()`, `footprint_level()` and `SoilSkirt` read the baked seat.
- **Massifs.** A seat inside a massif is a plateau like any room: square only for built terrain, not for every nested room.
- **Portal caves.** They keep the 2026-10-16 rule: the mouth cell is a pad, with no plate over the cave.

When: next in the height-field work, before migration step 5 (docs/tasks/archive/height-field/MIGRATION-2026-10-20.md). Step 5 makes
`laid()` only a first guess, and today `laid()` is the seat's only source. Step 6's K2 and K6 cannot pass at seats without
this, so K8 is defined here and checked with K1-K7. Nothing blocks it: full5-full7 and FEAT.71 are on main.

## Acceptance

Four packages, each one fresh session, each landed on its own:

- **P1. The seat as one datum** (room_planes.py, the footprint hold in planes_faces.py; world_bake keeps `laid()` as the
  first guess):
  - a seats census in tools/shape_checks.py: every member room's floor within 0.05 of its seat;
  - land over a footprint higher than the seat + 0.3: 0 (MAPEDIT.30's `drawn_over()` counted 114 rooms in 80 miniatures);
  - side facts unmet because of footprints: 27 -> 0.

  Closes the height half of FEAT.49, and MAPEDIT.27.
- **P2. The seat's edge** (outline noise, the skirt by the cone, the cut by a fact or a massif; massifs.py's square rule):
  - K6 affinity at seat edges: steep points within 0.5 of a cell line at or under the uniform 37.5% (today about 100%);
  - `line_faces` at seats: 0;
  - before/after captures of 8236/8211, 13789, 3934 and 17787.

  Closes FEAT.49's skirt, FEAT.71's square terrace, MAPEDIT.30's straight-plate follow-up and FIX.111.
- **P3. The client reads the seat** (local_space_root.gd, ground_edges.gd, terrain_facts.gd, soil_skirt.gd,
  `map_layout.footprint_level()` from the world):
  - miniature_ground_smoke `drawn_over`: 0, except KNOWN_OVER;
  - ground_edges_smoke's 3 straight room|foot joins: wandering;
  - world_surface_smoke's "land under a room is its floor" contract: no longer narrowed.

  Closes MAPEDIT.27/30's verification, FIX.92's picks near a footprint, and FIX.12's land part.
- **P4. K8 and the squeeze queue:**
  - K8 in the bake (a failure stops it) and in the nightly: P1's two numbers and P2's affinity;
  - then the open squeezes as one layout batch on the new seat: MAPEDIT.32/58 (the Small Hut), .50, .65, TODO 2.24 and 1.4;
  - K8 holds over the whole map after the batch's bake, and each place is captured.

## Validation

Each package bakes on the desktop with the release script (storage/height-field/release_*.sh pattern, `ssh arch`, up to 12
Godots) and reports its numbers against the release bake before it. That is 968d9904 for P1. The suite must show no new reds
against that bake's red list. Captures are off-screen, on the desktop.

## Decisions and evidence

Decisions for the user, asked one at a time when their package needs them. The recommendation is first:

1. **Drop before a cut** (P2): a skirt up to a 4-unit drop, a cut above that or where the words or a massif say so. At
   miniature scale a 1.5-unit step is already a cliff to the figures inside.
2. **Flat seats for big footprints** (P2): keep them flat now (the 2026-10-18 decision), measure, and revisit with captures.
   The other choice is a gentle tilt, at most 0.06, for seats over 2x2 cells.
3. **Discovery** (P3): accept that an unentered miniature shows as a terrace in the land; its classes and colours stay hidden
   (`SettledLand.drawn_classes()`). Record it against the F7 wording in the decisions file.
4. **Portal caves** (P1): make the one-cell-mouth rule general for the other 35 portal caves.

Risk: P1 edits planes_faces.py, so no other stage branch may be open on that file while it runs.

## Handoff / resume

Updated: 2026-10-26
Commit: none (record only)
Implemented: nothing yet
Validation: none
Next action: none (superseded by FEAT.118)
Blockers / unverified: R5 is checked; R1-R4 are from the advisory's reading of the code
Proposed TODO / changelog text: none until P1 lands
