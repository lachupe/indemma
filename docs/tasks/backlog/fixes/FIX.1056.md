---
id: "FIX.1056"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed 2026-12-10; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
landed: "a9205338bbbd 2026-12-10"
---

# FIX.1056 — ground_jobs_stress_smoke: no room of level 0 in the box round 4657 has a road width in the baked ground table (after pkg16's layout through the store?)
## Goal and scope

tests/ground_jobs_stress_smoke.gd (nightly): with FIX.1044's fix (fix/bind-relay) it gets past the stale `_sensitive`
and fails its precondition: "the box round 4657 holds 1603 rooms of level 0: 0 with roads, 90 painted apart,
17 footprints". It counts GroundTable.roads rows that are not Color(0,0,0,0): none in a 1603-room box. Either the road
widths no longer reach the ground table since pkg16bake (layout through the store, no layout.json; grounds now from
row files) -- then roads are not drawn on the land -- or the box holds no road. On main the test stops earlier on
`_sensitive` (FIX.1044).

Fact and owner: the land's roads -> the baked ground records (tools/facts.py who road).

## Acceptance

- The ground table carries road widths where the bake lays roads (a rule test: some room with a road in the bake has a
  non-zero width in GroundTable.roads); ground_jobs_stress_smoke green.

## Validation

ground_jobs_stress_smoke, ground_build_smoke, road_facts_smoke.

## Decisions and evidence

Probe on main 2026-12-10: the bake and the game are fine. layout.var holds 4015 ground rows with "tw"; the game's
GroundTable has 3437 level-0 rows with a road width, 416 of the 1603 in the box round 4657. The test's table had none
because GroundInput.of(catalogue, layout) read the road offsets from the layout it was given but built its table with
GroundTable.of(catalogue), which read catalogue.layout: before LayoutPipeline.commit() those are two layouts, and the
test asked before commit. The game's loader (BakedMapLoad) passes the catalogue's own layout, so it never showed.
Fix: GroundTable.of(catalogue, layout) builds from the layout it is handed; one layout for the whole input.

Second half (2026-12-10, after pkg19): the table still had no roads because the test laid the map with the bake's
pipeline (LayoutPipeline.load()), whose layout holds no baked ground records ("GroundHeight: the baked layout holds
no ground records"), and read it with the game's readers (FIX.1034's class). The test now opens the map as the game
does (BakedMapLoad.open_map() with ground_prep = GroundInput.of), as ground_build_smoke does. Green alone.

## Handoff / resume

Updated: 2026-12-10 CET
Commit: fix/ground-one-layout
Implemented: GroundTable.of takes the layout
Validation: red: <storage>/tmp/hunt/br1/ground_jobs_stress_smoke.log
Next action: lands with the bug-fix batch.
Blockers / unverified: none (roads draw: 3437 rows)

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (a9205338bb 2026-12-10 ground_jobs_stress_smoke opens the baked map as the game does); not re-verified by picture.
