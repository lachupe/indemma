---
id: "FIX.1056"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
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

## Handoff / resume

Updated: 2026-12-10 CET
Commit: none
Implemented: nothing
Validation: red: <storage>/tmp/hunt/br1/ground_jobs_stress_smoke.log
Next action: count GroundTable.roads over the whole map on main; if zero, find where pkg16 dropped them.
Blockers / unverified: whether roads still draw in the game
