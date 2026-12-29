---
id: "FIX.1234"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "01a290a3-bbc2-75e1-8f13-df40e1108778"
verification: {"scenario": "Four closed walls share a flush pier, a widened cross fails validation and four open sides retain a full column."}
topic_plan: "self"
fast_check: "tests.test_lab_town tests.test_house_lab"
deep_check: "house_lab_town_smoke"
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778"]
stage: "in-progress"
branch: "feat/kit-fornost-wear-1221"
worktree: "mume3d-fornost-tharbad"
stage_note: "User resumed dwarven kit. Closed timber crosses follow family projection as at tees, keeping the 1.3 half-width. Free columns retain their section and style. Prototype only."
assignment: {"session": "01a290a3-bbc2-75e1-8f13-df40e1108778", "name": "01a290a3-bbc2-75e1-8f13-df40e1108778", "machine": "archalpha", "worktree": "mume3d-fornost-tharbad", "branch": "feat/kit-fornost-wear-1221", "started": "2026-12-21T08:19:34Z"}
track: "House kit track"
---

# FIX.1234 — House lab: a four-way wall joint in a dwarven hall gets a column, not a flush pier
## Goal and scope

Request: the user, 2026-12-17: "In dwarven halls the grey joint elements are quite bulky - bigger then the walls". Slice 17 of FEAT.633 (feat/lab-joints-1217 @ 1d0882701b) fixed corners, inside corners and tees; its review (storage/reviews/claude/feat-lab-joints-1217-1d0882701b.md) found this left.
Outcome: the post at a wall joint is sized by whether closed walls meet there, not by the vertex kind: a cross where four closed walls meet gets a pier as thick as its walls (plus the family's projection); only a cross between open sides stays a free column. joint_faults checks cross joints too. Timber crosses (h15, pony-town post_cross, 2.6 across a 1.0 wall) need their own decision, recorded here before the change.
Depends on: FEAT.633 slice 17 landed (land-labjoints).
Constraints: ADR 0212 (one owner per fact); tests guard rules, not map state.

Fact and owner: lab.joint_size (tools/house_lab/parts.py Measures, checks.joint_faults).

## Acceptance

- A dwarven fixture with four rooms walled from each other shows a flush pier at the four-way joint, no 2.6 column.
- joint_faults reports a cross joint wider than its walls plus the family's proud amount; a mutation test proves it.
- Free columns between open sides keep the column size.

## Validation

tests/test_lab_town.py (joint rule and mutation tests), tests/test_house_lab.py, house_lab_town_smoke.

## Decisions and evidence

Review finding 1: footprint._post_box gives every cross vertex the column size and JOINT_KINDS leaves crosses out, so the facts row lab.joint_size claims more than the code enforces. Not a regression: no lab fixture has a walled dwarven cross today.

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: a fixer in the house lab, after FEAT.633 slice 17 lands.
Blockers / unverified: none

## Note 2026-12-21

Prototype a229fc9cda. Cross post selection now reads actual passage ownership. Open columns, mixed intersections and closed piers covered including a widened pier mutation. 223 town tests, 109 focused lab checks and 1158 town smoke assertions passed. Blue Mountains hall smoke separately passed 129. Pending fresh review and pictures.
