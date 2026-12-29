---
id: "FIX.1352"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The acceptance bullets hold in the named test and count"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1352 — One cave opening drawn twice: a gate-rock with a plank leaf and a mouth pocket stand in the same side
## Goal and scope

Request, the user's words:

- MAPEDIT.1352, 2026-12-02, 116749 Giant Rockslide:
  > the door east wont open on open exit east. doorleaf does not move.
- MAPEDIT.1355, 2026-12-02, 116749 Giant Rockslide:
  > things are still floating. this rocks left and right of the entrance. THe entrance also has a huge slab whiuch is floating

Outcome:

One drawer owns the opening. The leaf hangs in the frame that is drawn. Which of the two gives way is for the worker to decide by ADR 0401.

Area: ways / cave mouths. Priority: the door does not open for the player.
On the House kit list of 2026-12-21.

### Symptom

The edge 116749:east|116785:west has a cave-kit gate-rock, 2.0 x 3.65, with a plank leaf. The same side has a pocket in `mouth_seats.json` with the frame `p1_natural_rock_arch`.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Proven in the data: two drawers draw this one opening.
- Inferred: the leaf that does not move and the floating rocks and slab come from the pair standing in each other.

## Acceptance

- Made-up case: a side with a mouth pocket and a door has one frame and one leaf, and the leaf turns with the exit.
- 116749 east: the leaf opens, and no rock or slab floats.
- A count of the sides that have both a pocket and a kit gate, before and after.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
mine-mouth:116749:eyes:90
mine-mouth-side:116749:orbit:90:0.5:16
```

## Decisions and evidence

- Map edits: MAPEDIT.1352, MAPEDIT.1355
- FIX.794 and FIX.1304 (neither owns this edge).

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Check 2026-12-22 (House kit)

Checked at f2ebdd82b3: fixed in code and baked data, nothing seen in the game yet. Closes after one look on the landed build (view in the House kit capture list).

## Capture

Capture rooms: 116749

## Look 2026-12-25

The leaf opens (one arch, one leaf). Still wrong: pale rocks with flat bottoms beside the door hang a little over the floor, and round shadows lie on the floor without anything that casts them. Pictures in storage/topics/bugfixing-1224b/look-findings.md.

## Bugfixing 2026-12-25

0 of 223 sides with a mouth pocket also have a kit gate on the same side (the count of the acceptance). The leaf opens. Left: what the pale rocks beside the door of 116749 and the round floor shadows are; a run with layers hidden is ordered (storage/topics/bugfixing-1224b/laptop-1352).

## Independent review 2026-12-25 · d00b5fc5cbc3 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: d00b5fc5cbc3
- verdict: land
- check: stones_buried_smoke
- remaining: bake 8t; the shadow before the gate at 116749; a few casters on the south wall; buried stumps, logs and bushes
- source: storage/topics/bugfixing-1224b/review-independent-1352.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

2026-12-26, Bugfixing, pictures on main d8e79d7a0e (storage/rented/results/main-1226-024332-727952/pics): 116749: one arch, one leaf. Still wrong: black openings in the rock wall just south of the gate, and a black slot along the south wall's foot.

## Decisions and evidence

2026-12-29: no longer happens. 224 sides have a mouth pocket, 0 of them a kit gate on the same side. 116749 east has one frame and one leaf, the leaf turns with the exit (tests/pocket_leaf_smoke.gd, green; lands with fix/bugfixing-nobake-1229m). The views of 2 December were not taken again.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: Pale rocks and floor shadows at 116749 (25 Dec) unexplained.. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
