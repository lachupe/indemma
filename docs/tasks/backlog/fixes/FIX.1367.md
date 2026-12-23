---
id: "FIX.1367"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Mapedits"
verification: {"scenario": "A made-up room up a tree on storey 0 beside a garden has the garden's ground under its deck"}
topic_plan: "self"
fast_check: "the rule test on the made-up case in Acceptance"
deep_check: "bake verification of the landing package"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits"]
stage: "in-progress"
branch: "fix/me1223-land"
worktree: "mume3d-me1223-land"
assignment: {"session": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "name": "Mapedits", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-me1223-land", "branch": "fix/me1223-land", "started": "2026-12-23T16:07:43Z"}
---

# FIX.1367 — The land rises under a room up a tree, so a branch stands on a hill
## Goal and scope

Request, the user's words:

- MAPEDIT.1354, 2026-12-02, 109989 On a Branch:
  > no quite on a branch and a cut in half by the platform

Outcome:

A room up a tree lays no land of its own. The ground there follows its neighbours, and the deck stands on the tree.

Area: land / trees. Priority: at least 40 of 181 rooms up a tree have such land.

### Symptom

109989 On a Branch is a land room with its own core at 5.02, and the garden 109990 below it is at -0.02. It has the tree model `tree_platform_eriador`.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Read: no file under `bake/land` or `bake/planes` mentions `aloft`, so the land treats the room as ground.
- The figure cut by the platform may be cured by the change of 2026-12-12 (one floor for a room up a tree). Not checked.

## Acceptance

- Made-up case: a room up a tree on storey 0 beside a garden has the garden's ground under its deck.
- 109989: ground near 109990's floor, feet on the deck, and the ways to 109990 and 109988 still meet.
- The list of the rooms whose land goes.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
on-a-branch:109989:orbit:340:0.45:40
```

## Decisions and evidence

- Map edits: MAPEDIT.1354
- FIX.1120 (a tree model with a deck; needs its picture). FEAT.170.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Finding 2026-12-23 (Mapedits)

Not fixed. 109989's floor 5.02 is wanted (the deck stands on the tree); the defect is that nothing under bake/land reads aloft, so the same floor is stamped as land. 44 aloft rooms have such land. A room that lays no land must also stop owning it in fine.stamped_rooms, land_lay, land_stage, story and ground_choice, so it wakes 5h and 5. Proposed design and the 44 rooms: <storage>/mapedit-batch/1223/reports/land.md. Offered to the Bake session.
