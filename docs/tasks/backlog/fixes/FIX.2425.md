---
id: "FIX.2425"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"scenario": "No bare strip between the rock's top and a built room's side"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_cave_shell_overhead"
deep_check: "every shell storey before and after, in memory"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "f9813b70cd", "verdict": "land", "check": ["test_cave_shell_overhead.py"], "source": "<storage>/topics/bugfixing-1230/review-323.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "handed-over"
branch: "fix/bugs-bake-1231"
worktree: "mume3d-bf-2143"
stage_note: "In the bake bundle fix/bugs-bake-1231 @ 4cc8ce6879, gate passed, review LAND; waits for the 13:00 bake of 31 December."
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2143", "branch": "fix/bugs-bake-1231", "started": "2026-12-31T02:28:52Z"}
---

# FIX.2425 — From the raised camera the rock's top stops up to one unit short of a built room's side, a bare strip along the whole side
## Goal and scope

Request: found 2026-12-30 while FIX.2408 was tested, not asked by the user. The architect of the Ost-in-Edhil topic (board 2ff3fcb61876):
"File the cap issue separately, no cap edits."
Seen from above by the raised (map) camera, the rock's top beside a built room ends up to one unit short of that room's side, along the
whole side, not only at a way. In the strip there is no rock top; the look goes down behind the jamb. In made-up rooms (a cave room
with an ordinary built room east of it, storey 0) the last 0.1 to 1.0 units are bare on both flanks of the opening.
Outcome: the rock's top beside a built room ends on that room's side, with nothing over the room's floor and no gap before it.
Not in it: the floor and the upright face at a way (FIX.2408), looks under a bank's floor edge (FIX.2417).
Depends on: none.
Constraints: no rock over a built room's floor (mesh.in_built(), the user, 2026-11-25: Storage Room 5591 in the Last Bridge Fortress).

Fact and owner: `cave.built_footprint` (bake/cave_shell/field.py:built_beside); the code is bake/cave_shell/mesh.py:cap_mesh.
Likely cause (read in the code, not proved by a change): cap_mesh() drops grid points inside a built room, so the last kept grid line
is up to one GRID step (1.0) before the side; its other edges are drawn onto their lines (onto_line()), this one is not.

## Acceptance

- In made-up rooms a look straight down at 0.05 to 1.0 units off a built room's side, on the rock beside the way, meets rock.
- No triangle of the cap lies over a built room's floor.
- Loose edges and folds of the shell stay as they were in every frame.

## Validation

Not routed yet. A new test beside tests/test_cave_shell_corners.py, then an in-memory comparison of every frame.

## Decisions and evidence

- storage/topics/edhil-1230/f2408_topsyn.py CHECKOUT plain draws the strip as text (f2408_topsyn_plain.txt); f2408_top.py shows it at
  banks 13370 and 13364.
- Not checked: whether anything else the game draws there hides the strip, and how visible it is in a picture. Hence P3.

## Handoff / resume

Updated: 2026-12-30
Commit: none
Implemented: nothing
Validation: seen in made-up rooms at 0eb78f6dbb; the strip is there with and without FIX.2408
Next action: write the failing test, then end the cap on the side's line
Blockers / unverified: how it looks in the game

## W4, 31 Dec 2026

Fixed in 98643e7065: the rock's top is cut on the built room's side exactly. Cumulative with 2417: 110 storeys of 75 frames change (cap, hill, walls). Branch fix/cave-shell-bake-1231. Bake steps woken by the branch: 5, 6c, 7k (and what follows them); nothing baked. Map counts: main's bake without mapedit/edhil-workshops, 807 storeys in memory, loose edges 0 before and after, folds 3 before and after.

## Independent review 2026-12-31 · f9813b70cd · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: f9813b70cd
- verdict: land
- check: test_cave_shell_overhead.py
- source: <storage>/topics/bugfixing-1230/review-323.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
