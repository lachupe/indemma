---
id: "FIX.1364"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A front a hand gives 2.0 x 1.0 cells is drawn at that size over both cells; 15125 sees one building over 15120 and 15121; every front that grows is looked at on pictures after a bake"}
topic_plan: "self"
fast_check: "rule tests of hand_front and the front layer on a made-up 2x1 case"
deep_check: "bake and pictures of the grown fronts"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
landed: "6caf04ce67c8 2026-12-25"
landed_work: "b83bebe5de99"
review: {"reviewer": "indemma-reviewer-1225", "model": "claude-sonnet-5-6", "day": "2026-12-25", "sha": "b83bebe5de", "verdict": "land", "check": ["test_house_model_owner.py"], "source": "storage/verify-queue/review-repaired-1225.md", "held_by": ["indemma-reviewer-1225"], "answers": "by key removed from space:house-15120; all its keys are in SPACE_FIELDS", "topic": {}, "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec", "landed": "6caf04ce67c8 2026-12-25"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1364 — A model a hand gives a whole cell or more is drawn small, and no building can span two rooms
## Goal and scope

Request, the user's words:

- MAPEDIT.1272, 2026-11-28, 15125 Backyard:
  > now that there is a model to the north, the exit 1n. This room and room E N suggest the the building does take 2 rooms space and we need another model, which will be placed into the 2 rooms.
- MAPEDIT.1272, 2026-12-01, at 15125:
  > Nope, still same building 1n 1w, just one room! We need a new long 2x room model.
- MAPEDIT.1467, 2026-12-17, 9096 Smelly Plains:
  > East has to be a full room tower, with a normal entrance. This is our MORIA WEST GATE entrance. How comes? Study

Outcome:

- Carry a stated size of a cell or more.
- Let a front whose footprint names several cells stand over them. For 15120 the installed `Dunland_Longhouse.glb` (15.5 x 6.7) fits two cells.

Area: house kit / fronts. Priority: 15 hand fronts ask for a cell or more.
On the House kit list of 2026-12-21.

### Symptom

- 9096 east asked for 1.0 x 1.0 cell and is drawn 3.01 x 4.88 units.
- 648 south and 1358 west asked for 2.0 x 1.0 and are drawn 11.67 x 7.36. 120738 west asked for 1.15 x 1.1 and is drawn 12.77 x 11.96.
- For some, such as 117421 east, the land shrinks the model too.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Proven by calling it: `hand_front()` in `bake/layout_py/space_doors.py` keeps 15.2 units and drops 16.0 and more. The model then falls back to a share of one cell.
- Read: `along_of()` in `bake/planes/building_fronts.py` holds a front to one room's side, so 15104 south cannot reach over 15120 and 15121.

## Acceptance

- Made-up case: a front of 2.0 x 1.0 cells is drawn at that size over both cells.
- One building seen from 15125 spans 15120 and 15121.
- All 15 fronts are looked at, as they grow.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
longhouse:15125:orbit:0:0.45:60
```

## Decisions and evidence

- Map edits: MAPEDIT.1272, MAPEDIT.1467
- MAPEDIT.1467 has its own answer by hand (size 0.95 x 0.95), which can go to a full cell after this.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Note 2026-12-24

fix/1364-whole-cell-model-1224 @ 7532988f35, pushed, not landed. Cause: hand_front() (space_doors.py, space_entries.gd) dropped a size of a cell or more. Changed: size carried; front layer no longer cuts it to the side, along_of and the window handle it (building_fronts.window(), seat_census); house-15120 -> Dunland_Longhouse 2x1 over 15120+15121; made-up 2x1 rule test. UNRUN: all tests, gate, bake, pictures. To check after bake: the grown fronts (24 by the edges scan, incl. legend homes house_waves wrote as [1,1]); whether 648 S and 1358 W [2,1] seat.

## Independent review 2026-12-25 · 6caf04ce67 · indemma-reviewer-1225

- reviewer: indemma-reviewer-1225
- model: claude-sonnet-5-6
- day: 2026-12-25
- sha: 6caf04ce67
- verdict: hold
- check: test_house_model_owner.py
- source: storage/verify-queue/review-repaired-1225.md
- holders: indemma-reviewer-1225
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Independent review 2026-12-25 · b83bebe5de · indemma-reviewer-1225

- reviewer: indemma-reviewer-1225
- model: claude-sonnet-5-6
- day: 2026-12-25
- sha: b83bebe5de
- verdict: land
- check: test_house_model_owner.py
- source: storage/verify-queue/review-repaired-1225.md
- held_by: indemma-reviewer-1225
- answers: by key removed from space:house-15120; all its keys are in SPACE_FIELDS
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
