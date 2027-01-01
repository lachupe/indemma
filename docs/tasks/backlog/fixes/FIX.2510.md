---
id: "FIX.2510"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"test": "test_cave_shell_corners.py: no bare strip at the wall foot"}
topic_plan: "self"
fast_check: "test_cave_shell_corners.py"
deep_check: "landing gate"
track: "Bugfixing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "in-progress"
branch: "fix/cave-folds-0101"
worktree: "mume3d-bf-964"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-964", "branch": "fix/cave-folds-0101", "started": "2027-01-01T09:27:48Z"}
---

# FIX.2510 — A thin strip of flat cave land shows at the wall foot where a cave meets a cut-out room (5110 north and east)
## Goal and scope

Request: seen 2027-01-01 by Bugfixing in the pictures of 5110.
Outcome: the wall foot between a cave and a cut-out room shows no bare strip of flat land.

## Acceptance

- 5110 north and east show the floor up to the wall foot, no strip.
- The number of such strips on the whole map before and after is named here.

## Validation

Test: test_cave_shell_corners.py; after the bake a picture of 5110 north and east.

## Decisions and evidence

In work on fix/cave-folds-0101.

## Handoff / resume

Updated: 2027-01-01 (CET)
Next action: review, then the next bake

## Validation

Capture rooms: 5110
