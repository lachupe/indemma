---
id: "BAKE.162"
kind: "bake"
status: "done"
priority: "P3"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "an area in the second window is reported with its rooms, or the report is gone"}
topic_plan: "self"
fast_check: "tests/test_solve_regions.py"
deep_check: "next normal bake"
landed: "949ef7d18fc7 2026-12-26"
landed_work: "c3415e17a2b6"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "c412d436e2b6", "verdict": "land", "check": ["test_solve_regions.py"], "remaining": "bake 5 5h; heights.table md5 unchanged unless another ticket moves heights; data/world/bake.json line 831 still names consumed_exits", "source": "storage/topics/bugfixing-1224b/review-independent-1652.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "949ef7d18fc7 2026-12-26"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# BAKE.162 — The land report of an area comes from the first window, which may hold none of its rooms: redhorn and misty-block report nothing
## Goal and scope

Request: found by the worker of BAKE.156 on 2026-12-22 and checked by the session Bake workers; the user's order for the whole work: "Is the calculation efficient? Is it workin in parallel? May it be simplified, trimmed down?"
Outcome: the report of an area in world.json comes from the window that solved its rooms, or the report goes, if nobody reads it.
Depends on: BAKE.156, which changes the same functions.
Constraints: no height changes.

Fact and owner: none changes.

## Acceptance

- `heights.layer.areas` of world.json counts the rooms an area has on the land, and `heights.consumed_exits` lists its ways, or both are gone with the code that makes them.

## Validation

Fast: `tests/test_solve_regions.py`, an area whose rooms lie in the second window. Deeper: the next normal bake.

## Decisions and evidence

- `bake/land/solve_regions.py` `merged()`: `solve["areas"].setdefault(name, row)` keeps the first window's row of an area. Every window reports every area, also one it holds no room of.
- The shipped world.json of 2026-12-22 on the test machine: redhorn `on_the_land` 0 of 251 rooms, misty-block 0 of 1248, no fact applied, `consumed_exits` empty.
- No reader found: a search of the repository for `consumed_exits` finds the code that writes it, a test, bake.json and world.json itself. So nothing in the game is known to be wrong. Deleting the report may be the better cure.

## Handoff / resume

Updated: 2026-12-22 (Europe/Berlin)
Commit: none
Implemented: nothing
Validation: none
Next action: after BAKE.156 has landed, decide between repairing and deleting the report
Blockers / unverified: that nobody reads the report by another name

## Independent review 2026-12-25 · c412d436e2b6 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: c412d436e2b6
- verdict: land
- check: test_solve_regions.py
- remaining: bake 5 5h; heights.table md5 unchanged unless another ticket moves heights; data/world/bake.json line 831 still names consumed_exits
- source: storage/topics/bugfixing-1224b/review-independent-1652.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
