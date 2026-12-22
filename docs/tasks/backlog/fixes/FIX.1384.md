---
id: "FIX.1384"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Big Stabilization"
verification: {"scenario": "Pot-holes in a road's words give no hole, a hole that leads down still does"}
topic_plan: "self"
fast_check: "The made-up case of the acceptance as a rule test"
deep_check: "The ticket's rooms after the bake or in play"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
stage: "in-progress"
branch: "fix/1384-pot-holes-1222"
worktree: "mume3d-f1384"
assignment: {"session": "509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "name": "Big Stabilization", "machine": "archalpha", "worktree": "mume3d-f1384", "branch": "fix/1384-pot-holes-1222", "started": "2026-12-22T02:26:31Z"}
---

# FIX.1384 — "Pot-holes" in a road's words are read as a hole in the ground
## Goal and scope

Request, the user's words:

- MAPEDIT.1451, 2026-12-16, 1940 Old East Road:
  > the room up is literally 1S of this room. Try to re-layout

Outcome:

Do not match a hole inside a compound such as pot-hole.

Area: ways / words. Priority: one pair of ways.

### Symptom

1940 up and 3233 down bake as `hole`, with the pot-holes sentence as evidence. That this is the brown block in the user's picture is inferred.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

Proven: in `data/props/ways.json` the kind `hole` has the pattern `\bholes?\b`, which matches inside "pot-holes".

## Acceptance

- Made-up case: "full of pot-holes" gives no hole. "A hole leads down" still does.
- 1940 up and 3233 down bake as `slope`, and no other way changes.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
old-east-road:1940:orbit:180:0.9:90
pot-holes:1940:orbit:0:0.6:30
```

## Decisions and evidence

- Map edits: MAPEDIT.1451
- MAPEDIT.1451 itself asks for a new layout. That is a separate question to the user.

### Finished edits that wait for this

Only the kind of the way waits for this. The layout of MAPEDIT.1451 does not.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause
