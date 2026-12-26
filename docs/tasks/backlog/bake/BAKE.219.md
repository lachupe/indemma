---
id: "BAKE.219"
kind: "bake"
status: "open"
priority: "P1"
area: "bake"
renamed_from: []
owner: "Bake"
verification: {"measurement": "land_extras, coarse_bodies in step 5's clock falls with equal output"}
topic_plan: "self"
fast_check: "tests/test_gem_fronts.py"
deep_check: "old and new pass on the shipped edge table, equal bytes"
implementers: ["Bake", "af654083-97a6-5dbc-ba28-41be259894a9"]
stage: "handed-over"
branch: "perf/coarse-copy-1226@8cb689a7f39f2c5d6091b79b830ef56cf4a1967e"
worktree: "mume3d-coarse-copy"
stage_note: "Reviewed (LAND), rented landing gate PASSED, 34 modules. Needs a bake (step 5's code). 29.5 to 18.2 s, equal output on the shipped edge table."
assignment: {"session": "af654083-97a6-5dbc-ba28-41be259894a9", "name": "Bake", "machine": "archalpha", "worktree": "mume3d-coarse-copy", "branch": "perf/coarse-copy-1226@8cb689a7f39f2c5d6091b79b830ef56cf4a1967e", "started": "2026-12-26T16:17:29Z"}
---

# BAKE.219 — Step 5: the coarse bodies copy the whole edge table to the last value, 8 of its 25 to 48 seconds
## Goal and scope

Request: the user, 2026-12-25: "work on raw power - less tests, faster tests, more stable tests. Raw performance of the baking."
Outcome: `coarse_bodies.extras()` (step 5, lap `land_extras, coarse_bodies`, 25 to 48 s at one core in the bakes of 12-25 and 12-26) no longer
deep copies the whole edge table; it copies the records and portals it writes. Its output keeps its bytes.

Fact and owner: none changes.

## Acceptance

- Marks, masses, ridges, report and the marked table equal the old ones on the shipped edge table; the caller's table is not changed.

## Validation

Fast: tests/test_gem_fronts.py. Deep: `coarse.py` (storage/bake-review-1221/bake-219) on the shipped edge table and floors.

## Decisions and evidence

2026-12-26, arch, load 8 to 9: 29.5 s old, 18.2 s new. Marked table 6b42b80c7acfc9c2, masses 578e9437c54bafa1 and ridges 94da1a98e5a37311 in both.
Of the rest 8.7 s are the desolation records, read back while the map, readings and words stay the same, and about 5 s writing and reading the
marked table again only to take its marks (`world_bake.hand_over()`).

## Handoff / resume

Implemented: perf/coarse-copy-1226. Next action: review, landing gate, hand over for the next bake (the code of step 5 changes).
