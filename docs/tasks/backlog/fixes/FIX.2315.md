---
id: "FIX.2315"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"test": "test_way_records_contract.py, way_records_smoke, way_object_smoke"}
topic_plan: "self"
fast_check: "test_way_records_contract.py"
deep_check: "landing gate"
track: "Bugfixing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "in-progress"
branch: "fix/land-bake-d-0101"
worktree: "mume3d-bf-2490"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2490", "branch": "fix/land-bake-d-0101", "started": "2027-01-01T09:28:19Z"}
---

# FIX.2315 — Small faults of ways and doors found by reading, none seen in play today
## Goal and scope

Request: found 2026-12-29 by the House kit partner (HKP-P3J-3, P3J-4, P3L-2 to P3L-5, storage/topics/house-kit-proofread-1229/findings.md); by reading, latent by its own counts.
Outcome: each finding is cured or answered here with its reason; code nobody calls (hang_way_door, arch_leaf_of_lid, hang_way_leaf) is deleted.
Depends on: none
Constraints: known_ways.gd, way_records.gd and doorway_openings.gd are shared with the bake: goes with a bake.

## Acceptance

- Each of the six findings has a line here: cured with a test, or why not.

## Validation

Test: test_way_records_contract.py, way_records_smoke and way_object_smoke. Independent review 383 on 2027-01-01 (storage/topics/bugfixing-1230/review-392-397.md); a picture of a field gate swung open after the bake.

## Decisions and evidence

All six hold on today's code and are cured on fix/way-faults-0101 @ 38692b693a (in fix/land-bake-d-0101, waits for the next bake):

- P3J-3, code nobody calls: hang_way_door, hang_way_leaf, arch_leaf_of_lid and what only they used are gone; test_way_records_contract.py keeps them out.
- P3J-4, an iron gate without its model: way_object.gd asks WayLid.bars_mesh() first; way_object_smoke stages the missing bars.
- P3L-2, KnownWays.roads dropped a room's own arm behind a borrowed one: the order no longer matters; way_records_smoke. Three rooms had the order, none looked different.
- P3L-3, WayRecords.encode() left out in_passage and the arrival offset of an arrow down: written now; only tests call it, no baked record changes.
- P3L-4, side_hangs_own_gate() asked a face by its direction only: it asks as side_row() does; way_records_smoke. No face of the map was wrong.
- P3L-5, a swung field or palisade gate reserved its floor like a slab: its reach follows the swing now; way_object_smoke. 328 gates, 320 reserved too little.

## Handoff / resume

Updated: 2027-01-01 (CET)
Next action: the next bake, then close
