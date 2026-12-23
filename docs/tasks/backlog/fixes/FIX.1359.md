---
id: "FIX.1359"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "test_legend_home_far_edge"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_legend_home_far_edge"
deep_check: "101329 north shows a roofed house on (389,-24) after the next bake"
implementers: ["House kit worker"]
landed: "20757ab1640e 2026-12-23"
landed_work: "20757ab1640e"
review: {"reviewer": "indemma-reviewer", "model": "Claude Sonnet 5.5 (Medium)", "day": "2026-12-23", "sha": "2abfc3bcdc", "verdict": "land", "check": ["test_legend_home_far_edge.py"], "remaining": "101329 north on pictures after the next bake; face_taken guard does not cover the far-edge cell", "source": "subagent review e9a99894-e314-46b2-a0aa-8de8d853f889", "topic": {}, "recorded_by": "unregistered", "landed": "20757ab1640e 2026-12-23"}
stage: "live"
stage_note: "Missing to close: the rest of the work: 101329 north on pictures after the next bake; face_taken guard does not cover the far-edge cell; a review of what landed (1 commit(s) with changes after the judged 2abfc3bcdc); the named check on main (test_legend_home_far_edge.py)"
---

# FIX.1359 — A legend home on a two-cell room gets only a door, not its house
## Goal and scope

Request, the user's words:

- MAPEDIT.776, 2026-11-14, 101329 Path Bordered by Pine Trees:
  > why isn't 1n also a house?

Outcome:

Start the search at the room's far edge on the exit's side. The house must be placed from there too, not only searched for.

Area: house kit / layout. Priority: a decided rule fails for two-cell rooms.
On the House kit list of 2026-12-21.

### Symptom

The portal of `space:kazadoe-s-praying-room` stands at (389,-25.03) with size 0 and look "door". Cell (389,-24) at level -2 is free.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

Read: `place()` in `bake/layout_py/layout_placement.py` and `column_reach()` at `bake/layout_py/storeys.py:157` start from the front cell. 101329 is 1 x 2 cells, so the next cell north is its own north half and the reach is 0.

## Acceptance

- Made-up case: a home north of a 1 x 2 room stands on the first free cell beyond it.
- 101329 north shows a roofed house on (389,-24).
- No house of a one-cell room moves.

## Validation

Rule test: tests/test_legend_home_far_edge.py (test_legend_home_far_edge) on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
lhun776:101329:orbit:0:0.6:36
```

## Decisions and evidence

- Map edits: MAPEDIT.776
- FIX.797 (done; it did not cure this).

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Independent review 2026-12-23 · 2abfc3bcdc · indemma-reviewer

- reviewer: indemma-reviewer
- model: Claude Sonnet 5.5 (Medium)
- day: 2026-12-23
- sha: 2abfc3bcdc
- verdict: land
- check: test_legend_home_far_edge.py
- remaining: 101329 north on pictures after the next bake; face_taken guard does not cover the far-edge cell
- source: subagent review e9a99894-e314-46b2-a0aa-8de8d853f889
- recorded_by: unregistered

## Note 2026-12-23

Reverted out of bake2 (8693debfff): its only effect was legend houses for 17260/103023, drawn by the old drawer. Returns with FIX.1545 (house kit draws legend homes).
