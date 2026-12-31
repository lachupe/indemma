---
id: "FIX.2463"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "6f05406a-8f1e-50de-9ca7-a08a71901553"
track: "House kit"
verification: {"scenario": "In room 105227 and along Rivendell's garden path after the bake, house fronts are level and as long as their houses; tests/test_wall_owners.py passes on that world"}
topic_plan: "self"
fast_check: "tests/test_wall_owners.py"
deep_check: "python3 -m bake.tools.house_walls_census on the baked world"
stage: "handed-over"
branch: "fix/2463-garden-path-1231@06155d8c082c028faefcb654471ee659775998fe"
worktree: "mume3d-rv-vineyard-30"
stage_note: "For the bake AFTER bake1231; run tests.test_wall_owners on bake1231's finished world before landing."
assignment: {"session": "6f05406a-8f1e-50de-9ca7-a08a71901553", "name": "6f05406a-8f1e-50de-9ca7-a08a71901553", "machine": "archalpha", "worktree": "mume3d-rv-vineyard-30", "branch": "fix/2463-garden-path-1231@06155d8c082c028faefcb654471ee659775998fe", "started": "2026-12-31T11:16:39Z"}
implementers: ["6f05406a-8f1e-50de-9ca7-a08a71901553"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "f0d799a23bcf", "verdict": "land", "source": "<storage>/reviews-1230/review-2463-garden-path.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
---

# FIX.2463 — House walls stepping down Rivendell's garden path belong to no house
## Goal and scope

Request: the user, 2026-12-31, with a picture from the garden path in Rivendell (105227): "And this. We developed house kit to avoid this zigzag walls going down hill. But not in this case, apparently. What is it? Is it a fence out of the city walls? is it a wall? If it is a wall, part of WHICH house is it? If it is a house, WHY does it have a zigzag walls, where is the foundation?"
Outcome: a door in an open room's side no longer makes that whole side a stone wall. The wall is as long as the house behind the door, level, with its foot in the ground; the rest of the side wears the land. Not in it: planned houses behind the 14 fronts of 101330-101336, and 105212 east.
Depends on: none
Constraints: ADR 0505 (who owns a side); no new use of the old wall kits

Fact and owner: `side.house_wall_owner`, `bake/side_pieces/wall_owners.py`

## Acceptance

- In 105227 and along the garden path, house walls are level and no longer than their house.
- Every house wall on an outdoor side has an owner, or is listed in `tests/house_walls_ratchet.json`, which may only shrink.
- The Grey Havens and Bree keep their walls as they are.

## Validation

`tests/test_wall_owners.py` and `tests/test_side_portals.py`; on the baked world `python3 -m bake.tools.house_walls_census`. After the bake look at 105227, 8045 south, 18146 west, 101331 north and south, 101332.

## Decisions and evidence

Measurements, the sides that change and the answers to the review: `<storage>/topics/raised-decks-2457/fronts-2463/` (`SIDES.md`, `REVIEW-ANSWERS.md`). Review: `<storage>/topics/bree-check-1231/REVIEW-2463.md`.

## Handoff / resume

Updated: 2026-12-31
Commit: 06155d8c082c028faefcb654471ee659775998fe on fix/2463-garden-path-1231
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: written, reviewed, review fixes in
Validation: landing gate PASSED in 48 s with --base=446232704f (36 Python modules, 2 of 2 Godot); not baked, no picture
Next action: the coordinator lands it with the bake after bake1231, after tests.test_wall_owners on the finished bake1231 world
Blockers / unverified: the look of the new fronts; 101330-101336 have no house behind their fronts

## What stands there, measured

Picture: storage/topics/raised-decks-2457/user-1231-stepped-walls.webp (first person from 105221, looking east). The gabled house is Finglorion's Hidden Workshop 105252, a building of its own. The stepped wall to its right is side rest:east/105227#0: the closed east side of the garden path 105227 (Path towards the Northern Part of Elrond's Home). 15 height steps over 16 bays of the kit rivendell (bay-plain), about 0.57 lower every 4 m, 8.5 m in all, over 64 m. No room and no building stands behind it. No house plan, no foundation, no roof: it is a room side dressed in house pieces, one bay at a time, each seated on the sloping ground. The path's words: "A narrow path curves itself around larger bushes, groups of trees and statues made of white marble". readings.json already calls it outdoor under the open sky (FEAT.763, 2026-12-24). MUME's flag INDOORS stands in the baked frame row; that this flag chose the walls is likely, not traced. FEAT.763 then sloped the ground under it, as the user asked. Census on the baked world (storage/topics/raised-decks-2457/stepped_walls.py, stepped-walls.json): 2387 sides wear house bays, 9 have two or more steps going one way along a run, 8 of them in Rivendell. Five have no building room on them: 101335 east (vineyard lane, 13.1 m), 105227 west (9.0 m), 105227 east (8.5 m), 8044 east (2.3 m), 104152 west (0.6 m). Limit: a run that goes up and down is not counted. Principles missed: ADR 0501/0505 and house-kit-track (one plan, one datum, foundation measured, then walls); city-house-implementation: a slope steps the FOUNDATION. The migration counted old pieces replaced side by side and never asked whether a house stands there. Proposal: (1) 105227 east: no wall, planting, trees and white statues from its words on the bank. (2) 105227 west: only the real houses beside it keep walls, each level, on its own foundation; garden between them. (3) 101335 east: check against the vineyard frontage already prepared. (4) 8044, 104152: read, then the same choice. (5) A check before every bake: house bays only on a side of a building with a plan, and never two base heights in one run. Needs a bake for (1) to (4); nothing changed yet.

