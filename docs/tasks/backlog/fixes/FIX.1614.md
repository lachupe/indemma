---
id: "FIX.1614"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
worker_size: "medium"
requests: ["MAPEDIT.1444"]
verification: {"test": "tests/test_fornost_cliff.py proves that no room or home of the town lies under the sewer"}
topic_plan: "self"
fast_check: "tests/test_fornost_cliff.py"
deep_check: "tests/waterfalls_smoke.gd, and pictures of the capture rooms after the bake"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit", "House kit worker, Fornost cliff"]
track: "House kit track"
user_word: {"quote": "IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.", "day": "2026-12-30", "source": "the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0)", "recorded_by": "6f05406a-8f1e-50de-9ca7-a08a71901553"}
closed: "2026-12-30"
---

# FIX.1614 — Two Fornost homes push their roofs through the sewer rooms over them (119733 under 4018, 119734 beside 4019 and 4020)
## Goal and scope

Request: the user, 24 Dec 2026: "how can they push though sewer ABOVE? If thats the western part, the sewer should be sort of west and above from the buildings. I.e. the city is below and to the east of the old castle"; then: "you are allowed to fix such things, report though". Found by the census of MAPEDIT.1444.
Outcome: a sheer cliff stands west of the town at 3851, 3852 and the garden 119733; the sewer 4018, 4019, 4020 lies inside it, west of and a storey over the pond 3852; the pond's stream falls out of a hole in the cliff; no home or town room lies under the sewer. The roofs are not trimmed, no model of the castle is made.
Depends on: 5d7952124a (the cliff in Fornost's `ring_course`, not on main yet).
Constraints: the exit 4020 down to 3852 stays; its grate stays hidden; 119733 stays a garden; the cliff is 91 m, "about a hundred yards straight up" (3851).

## Acceptance

- 4018, 4019 and 4020 lie west of 3852 and over it, joined to each other, with rock over and round them.
- No room and no home of the town lies under one of them.
- 3852 shows a stream out of a dark hole in the cliff, falling into the pond.
- The climb between 3852 and 4020 stands close beside that stream once the grate is found.
- 3851 and the street see the cliff to the west.

## Validation

tests/test_fornost_cliff.py (the places, the rock, nothing under the sewer, the stream); tests/waterfalls_smoke.gd (the hole in the rock's face); tests/test_ground_ways.py (the climb beside the stream).
tools/roofs_through_floors.py cannot prove this: it compares rooms of one frame, and both homes stand in frames of their own.
Capture rooms: 3852, 3851, 3862, 4020, 4019, 4018, 119733

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: 2026-12-24
Commit: 563523a3af on feat/fornost-cliff-1224
Implemented: the sewer in the cliff, the stream's hole in the rock's face, the climb 2.4 m beside it.
Validation: waterfalls_smoke passed on the rented machine at 563523a3af; the Python tests above pass; no gate run.
Next action: second look of the reviewer, then the bake and the pictures of the capture rooms.
Blockers / unverified: the hole in the cliff's own face and the climb beside it have not been seen in a picture.

## Cause

The sewer rooms 4018, 4019 and 4020 were placed by hand one storey over the ponds (FIX.78, layout_hand.json): level 1, cells (213,-12), (213,-11), (214,-11). The homes take no cell of the plan and stand at their front's side on level 0. 119733 (west of 3851) stands in the very cell under 4018, and its lid rises 3.15 to 4.35 m into that room. 119734 (north of 3852) stands beside 4020 and corner to corner with 4019, and its plot roof runs 0.36 m into them. `face_taken()` in bake/layout_py/layout_placement.py only sees a room in the home's cell when stairs join it to the front room, so the sewer never counts; and the roof of a home has no `capped` and no higher sides from the rooms around its stand, as a planned room has (tools/house_lab/past_walls.py, bake/edges/plots_beside.py `higher_sides`). Way to cure: give a home's stand the rooms over and beside it, so 119733 gets no roof over its garden (the room is open to the sky inside) and 119734 the roof that stops there. Found by the census of MAPEDIT.1444; nothing is built.

## The grate and the stream

4020: the stream "flows through an old, rusted grating at the eastern end of the tunnel". A climb laid beside a fall was moved a cell aside, 6.4 m north in this room. A climb beside a fall that comes out of a stated hole now stands 2.4 m aside (`HOLE_ASIDE`), so the grate and the hole lie side by side and the water does not run over the climber. Only 3852 states a hole; every other climb beside a fall stays where it was. To be looked at after the bake. The brown strip of cliff behind the garden is FIX.1656, the pond itself FIX.1652.

## Independent review 2026-12-24 · 563523a3af · House kit fresh reviewer, Fornost cliff

- reviewer: House kit fresh reviewer, Fornost cliff
- day: 2026-12-24
- sha: 563523a3af
- verdict: land
- check: waterfalls_smoke, ways_ends_smoke, test_fornost_cliff.py
- source: storage/topics/feat-633/review-43/claude-1221/review-fornost-cliff-1224.md
- recorded_by: 1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a

## Note 2026-12-29

The 91 m cliff west of Fornost's gate becomes 30 m on fix/reports-fornost-1229 (MAPEDIT.1728, the user: "Oww, this is way too high!"). 30 m is the builder's number; the sewer still lies in rock (test_fornost_cliff).

## House kit check 2026-12-30

Fix 563523a3af is on main. test_fornost_cliff passes on tonight's world and the review said land.

## Closed by the user, 2026-12-30

> IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.

Source: the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0). Recorded by 6f05406a-8f1e-50de-9ca7-a08a71901553.
