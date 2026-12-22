---
id: "FIX.1387"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Big Stabilization"
verification: {"scenario": "A sentence about a level side says nothing about the way up or down"}
topic_plan: "self"
fast_check: "The made-up case of the acceptance as a rule test"
deep_check: "The ticket's rooms after the bake or in play"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
stage: "in-progress"
branch: "fix/1387-level-side-words-1222"
worktree: "mume3d-f1387"
assignment: {"session": "509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "name": "Big Stabilization", "machine": "archalpha", "worktree": "mume3d-f1387", "branch": "fix/1387-level-side-words-1222", "started": "2026-12-22T02:34:34Z"}
---

# FIX.1387 — A sentence about a level side decides what a way up or down looks like
## Goal and scope

Request, the user's words:

- MAPEDIT.1359, 2026-12-05, 5926 Secluded Valley:
  > exit down is quite broken

Outcome:

Drop a sentence that names a level side the room has an exit on, unless it also names up, down or the way itself.

Area: ways / words. Priority: up to 112 sentences, an upper bound.

### Symptom

5926 down is a `climb`. Its evidence speaks of "The western side of this bowl in the terrain". The down way is a hidden door named "tangle". Picture: `<keep>/finds/request-pictures/MAPEDIT.1359.webp`, a black pit with two rocks.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Proven in the data: the kind and its evidence.
- Read: `gather()` in `bake/ways/kinds.py` keeps a sentence with neither an up nor a down word at score 1.
- Not proven: that the kind makes the black pit. The cut in the ground may do it.

## Acceptance

- Made-up case: "The western side is steep" with an exit west says nothing about the way down.
- 5926 down is no `climb` from that sentence, and its picture shows no black pit.
- The 112 sentences are listed before and after.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
dip:5926:orbit:334:0.58:30
```

## Decisions and evidence

- Map edits: MAPEDIT.1359
- FIX.1192 (ways down).

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause
