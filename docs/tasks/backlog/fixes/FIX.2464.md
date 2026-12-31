---
id: "FIX.2464"
kind: "fix"
status: "open"
priority: "P1"
track: "Bugfixing"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "way_placement_smoke reports 0 bad linked ends"}
topic_plan: "self"
fast_check: "way_placement_smoke"
deep_check: "quick_gate --landing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "in-progress"
branch: "fix/ways-next-0101"
worktree: "mume3d-bf-1983"
stage_note: "In work since 31 Dec evening, brief in storage/topics/bugfixing-1230/o2-ways"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1983", "branch": "fix/ways-next-0101", "started": "2026-12-31T19:46:24Z"}
---

# FIX.2464 — way_placement_smoke red on main: a linked stair's two ends no longer share one point of the plan
## Goal and scope

Request: Bugfixing track, 2026-12-31: every test red on main gets a cure or a ticket.
Outcome: way_placement_smoke "Linked ends share one point of the plan" passes on main: the way down of 105228 and the way up of 105221 land within COLUMN_SLACK (0.1) of each other in the plan. The check and its slack stay as they are.
Depends on: a session that may edit Rivendell's hand layer (the Bugfixing day brief of 2026-12-31 forbids it to its workers).
Constraints: the two anchors are part of the stair set by MAPEDIT.1595 (user, 2026-12-29); moving one changes what the player sees, so look at it.

Fact and owner: hand placement of ways (data/overlays/layout_hand.json through tools/place_by_hand.py, spec rivendell_mapedit33_step2.json)

## Acceptance

- way_placement_smoke reports 0 bad linked ends on the current world.
- The stair from The High Garden still reads as one flight up to the white span.

## Validation

way_placement_smoke (tier parked: no gate runs it unless it is named), elven_lids_map_smoke, test_rivendell_northern_open.py.

## Decisions and evidence

- Red on plain main 2081f0838b, rented run main-1231-100630-921663: `FAILED CHECK: Linked ends share one point of the plan: 519 checked, 1 bad ["105228 down [-6.0, 0.0] / 105221 up [-5.5, 0.0]"]`. The same line is in every run of the check since 2026-12-29 23:36 (test-newworld-hk-1229-1229-233647-3744123).
- Likely cause, by reading, not proven by a run before and after: commit e972a80287 (2026-12-29 09:53, MAPEDIT.1595) moved 105228 to [396.9375, -5.25, 1.0] with size [0.375, 0.5] and set its way down at [-6.0, 0.0]; 105221 keeps size [1.0, 0.5] with its way up at [-5.5, 0.0]. Anchor offsets are scaled by the room's size (RectIndex.size_basis), so the two offsets no longer meet.
- Cure, proposed: set the two anchors so the column is shared, through the spec, not by hand in layout_hand.json.

## Handoff / resume

Updated: 2026-12-31
Commit: record only
Implemented: nothing
Validation: none
Next action: a session allowed to edit Rivendell's hand layer sets the anchors and runs the three tests
Blockers / unverified: which of the two anchors is off has not been measured in the engine

## Note 2026-12-31

Measured on the 0101 base: the two ends still miss by 2.25 plan units. Not a placing fault: the down end stands on the raised deck and the stair ends at its rim (the case FIX.2340 taught bake/verification/way_rules.meets_landing; way_placement_smoke never got it). No anchor can share the column without running the stair under the deck. Needs a yes: the smoke accepts the same landing meet (recommended), or the stair or span is redrawn. Nothing changed.

## Note 2026-12-31

31 Dec: measured on fix/land-bake-b-1231: the ends miss by 2.25 plan units, and that is the stair as the user wanted it: it rises beside the raised span and ends at its rim. The bake's own verification accepts such a landing since FIX.2340 (bake/verification/way_rules.py meets_landing); way_placement_smoke holds an older copy of the rule without it. Not a fault of the place. Cure: the smoke takes the bake's rule; it changes a check, so it waits for the user's word. Details: storage/topics/bugfixing-1230/o2-ways/findings.md
