---
id: "FIX.1351"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "108901 north: closed a mossy, vine-covered boulder fills the gap; opened the gap is free from both rooms"}
topic_plan: "self"
fast_check: "rule test: no opened boulder overlaps its gap"
deep_check: "landing gate and pictures"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "1f09259e0763 2026-12-28"
review: {"reviewer": "client-bundle-review-4", "model": "opus", "day": "2026-12-22", "sha": "d893412e0ced", "verdict": "land", "check": ["door_leaf_fit_smoke"], "remaining": "Mossy, vine-covered look and the kept floor (both need a bake), pictures of 108901, open stones past the room edge at 8605/8606 and 2147/2148", "source": "arch: storage/mapedit-batch/1221/wave3/client/REVIEW-4.md", "topic": {}, "recorded_by": "c6c9811a-82aa-45a9-bad3-5069b77dd55f", "landed": "1f09259e0763 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1351 — A round-boulder door rolls only a little, stays in its gap, and is a pale plain stone
## Goal and scope

Request, the user's words:

- MAPEDIT.1132, 2026-11-20, 108901 Ravaged Mirkwood:
  > this white boulder does NOT look like an exit
- MAPEDIT.1133, 2026-11-20, 108901 Ravaged Mirkwood:
  > and the boulder does not move

Outcome:

- Work out the roll from the boulder's and the gap's width, so that the gap is clear.
- Dress the boulder by its read words.

Area: ways / doors. Priority: the way looks shut when it is open.

### Symptom

- By the code's numbers: a leaf 2.0 wide gives a boulder 2.3 wide on a pivot 3.3 from the middle. The roll moves it 0.44 sideways and 1.65 along the way.
- So the opened boulder still stands before the 2.0 gap. Not seen running.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Read: `src/runtime/rooms/way_looks/way_looks.gd:176` `BOULDER_ROLL = PI / 6.0`, a fixed angle, used by `hang_boulder_leaf()`.
- Read: the same function gives the boulder a random shade of the bank's stones. The door's read words in `data/door_reads.json`, "a vine- and moss-covered round boulder", are not used.

## Acceptance

- Made-up case: for every boulder leaf the opened box and the gap's box do not overlap.
- 108901 north, closed: a mossy, vine-covered boulder fills the gap. Opened: the gap is free from both rooms.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture rooms: 108901

Capture lines:

```
m1132:108901:side:north
m1133:108901:side:north
```

## Decisions and evidence

- Map edits: MAPEDIT.1132, MAPEDIT.1133
- FIX.794 lists MAPEDIT.1132 and waits for its picture. It does not name the roll.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Part done 2026-12-22

On fix/client-bundle-mapedits-1222: an opened boulder stands clear of its gap (box test over all boulder leaves). Still open: the mossy, vine-covered look, which needs a rule in leaf_details() of bake/edges/way_sides.py and a bake. New by map arithmetic, no picture yet: at 8605/8606 and 2147/2148 the opened stone reaches 8.9 and 8.8 from the middle, past the room edge at 8, and may stand before a sign there.

## Note 2026-12-22

2026-12-22: fix/client-bundle-mapedits-1222 @ d893412e0c carries the part that needs no bake. The room tiles keeping the floor free where an opened boulder rests (active_area.gd reserve_swing, doorway_openings.gd reach_beside) changes step 8t, so it waits on fix/boulder-rest-floor-1222 @ dfa105ee38 for a later bake. That commit still has the two faults fixed in d893412e0c: take only its two src/shared files, tests/active_area_smoke.gd and check_rolled_kept from it.

## Independent review 2026-12-22 · d893412e0ced · client-bundle-review-4

- reviewer: client-bundle-review-4
- model: opus
- day: 2026-12-22
- sha: d893412e0ced
- verdict: land
- check: door_leaf_fit_smoke
- remaining: Mossy, vine-covered look and the kept floor (both need a bake), pictures of 108901, open stones past the room edge at 8605/8606 and 2147/2148
- source: arch: storage/mapedit-batch/1221/wave3/client/REVIEW-4.md
- recorded_by: c6c9811a-82aa-45a9-bad3-5069b77dd55f

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
