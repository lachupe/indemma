---
id: "FIX.1630"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Tickets Verification"
verification: {"test": "way_ends_agree.py names the shell seat and floor rise differences and leaves the rest failing"}
topic_plan: "self"
fast_check: "test_way_ends_agree.py"
deep_check: "way_ends_dump.gd both ways, then way_ends_agree.py"
stage: "in-progress"
branch: "fix/1630-way-end-causes-1224"
worktree: "mume3d-refix-j"
stage_note: "stacked on fix/1208-deck-pair-lean-1223@43b416a112 (way_ends_agree.py is not on main); no Godot, tests or gate allowed"
assignment: {"session": "98eadd96-ad25-5797-8023-ee0843e66119", "name": "Tickets Verification", "machine": "archalpha", "worktree": "mume3d-refix-j", "branch": "fix/1630-way-end-causes-1224", "started": "2026-12-24T18:22:13Z"}
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
review: {"reviewer": "fresh reviewer 1225", "model": "opus", "day": "2026-12-25", "sha": "50f51c03cb5a", "verdict": "land", "check": ["test_way_ends_agree.py"], "source": "storage/verify-queue/reviews-1225.md", "topic": {}, "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
---

# FIX.1630 — way_ends_agree.py names the bake-only causes (the shell's seat(), floor_rises()) and the 33 ends still unexplained: 29 up ends by reach, 13253/13254/13294 pulled, 93651 plate fit
## Goal and scope

Request: follow-up from the review of FIX.1208, round four: the dump writes `seated_by` of both ends and the spot before the seat; the agree tool names the shell seat, and `no_opening` whatever the rules draw; then the up reach, "pulled" and 93651 as real differences of the found tool.
Outcome: tools/way_ends_agree.py names the bake-only causes and keeps the rest failing. Mending those rest in the found tool is not part of this.
Depends on: FIX.1208 (tools/way_ends_agree.py is not on main; the branch is stacked on fix/1208-deck-pair-lean-1223@43b416a112 and lands after it).
Constraints: a difference is excused only where the dump proves it.

Fact and owner: none changed (the tool reads two dumps).

## Acceptance

- A spot or reach difference is named as the shell's only when the spot before the seat, or the shell's floor rise, accounts for it.
- A pulled end, a plate fit without a channel and an unaccounted reach are named and the tool still exits 1.

## Validation

tests/test_way_ends_agree.py. Deeper: tools/way_ends_dump.gd both ways, then tools/way_ends_agree.py.

## Decisions and evidence

## Handoff / resume

## 2026-12-24 built, unrun

Branch fix/1630-way-end-causes-1224@50f51c03cb, stacked on fix/1208-deck-pair-lean-1223@43b416a112: land after it. Cause: the records dump said nothing of the shell's seat, so agree could not tell seat()/floor_rises() from a real difference, and the deathtrap rule asked that the rules draw the end. Changed: way_ends_dump.gd writes bake{seated_by, far_seated_by, shell_rise, unseated_at}; way_ends_agree.py names shell seat, shell floor rise, pulled, plate fit without channel, unaccounted reach. Python check only, on the FIX.1208 dumps at 196057099f with bake{} rebuilt from data/world/ways.json.gz (not a real dump): 1033 ends differ = 339 seat, 600 floor rise, 15 deathtrap, 74 reach (68 up, 6 down), 3 pulled, 1 plate fit (93651), 1 other (60838:down); no fault left. The 33 of the request is 79: 44 shell-seated up ends have a reach their own floor rise does not account for, plus those unshelled; their cause is unproven. Unrun: tests/test_way_ends_agree.py, way_ends_dump.gd (never parsed), gate. No PLEASE LAND.

## Independent review 2026-12-25 · 50f51c03cb5a · fresh reviewer 1225

- reviewer: fresh reviewer 1225
- model: opus
- day: 2026-12-25
- sha: 50f51c03cb5a
- verdict: land
- check: test_way_ends_agree.py
- source: storage/verify-queue/reviews-1225.md
- recorded_by: 927ad807-151c-5fc8-8bcf-b5815dc2ebac
