---
id: "FIX.1354"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Big Stabilization"
verification: {"scenario": "A room stacked over another counts its storey from the floor under it"}
topic_plan: "self"
fast_check: "The made-up case of the acceptance as a rule test"
deep_check: "The ticket's rooms after the bake or in play"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
stage: "in-progress"
branch: "fix/1354-storey-from-floor-1222"
worktree: "mume3d-f1354"
assignment: {"session": "509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "name": "Big Stabilization", "machine": "archalpha", "worktree": "mume3d-f1354", "branch": "fix/1354-storey-from-floor-1222", "started": "2026-12-22T01:32:44Z"}
---

# FIX.1354 — A room stacked over another counts its storey from the ground, not from the floor under it
## Goal and scope

Request, the user's words:

- MAPEDIT.1345, 2026-12-01, 14631 In the Tree:
  > platform has to be higher, like twice

Outcome:

A stacked room's height starts at the floor of the storey 0 room under it.

Area: land / heights. Priority: one place named, others not counted.

### Symptom

14631 stands one storey over 14702 at 33.491, and 14702's floor is 32.149: 1.34 apart instead of 4.6. 14702 is a ridge crown with a hill lift of 9.2.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

Proven by the numbers: `story_floors()` in `bake/land/story.py` takes `ground_at()` at the middle of the room plus storey x 4.6. It does not ask the floor of the room below.

## Acceptance

- Made-up case: a room on storey 1 over a room lifted 9 stands 4.6 over that room's floor.
- 14631 stands 4.6 over 14702. That is more than three times today's gap; the user asked for "like twice", so show the picture.
- The list of every stacked room that moves.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
tree-platform:14631:orbit:165:0.36:30
```

## Decisions and evidence

- Map edits: MAPEDIT.1345
- ADR 0203 and ADR 0018 bar outdoor storeys by hand, so no hand line can do this.

### Finished edits that wait for this

`<storage>/mapedit-batch/1221/wave2/dunland/review/spec-with-1345.json`. Check whether it is still needed after the fix.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause
