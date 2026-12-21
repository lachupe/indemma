---
id: "FIX.1383"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1383 — A stone wall course is laid in front of the hobbit holes on Small Street
## Goal and scope

Request, the user's words:

- MAPEDIT.323, 2026-11-04, at 2426 to 2428:
  > Small street, look correct in game. Except ... the hobbit houses should NOT be surrounded by the walls.

Outcome:

A side whose building is a hole dug into the bank gets no wall course. The hillside shows there.

Area: sides / House kit. Priority: the user named it on 2026-11-04, and its check failed.
On the House kit list of 2026-12-21.

### Symptom

2426, 2427 and 2428 north still bake `course:building_back`, a grey stone course, before the holes.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

Proven in the data: the course is there (`bake/side_pieces/side_pieces.py:121`). Which rule picks it at these three sides was not traced.

## Acceptance

- Made-up case: a street with a hobbit hole on one side has no wall course on that side.
- 2426, 2427 and 2428 north show the bank and the holes.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
small-street:2427:orbit:0:0.8:30
```

## Decisions and evidence

- Map edits: MAPEDIT.323
- MAPEDIT.1461 (made 2429 to 2431 instances of their own).

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause
