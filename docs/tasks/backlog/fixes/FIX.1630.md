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
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
stage: "in-progress"
branch: "fix/1630-way-end-causes-1224"
worktree: "mume3d-refix-j"
stage_note: "stacked on fix/1208-deck-pair-lean-1223@43b416a112 (way_ends_agree.py is not on main); no Godot, tests or gate allowed"
assignment: {"session": "98eadd96-ad25-5797-8023-ee0843e66119", "name": "Tickets Verification", "machine": "archalpha", "worktree": "mume3d-refix-j", "branch": "fix/1630-way-end-causes-1224", "started": "2026-12-24T18:22:13Z"}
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

