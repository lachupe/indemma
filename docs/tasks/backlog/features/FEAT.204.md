---
id: "FEAT.204"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.204 — Sides: the bake places sides where the found layout draws moved and halved rooms
## Goal and scope

The bake (coarse_bodies.load_world, side_compose, side_pieces) lays a room's sides where the client draws the room: at found.json's
`bake` positions and rects, not MMapper's cell. The farm court 110450 is the case: its north and south walls were baked a cell west and a
storey down, where MMapper has the room. Frozen until P2.2 (FEAT.67) lands; no pushes of this plumbing to branches others merge.

Area: bake/coarse_bodies.py, bake/side_compose.py, bake/side_pieces.py. Depends on: FEAT.67 P2.2. Owner: sides.

## Acceptance

- Every room's sides are laid at its found place in every bake pass (compose, pieces, checks): one place per room.
- T0, T7 and T8 stay at the bake without found places' count (0 on trial 8's land); the farm court 110450 is walled on all four sides where it is drawn.

## Validation

`python3 -m unittest tests.test_coarse_bodies tests.test_side_compose tests.test_side_pieces`; a trial bake to side pieces (T0-T9);
farm 110445/110450 before|after shots; `tools/quick_gate.sh --auto`.

## Decisions and evidence

- 2026-11-07: with found places (49bf37c19, ee99ecd7a) trial 9 stopped at side pieces: T7 22 "faces differ", T8 4, T0 1
  (arch:~/mume/storage/release-keep/trials/p18-trial-9). Reverted from the safe landing (land/sides-safe-1107 40a5aae94) and P1.8.
- T7 cause and fix (feat/67-sides-look-r3 7888fa057): side_compose runs on the solve's floors, before heights.json; a room with no floor
  yet is a plate there, placed at MMapper's cell, while side_pieces places it at the found place. load_plates now uses world["found"].
- Still open with found places (rerun on trial 9's land): T8 at 10140/10348 (a halved cell), 8345 and 8464 (moved a cell, partners
  9362/111100 not), T0 7011:south. Plan: an entrance whose partner the found layout left apart is laid as an opening on the moved room's
  side alone; a halved cell's side gets its half's depth. 4293/4294 (T8) is not found-related (P1.8's land).

## Handoff / resume

Updated: 2026-11-07 CET
Commit: feat/67-sides-look-r3 7888fa057 (plumbing + T7 fix; not to be merged as is)
Implemented: found places in load_world, rect corners, cell_hash floor, plates at found places
Validation: compose + pieces rerun on trial 9's land: T7 0, T8 4 (3 found-related), T0 1
Next action: after P2.2, the T8/T0 cases above on a branch from main, then a trial
Blockers / unverified: frozen until P2.2 lands

## Refresh 2026-12-22

The freeze is over: the bake draws the sides (FEAT.67, room borders, P2.2). The files moved to bake/coarse_plan/coarse_bodies.py and bake/side_pieces/. Next: count T0 and T8 in the log of a current bake; close if both are 0.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
