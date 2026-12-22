---
id: "FIX.1355"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Big Stabilization"
verification: {"scenario": "Cave rooms on one storey with a floor step between them have an open passage"}
topic_plan: "self"
fast_check: "The made-up case of the acceptance as a rule test"
deep_check: "The ticket's rooms after the bake or in play"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
stage: "in-progress"
branch: "fix/1355-cave-floor-step-1222"
worktree: "mume3d-f1355"
assignment: {"session": "509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "name": "Big Stabilization", "machine": "archalpha", "worktree": "mume3d-f1355", "branch": "fix/1355-cave-floor-step-1222", "started": "2026-12-22T01:32:52Z"}
---

# FIX.1355 — Cave rooms on one storey with a floor step between them get a rock rib instead of an open passage
## Goal and scope

Request, the user's words:

- MAPEDIT.1335, 2026-12-01, 109292 Submerged Cavern:
  > may be move this room next to the rooms with exit D into it and just lower it a little bit. Like place it on the same storey, but a meter or two lower and open up the cave. Exit down will lead into the submerged cavern

Outcome:

A vertical way between two rooms on one storey, side by side with a step of floor, is a passage: the shell opens the side and the way is a slope or steps.

Area: cave shell. Priority: 17 baked pairs stand this way.

### Symptom

17 baked pairs of cave rooms on one storey, joined by a vertical way, have a rib between them. 109292 is the case the user named.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Read: `bake/cave_shell/rooms.py` leaves a vertical edge with `continue` before `joined.add`, so the pair counts as not joined.
- Read: `side_passage()` in `tools/found_gd/ways/way_rules.gd` (about line 297) returns false when both storeys are equal.

## Acceptance

- Made-up case: two cave rooms side by side on one storey, 2 apart in floor and joined by "down", have no rib between them.
- 109292 lies beside the rooms that lead down into it, a metre or two lower, and the cave is open between them.
- The 17 pairs are listed before and after.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
submerged-cavern:109292:orbit:0:0.6:30
```

## Decisions and evidence

- Map edits: MAPEDIT.1335
- FIX.1192 (ways down).

### Finished edits that wait for this

The line for 109292: (515,-71), storey -1, elevation -2, in `space:entrance-to-a-tunnel`. The line that stands today is in `hand_20261119_mirkwood_west.json`.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause
