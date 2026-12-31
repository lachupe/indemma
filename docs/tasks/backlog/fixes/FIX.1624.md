---
id: "FIX.1624"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"test": "way_rules_smoke and tests/test_bridge_one_owner.py answer a climb beside a side passage as the bake does, one refused and one kept"}
topic_plan: "self"
fast_check: "tests/way_rules_smoke.gd and tests/test_bridge_one_owner.py"
deep_check: "none: only the --rules path without baked way records changes"
track: "Bugfixing"
stage: "in-progress"
branch: "fix/climbs-bake-1231"
worktree: "mume3d-bf-2368"
stage_note: "worker D5, bake after 12-31"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2368", "branch": "fix/climbs-bake-1231", "started": "2026-12-31T08:49:13Z"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "98eadd96-ad25-5797-8023-ee0843e66119", "Bugfixing", "Tickets Verification"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "bc61227e00", "verdict": "land", "check": ["way_rules_smoke"], "source": "<storage>/topics/bugfixing-1230/review-346.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
---

# FIX.1624 — The found tool's own way rules let a climb lean inside a side passage
## Goal and scope

Request: none from the user. Found while FIX.1208 brought the found tool's GDScript way rules in line with the bake, 2026-12-24.
Outcome: WayRules.lean() (`tools/found_gd/ways/way_rules.gd`) refuses a lean-moved spot inside a side passage as `lean()` in `bake/ways/way_lean.py` does since FIX.1355.
Depends on: FIX.1208
Constraints: only the `--rules` path without baked way records is touched; the shipped game reads the records.

## Acceptance

- GDScript and the bake give the same answer for a climb beside a side passage, one refused and one kept.

## Validation

- `way_rules_smoke` and `test_bridge_one_owner.py`: both cases from the parity fixture, written by the bake's own function.

## Decisions and evidence

GDScript has no function that answers "the side passage of room R, direction D": the plan is built inline in WayRules.placed_own(), which itself calls lean(), so asking it from lean() would never end. Missing: a ground plan that can be called alone, the reach of a lift, and the test whether a climb goes through the passage. The plan is in `<storage>/topics/bugfixing-1223/b5-1208-findings.md`, "Side passage plan".
Left out of FIX.1208 by the Bugfixing session, because it rebuilds the placement code for a path the game does not use.

## Code done, unrun (2026-12-24)

Branch fix/1624-refix-1224 @ 499b308eaa, stacked on origin/fix/1208-deck-pair-lean-1223 @ 43b416a112 (reset from origin/main before any commit); lands after FIX.1208. Changed: way_rules.gd has the ground plan as ground_plan(), which placed_own() calls; passage_of(), in_passage(), climbs_through() and lift_reach() mirror the bake; lean() refuses a moved spot in a passage at both places. WayShape.mouth_past() is new. The fixture's 'climbs' section holds one climb refused and one kept (hand-written from the assertions of test_ground_ways.py, not generated), read by test_bridge_one_owner.py and way_rules_smoke. Open: the acceptance is only partly covered. The fixture cases test climbs_through(), not lean()/in_passage() on a room scene; the left-out stub in test_bridge_one_owner.py lean_of() stays. A scene case needs anchors written by running the bake. Unrun: everything - no Godot (not even a parse), no Python tests, no gate. No PLEASE LAND sent.

## Note 2026-12-25

Review 2026-12-25 of 499b308eaa, left out of the bake: HOLD. lean() and in_passage() have no test. Rebase on FIX.1629's branch: both change placed_own() in tools/found_gd/ways/way_rules.gd. Not a bake item. Detail: storage bake-review-1221/checks/review-next-bake-1225.md

## Independent review 2026-12-31 · bc61227e00 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: bc61227e00
- verdict: land
- check: way_rules_smoke
- source: <storage>/topics/bugfixing-1230/review-346.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
