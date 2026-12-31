---
id: "FIX.2440"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "No look from a cave beside a doorway or past a hall's side"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_cave_shell_overhead"
deep_check: "every shell storey before and after, in memory"
landed: "25f5b78276c6 2026-12-31"
landed_work: "23a0e9bc1645"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "7905a77fa8", "verdict": "land", "check": ["test_cave_shell_overhead.py"], "source": "<storage>/topics/bugfixing-1230/review-357.md", "landed": "25f5b78276c6 2026-12-31", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
closed: "2026-12-31"
---

# FIX.2440 — From inside a cave a hall's side shows through where the cave's own wall is left out beside the doorway, and at the end of a hall's side
## Goal and scope

Request: found 2026-12-30 by the map-wide check of FIX.2408, not asked by the user. The architect of the Ost-in-Edhil topic (board
9e6b42ec6f0d): "File pre-existing unrelated groove and unexplained old misses separately, keep out of this scope."
Where a cave's wall runs within half a unit of a hall's side, the bake leaves it out along that whole stretch, not only across the way.
The hall's jamb stands there, but it faces the hall alone: from inside the cave the look goes through its back into the hall. Seen at the
corner of Crumbling Passage 8101 and 8103 (cave 8104). A second case may have another cause: past the end of the half-wide side of 119143
in the troll caves (storey -2) a look meets no face at all.
Outcome: from inside a cave the rock beside a doorway is closed to the way's opening, and no look passes the end of a hall's side.
Not in it: the floor and the wall's cut end at the jamb (FIX.2408), the rock's top (FIX.2425), the lining in 34322 (FIX.2407).
Depends on: FIX.2408.
Constraints: no wall across a way into a built room (MAPEDIT.1218).

Fact and owner: `shell.hollow_closed` (bake/cave_shell/mesh.py:build); the wall is left out by mesh.open_at() and mesh.without_open().

## Acceptance

- The looks of storage/topics/edhil-1230/f2408_final.py at 8101, 8103 and 119143 all end on a face looking at the eye.
- No opening gets narrower, and loose edges and folds stay as they were in every frame.

## Validation

Not routed yet. A test on made-up rooms, two halls meeting at a cave's corner, then the same comparison over every frame.

## Decisions and evidence

- After FIX.2408 (2fcf2b3646d7) 23 of 48379 slanted looks over 418 openings end on nothing, all of them before it too: 8101 8, 8103 3,
  119143 6, 38949 1; these are this ticket's. Of the rest, 11685 (4) looks down the way down of 11686, and 34323 (1) is at FIX.2407's place.
- 38949 (Moria, storey -1) was not traced.

## Handoff / resume

Updated: 2026-12-30
Commit: none
Implemented: nothing
Validation: seen in memory only
Next action: write the failing test for two halls at a cave's corner
Blockers / unverified: how it looks in the game; the cause at 119143 and 38949

## W4, 31 Dec 2026

Fixed (25f5b78276, 513bb0226b, 82df152a60): the jamb gets a back where the cave's hollow lies against the side; 8101 and 8103's rays now meet a face. 38949 meets a face on the base too. 119143: not seen, the four rays pass through the corner post and half wall of 119142:north|119143:south. Changes 92 storeys of 60 frames (walls, walls_high). Branch fix/cave-shell-bake-1231. Bake steps woken by the branch: 5, 6c, 7k (and what follows them); nothing baked. Map counts: main's bake without mapedit/edhil-workshops, 807 storeys in memory, loose edges 0 before and after, folds 3 before and after.

## Independent review 2026-12-31 · f9813b70cd · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: f9813b70cd
- verdict: land
- check: test_cave_shell_overhead.py
- source: <storage>/topics/bugfixing-1230/review-323.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-31 · 7905a77fa8 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 7905a77fa8
- verdict: land
- check: test_cave_shell_overhead.py
- source: <storage>/topics/bugfixing-1230/review-357.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
