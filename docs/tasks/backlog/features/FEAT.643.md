---
id: "FEAT.643"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"test": "the contract in test_land_mask finds no raw masked write of the land and each moved pass makes no needle on made-up land"}
topic_plan: "self"
fast_check: "PYTHONPATH=tests python3 -m unittest test_land_mask"
deep_check: "the next land bake counts no needle added beside rooms by a step of the join"
stage: "in-progress"
branch: "fix/one-land-writer-0101"
worktree: "mume3d-bf-1400"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1400", "branch": "fix/one-land-writer-0101", "started": "2027-01-01T14:46:34Z"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "Opus reviewer, review 421 (independent, read only)", "model": "opus", "day": "2027-01-01", "sha": "c5f68ef198", "verdict": "land", "check": ["test_land_mask.py", "test_land_stages.py", "test_abrupt_face.py", "test_canyon_walls.py"], "remaining": "the next bake's count that no stage adds a needle or a pit", "source": "storage/topics/bugfixing-1230/review-392-397.md, Review 421", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
---

# FEAT.643 — Move the remaining raw masked land writes onto land_mask.write() and delete the ratchet
## Goal and scope

Request: BAKE.123 needles (the user: "would be great to find what leads to the needles. This points to some mistake or issue with
calculation"; "The needles got to be fixed though"); the coordinator, 2026-12-16: move the raw masked writes the ratchet holds onto
land_mask.write() and delete the ratchet (the user's rule, 12-05: rip out, no staged migrations).
Outcome: no bake module writes the land through a raw mask; bake/shared/land_mask.py write() is the one way; tests/land_mask_ratchet.json
is deleted and tests/test_land_mask.py's contract allows none.
Depends on: BAKE.123 needles slice (feat/517-mask-needles-1216: land_mask.py, the surface and water passes)
Constraints: fact land.masked_write (owner bake/shared/land_mask.py:write); bake/shared/needles.py owns the word.

Fact and owner: land.masked_write, bake/shared/land_mask.py:write (add each moved writer to the row's readers).

The writes the ratchet holds (paths under bake/): edges/door_sites.py, land/hand.py, land/pits.py, land_fixture.py,
planes/abrupt_face.py, planes/building_fronts.py, planes/massifs.py (2), planes/mouth_grid.py, planes/mouth_held.py,
planes/mouth_land.py (2), planes/planes_faces.py (2), planes/planes_join.py, planes/word_cliffs.py (2), side_pieces/side_land.py (2),
straight_faces.py, water/fall_cliff.py, water/outlines.py, water/wade.py, and the windows' whole-core copies of land already written
through write() (water/water_bake.py 2, water/water_verdict.py 1). The pattern also catches dict writes in inputs/regions.py (2),
layout_rooms/layout_emit.py and a docstring in surface/land_heights.py: tighten the contract's pattern so it sees only the land grid.

## Acceptance

- Every listed writer puts its heights through land_mask.write() (held points and bounds as the pass means them), or is shown not to be a
  masked write of the land and the contract no longer counts it.
- tests/land_mask_ratchet.json is gone; the contract test forbids any raw masked write.
- After a land bake, no stage adds a needle or a pit (bake/shared/needles.py spikes()) that the stage before did not have.

## Validation

tests/test_land_mask.py (contract with no ratchet; one made-up case per moved stage where it can run without the map); the land bake's
needle count compared with the BAKE.123 slice's bake.

## Decisions and evidence

- Filed by the BAKE.123 needles worker at the coordinator's ask; storage/branch-review-1216/d-517-notes.md.

## Handoff / resume

Updated: 2026-12-16 CET
Commit: none
Implemented: nothing
Validation: none
Next action: land feat/517-mask-needles-1216, then move the planes stages' writes first
Blockers / unverified: none

## Refresh 2026-12-22

Its first step is done: the needles branch is on main (508bbc4cb4, 2026-12-16). Next: the raw writes of the planes stages, by the list in tests/land_mask_ratchet.json. PERF.166 (masked land writes) is changing land_mask.py now; start after it.

## Note 2027-01-01

2027-01-01, the user: "land directly, not through the one module that should do all land writing. Make sure to check for similar errors in the code, this is a good catch." Measured on the shipped world: 791 needles and 266 pits over 1.0, 955 of them with no cut beside them, about 255 in or beside rooms, the largest 6.75. The contract's pattern misses about 12 more writers that write the land through a view under another name (bridges, docks, gem beds, channels, a side's put-back). Worked on in fix/one-land-writer-0101 for the next bake.

## Note 2027-01-01

Reviews 408 and 409 (1 Jan 2027): land the code, keep the ticket open. Two faults of the first version mended with tests (a raised shore point under its own sheet, a held face beside a mouth's land). In a trial the banks' own height rule leaves a few needles and pits (3 and 4 in 48800 raised points); mouth_land still adds 16 and 2. Count all steps in the next land bake (spikes_added in the join's report) before closing.

## Note 2027-01-01

Causes found (1 Jan 2027, storage o17-land-writers/source/CAUSES.md): of 430 lone points beside rooms in the shipped land 128 are wall points a tile held one by one, 113 free tile land, 66 steps and cliffs written raw (mended by the one writer, at most 54), 60 later join steps, 58 the join's first put-back of walls that a later cliff covers (mended at 1781eb1991), 5 the surface. Left: the cave mouths' skirt over the strip's edge row, the tiles' held wall points.

## Independent review 2027-01-01 · c5f68ef198 · Opus reviewer, review 421 (independent, read only)

- reviewer: Opus reviewer, review 421 (independent, read only)
- model: opus
- day: 2027-01-01
- sha: c5f68ef198
- verdict: land
- check: test_land_mask.py, test_land_stages.py, test_abrupt_face.py, test_canyon_walls.py
- remaining: the next bake's count that no stage adds a needle or a pit
- source: storage/topics/bugfixing-1230/review-392-397.md, Review 421
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
