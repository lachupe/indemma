---
id: "FIX.2504"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"test": "test_cave_shell_corners.py: no fold at the two ends"}
topic_plan: "self"
fast_check: "test_cave_shell_corners.py"
deep_check: "landing gate"
track: "Bugfixing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "in-progress"
branch: "fix/cave-folds-0101"
worktree: "mume3d-bf-964"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-964", "branch": "fix/cave-folds-0101", "started": "2027-01-01T09:27:32Z"}
---

# FIX.2504 — Cave walls: two wall ends fold at the brows of the troll caves (storeys -3 and -1)
## Goal and scope

Request: found 2027-01-01 in the survey of all cave storeys for FEAT.931 (see the note below).
Outcome: two wall ends that meet under a brow join without a fold.

## Acceptance

- The two wall ends no longer fold over themselves, and no new fold stands anywhere on the map.
- No wall that was closed before opens.

## Validation

Test: test_cave_shell_corners.py; after the bake a picture of one of the two places.

## Decisions and evidence

In work on fix/cave-folds-0101.

## Handoff / resume

Updated: 2027-01-01 (CET)
Next action: review, then the next bake

## Note 2027-01-01

Found 2027-01-01 during the survey of all cave storeys for FEAT.931: in space:the-troll-caves, storeys -3 and -1, one wall end at a brow folds over itself. It is there on main too, so not from the new ceilings. Low.
