---
id: "FIX.1235"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "House kit worker"
verification: {"test": "test_house_lab, test_lab_town, test_lab_far pass with no WALL_DEPTH alias and a custom-wall-depth family fixture"}
topic_plan: "self"
fast_check: "pytest tests/test_house_lab.py tests/test_lab_town.py tests/test_lab_far.py"
deep_check: "tests/run_all.sh house_lab_town_smoke"
review: {"reviewer": "indemma-reviewer", "model": "Gemini Neon (Medium)", "day": "2026-12-23", "sha": "5acb94f2a5", "verdict": "land", "check": ["test_house_lab.py", "test_lab_town.py", "test_lab_far.py"], "source": "subagent review 1f0832e3-086c-4bdd-87b3-becf07000087", "topic": {}, "recorded_by": "unregistered"}
requests: []
dropped_requests: ["FEAT.633"]
implementers: ["House kit worker"]
stage: "handed-over"
branch: "fix/1235-wall-depth-1223@5acb94f2a5"
worktree: "mume3d-fix1235"
stage_note: "ready for coordinator; no bake needed"
assignment: {"session": "House kit worker", "name": "House kit worker", "machine": "archalpha", "worktree": "mume3d-fix1235", "branch": "fix/1235-wall-depth-1223@5acb94f2a5", "started": "2026-12-23T00:10:45Z"}
---

# FIX.1235 — House lab: a kit's wall depth and post projection kept in two places
## Goal and scope

Request: follow-up of the user's 2026-12-17 "In dwarven halls the grey joint elements are quite bulky - bigger then the walls". Slice 17 of FEAT.633 (feat/lab-joints-1217 @ 1d0882701b) fixed corners, inside corners and tees; its review (storage/reviews/claude/feat-lab-joints-1217-1d0882701b.md) found this left.
Outcome: one source for each kit family's wall depth and post projection: the geometry reads the family's Measures instead of the module-wide P.WALL_DEPTH alias, and the projection is derived (corner = wall depth + proud) or the other way round, never two stored numbers that must agree. The module-wide aliases are removed for these sizes.
Depends on: FEAT.633 slice 17 landed (land-labjoints).
Constraints: ADR 0212 (one owner per fact); tests guard rules, not map state.

Fact and owner: lab.joint_size (tools/house_lab/parts.py Measures, checks.joint_faults).

## Acceptance

- No reader of wall depth or post size uses a module-wide alias where a family's value applies; a check forbids the old aliases across tools/house_lab.
- A family with a different wall depth (a test fixture) builds walls, posts and joint_faults from that one value.

## Validation

tests/test_lab_town.py, tests/test_house_lab.py, tests/test_lab_far.py, house_lab_town_smoke.

## Decisions and evidence

Review findings 2 and 3: doc inputs carry each family's wall_depth while geometry reads P.WALL_DEPTH, and joint_faults mixes both (_grown from inputs, _band from the shared value); proud is stored beside corner. Equal today because dwarven and castle copy timber.

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: a fixer in the house lab, after FEAT.633 slice 17 lands.
Blockers / unverified: none

## Independent review 2026-12-23 · 5acb94f2a5 · indemma-reviewer

- reviewer: indemma-reviewer
- model: Gemini Neon (Medium)
- day: 2026-12-23
- sha: 5acb94f2a5
- verdict: land
- check: test_house_lab.py, test_lab_town.py, test_lab_far.py
- source: subagent review 1f0832e3-086c-4bdd-87b3-becf07000087
- recorded_by: unregistered

## Request link 2026-12-23

Pure tools/house_lab code cleanup with no camera; FEAT.633 is only quoted as the slice 17 review that filed it (requests none. dropped FEAT.633, which held requests of its own that are not settled there)
