---
id: "FIX.1385"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "before/after floor solve of all rooms: 120824 has no lift and stands above 120823 and 120825 by a walked step"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_land_compile tests.test_land_reading_first tests.test_crest_compile"
deep_check: "none: the before/after solve of all rooms covers the real map"
---

# FIX.1385 — A room whose name only mentions a hill is lifted as the hill itself
## Goal and scope

Request, the user's words:

- MAPEDIT.598, 2026-11-12, 120824 Path along Some Hills:
  > This trail apparently was misread. this path goes along hills, its is not the hill itself. hills are apparently to the north. south is some ancient wall. same in the room east, about the same in the room south

Outcome:

A name that puts the room beside a hill does not make it one. Consider a hand key for the single case.

Area: land / words. Priority: 51 rooms with such names have a hill lift.

### Symptom

120824 Path along Some Hills has a hill lift of 8.696 and stands at 20.77; the valley north of it is at 17.28. 51 lifted rooms have a name with along, foot of, below or between hills. Some of them may be right.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Proven in the data: the lift of 120824.
- Read: `name_facts()` in `bake/shared/lexicon.py` matches the hill word anywhere in a name, and `members_of()` in `bake/surface/land_hills.py` takes it as membership. There is a hand key against a canyon and a crest, none against a hill.

## Acceptance

- Made-up case: "Path along Some Hills" gets no lift. "Top of a Hill" keeps it.
- 120824 has no lift and leads gently down to the east and south.
- The 51 rooms are listed with their answer.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
mapedit598:120824:orbit:0:0.6:40
```

## Decisions and evidence

- Map edits: MAPEDIT.598
- FIX.798 (land follows the words; needs its picture).

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause
