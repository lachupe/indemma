---
id: "FIX.2548"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "bugs-water"
verification: {"visual": "no square grid of foam at 7996 from above"}
worker_size: "small"
topic_plan: "self"
fast_check: "tests/test_water_sheet_look.py"
deep_check: "one view of 7996 from above and one from the bank"
review: {"reviewer": "water-nobake-reviewer", "model": "claude-opus-5-6", "day": "2027-01-02", "sha": "7122af11ca", "verdict": "land", "check": ["test_water_sheet_look.py"], "source": "independent subagent aac00df5b166413c5, read-only, 2027-01-02", "topic": {}, "recorded_by": "unregistered"}
implementers: ["bugs-water"]
stage: "handed-over"
branch: "fix/water-nobake2-0102@7122af11ca"
worktree: "mume3d-bugs-water-0102"
stage_note: "No bake. Review LAND on 7122af11ca. Landing gate ran on 4043abe6fe, the same files (git diff empty): 28 Python modules and 8 of 9 smokes pass, red only in old_kit_smoke (room 101801, known: MAPEDIT.1857, red in other branches too). handover_check refuses for the missing gate record of 7122af11ca alone; arch is held for bake0102 since 13:05."
assignment: {"session": "bugs-water", "name": "bugs-water", "machine": "archalpha", "worktree": "mume3d-bugs-water-0102", "branch": "fix/water-nobake2-0102@7122af11ca", "started": "2027-01-02T12:15:03Z"}
---

# FIX.2548 — White water west of the bridge at 7996 is a lattice of hard white bars
## Goal and scope

Outcome: the rapids read as broken water from above, not as a lattice.
Fact and owner: src/runtime/world/shaders/water_surface_body.gdshaderinc

## Evidence 2027-01-02

Capture rooms: 7996

Request: FIX.2533, "7996: white blocks of foam".
Seen from above west of the bridge. In the shader two stretched noises lie at right angles to each other, `lines` along the current and `ridge` across it, each cut to white with a narrow smoothstep and joined with max(). Where both are white the result is a grid of bars. The breaking crests were asked for in MAPEDIT.1567, so they must stay.

## Acceptance

- From above the rapids show crests across the current and no square grid.
- The view from the bank keeps its breaking crests.

## Validation

One view from above and one from the bank, before and after.

## Independent review 2027-01-02 · 7122af11ca · water-nobake-reviewer

- reviewer: water-nobake-reviewer
- model: claude-opus-5-6
- day: 2027-01-02
- sha: 7122af11ca
- verdict: land
- check: test_water_sheet_look.py
- source: independent subagent aac00df5b166413c5, read-only, 2027-01-02
- recorded_by: unregistered
