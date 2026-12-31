---
id: "FIX.2417"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "No look from a cave under a raised hall's floor ends on nothing"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_cave_shell_overhead"
deep_check: "every shell storey before and after, in memory"
track: "Bugfixing"
landed: "f9813b70cd5a 2026-12-31"
landed_work: "23a0e9bc1645"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "7905a77fa8", "verdict": "land", "check": ["test_cave_shell_overhead.py"], "source": "<storage>/topics/bugfixing-1230/review-357.md", "landed": "f9813b70cd5a 2026-12-31", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
closed: "2026-12-31"
---

# FIX.2417 — A cave a storey below a built hall of its own storey shows nothing under the hall's floor (Moria 41094 beside 41091)
## Goal and scope

Found 2026-12-30 while proving FIX.2401, not asked by the user. Where a cave lies about a storey below the floor of a built room
of its own storey and a level way joins them, nothing closes the step under that floor's edge: in Moria, from 41094 toward the
hall 41091, 40 of 100 looks at the side went under the hall's floor into nothing. It is an old fault. FIX.2401 closed it for a
time in 12 storeys; its review asked that a room of the cave's own storey keep its shape there, so it is its own change.
Outcome: rock closes the step under such a floor, as it does under a bank of another storey (`mesh.step_under`).
Depends on: FIX.2401 (the function it would reuse).
Constraints: ADR 0610; the walked way and its sill stay as they are.

Fact and owner: `cave.built_footprint` (bake/cave_shell/field.py:built_beside).

## Acceptance

- Looks from the cave at the side under the raised floor all end on rock, on made-up rooms and at 41094.
- The hollow stays closed (0 loose edges); no storey without such a step changes.

## Validation

Fast: a test in tests/test_cave_shell_overhead.py. Deep: every storey of the map before and after, in memory; about 12 change.

## Decisions and evidence

Numbers: <storage>/topics/edhil-1230/c1.md. Whether a player's view shows the gap in the game is not checked.

## Handoff / resume

Updated: 2026-12-30
Next action: decide whether to widen `mesh.jambs()`'s step to rooms of the cave's own storey, with the map's before and after.
Blockers / unverified: seen only in memory, not in a picture.

## Decisions and evidence

2026-12-30: the same under the floor edge of 13383 seen from the water 13382 (Ost-in-Edhil), today 21 of 27000 looks, with MAPEDIT.1813 1 of 27000. Evidence: <storage>/topics/edhil-1230/c2-rays.md.

## W4, 31 Dec 2026

Fixed in a68fc7e064: mesh.jambs() drew the step under a raised floor only for banks. 12 storeys of 2 frames change (walls). Not covered: level water under a hall floor at the same height (13383/13382). ADR 0610's consequence that names this ticket as the older gap needs that sentence struck when it lands. Branch fix/cave-shell-bake-1231. Bake steps woken by the branch: 5, 6c, 7k (and what follows them); nothing baked. Map counts: main's bake without mapedit/edhil-workshops, 807 storeys in memory, loose edges 0 before and after, folds 3 before and after.

## Note 2026-12-31

31 Dec: not covered by a68fc7e064: level water under a hall floor at the same height (13383 beside 13382).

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