## Correction: the cause

The walls come from a hand line, not from MUME's INDOORS flag: data/overlays/layout_hand.json states wall_kit rivendell_wall on 105227. The flag was only a guess in the first note. The same kit was given to seven other open yard and path rooms of Rivendell by tools/place_by_hand/rivendell_open_walls.json (FEAT.633, 2026-12-26), to replace the legacy elven walls. Whether their walls stand on buildings is part of this ticket's check.

## Cause, second correction (31 Dec, 11:15)

The hand wall_kit line gives the look and makes 105227 count as a building; the LENGTH comes from boundary.local_boundary: a door in an open room answers stone for the whole side. MAPEDIT.1641 (side_frames.wears_the_houses_wall, a front ends with its house) misses rooms that count as a building and houses in a space of their own. 15 such fronts on the whole map, all in Rivendell. Audit: storage/topics/bree-check-1231/rivendell/REPORT.md.

## Worker state 2026-12-31

Branch fix/2463-garden-path-1231 @ 28fba1eee5 pushed, out for review (lead, House Kit New for 3 same-space sides, Reviews). Rule: bake/side_pieces/wall_owners.py. Not baked, not seen in the game. Separate and open: 105212 east, 28 m stepped wall with no house behind it.

## Independent review 2026-12-31 · 28fba1eee5 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 28fba1eee5
- verdict: land
- check: test_wall_owners.py
- source: <storage>/reviews-1230/review-2463-garden-path.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-31 · 9a599cea59 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 9a599cea59
- verdict: land
- check: test_wall_owners.py
- source: <storage>/reviews-1230/review-2463-garden-path.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## The user on the sides beside a house

The user, 2026-12-31, to Hause Kit Worker: "There should be either fence, palisade or city wall - some humaine side blocking entrance visually, if ther eis none. Thats it". Done @ 6cf222f3247b21178dbaa6422d9f111617d28048: past a house front the side is closed by what its words or a hand line name, else by a fence, never bushes alone. In Rivendell: 105227 east and west, 101330, 101331, 101332, 101335, 101336, 8045 south. Bree, Grey Havens and the path over the Bruinen: 0 sides changed. Only sides beside a house front; closed sides elsewhere are as before (open: whether the user means every settled place).

## Repairs after the lead's checks, 31 December 2026

Branch at 905fdcffb1. The front at 8045 south carries the house wall of balcony 18144 (32 m); 105212 east has the low garden wall in place of 28 m of house wall; the fence beside a front gives way to water, a closing drop and barriers the words name. Remaining Rivendell groups: <storage>/topics/raised-decks-2457/fronts-2463/REMAINING.md. Not baked, no pictures. Before landing run tests.test_wall_owners on the finished bake1231 world.

## Independent review 2026-12-31 · 905fdcffb1d5 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 905fdcffb1d5
- verdict: land
- source: <storage>/reviews-1230/review-2463-garden-path.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-31 · f0d799a23bcf · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: f0d799a23bcf
- verdict: land
- source: <storage>/reviews-1230/review-2463-garden-path.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Handover 2026-12-31

fix/2463-garden-path-1231 @ f0d799a23b replaces 06155d8c08. Review: land. In a trial on the bake of 13:34 the branch brings no new faulty side and mends 21; only Rivendell and the path over the Bruinen change. Open: after bake1231b has landed merge main, repeat the trial, cut the first wall record once on that world and list the sides that were faulty before, gate, landing in the next bake. Handover in <storage>/topics/raised-decks-2457/HANDOVER-1231.md.
