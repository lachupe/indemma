---
id: "FIX.1133"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "mume-9f"
stage: "in-progress"
branch: "fix/1133-props-shown-one-rule-1224"
worktree: "mume3d-bf-1133"
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "mume-9f", "machine": "archalpha", "worktree": "mume3d-bf-1133", "branch": "fix/1133-props-shown-one-rule-1224", "started": "2026-12-24T00:12:02Z"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "Sonnet worker of the Bugfixing session", "mume-9f"]
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-24", "sha": "7a798eea9c5d", "verdict": "land", "check": ["test_overlay_inheritance.py"], "source": "<storage>/topics/bugfixing-1223/review-1133.md; the one line the review asked for (bake/folders.json) is added and test_bake_folders is green", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
---

# FIX.1133 — One owner of which props a room shows: overlay_reads.collect_items and room_facts world.items_of repeat the selection
## Goal and scope

Which props a room shows (an addition replaces its kind, list numbering, fingerprints, removal, suppression) is decided twice: `bake/layout_py/overlay_reads.py` (collect_items, for paths and bridges) and `bake/room_rules/room_facts/world.py` (items_of, for the room rules; it ignores by_place). Keep one rule, with an explicit doorway callback where a caller needs one.

Fact and owner: new: room.props_shown (MapOverlay._shown_items)

## Acceptance

- One function decides the shown props; overlay_reads and World both call it.
- 3l's pieces and front_stairs.json do not move (produce vs the Godot reference: 0 differences).

## Validation

tests/test_overlay_inheritance.py, tests/test_room_facts.py, a rule test of the shared selection; tools/quick_gate.sh.

## Decisions and evidence

Found by the Codex review of feat/layout-3l-ready (FEAT.599, 2026-12-13); out of that fix's scope.

## Handoff / resume

Updated: 2026-12-13 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: extract the one rule and point both callers at it
Blockers / unverified: none

## Independent review 2026-12-24 · 7a798eea9c5d · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-24
- sha: 7a798eea9c5d
- verdict: land
- check: test_overlay_inheritance.py
- source: <storage>/topics/bugfixing-1223/review-1133.md; the one line the review asked for (bake/folders.json) is added and test_bake_folders is green
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
