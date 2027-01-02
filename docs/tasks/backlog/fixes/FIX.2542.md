---
id: "FIX.2542"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "bugs-water"
verification: {"visual": "The shore from above at 1714 and 104478 has no square teeth"}
topic_plan: "self"
fast_check: "tests/frame_shore_smoke.gd"
deep_check: "tests/instance_floors_smoke.gd, one view of 1714 from above"
review: {"reviewer": "water-nobake-reviewer", "model": "claude-opus-5-6", "day": "2027-01-02", "sha": "7122af11ca", "verdict": "land", "check": ["frame_shore_smoke"], "source": "independent subagent aac00df5b166413c5, read-only, 2027-01-02", "topic": {}, "recorded_by": "unregistered"}
implementers: ["bugs-water"]
stage: "handed-over"
branch: "fix/water-nobake2-0102@7122af11ca"
worktree: "mume3d-bugs-water-0102"
stage_note: "No bake. Review LAND on 7122af11ca. Landing gate ran on 4043abe6fe, the same files (git diff empty): 28 Python modules and 8 of 9 smokes pass, red only in old_kit_smoke (room 101801, known: MAPEDIT.1857, red in other branches too). handover_check refuses for the missing gate record of 7122af11ca alone; arch is held for bake0102 since 13:05."
assignment: {"session": "bugs-water", "name": "bugs-water", "machine": "archalpha", "worktree": "mume3d-bugs-water-0102", "branch": "fix/water-nobake2-0102@7122af11ca", "started": "2027-01-02T12:14:59Z"}
---

# FIX.2542 — The sea's shore in the Grey Havens is saw-toothed where its bank is over one unit high
## Goal and scope

Outcome: the sea's shore in the Grey Havens runs smoothly wherever its bank is a slope and not a cliff.
Fact and owner: frame.coast lays the land and water; the shore line is drawn by src/runtime/world/frame_shore.gd

## Request and cause 2027-01-02

Capture rooms: 1714, 104478

Request: FIX.2533, "1714/104478: saw-toothed shore edges".
Cause: the land of a place of its own joins two points into a slope when they are at most 2 units apart in height. The shore had a limit of its own, half as large (spacing * 0.5, so 1 unit). In the Grey Havens 110 shore corners have a bank 1.18 over the sea: too high for the shore's limit, low enough for the land's. They kept the square steps of the grid with upright brown faces. Counted in frame_land.bin of the live world; the same limit left corners at Rivendell (52), the Stoor village (26), Valinor (30) and Ost-in-Edhil (15), of which the ones over 2 units are cliffs and stay.
Fix: one limit, FrameLand.slope_most(), for the land and the shore.

## Acceptance

- The shore seen from above at 1714 and at 104478 has no square teeth.
- A bank higher than the land would slope to keeps its upright face.

## Validation

frame_shore_smoke.gd; one view from above of 1714.

## Independent review 2027-01-02 · 7122af11ca · water-nobake-reviewer

- reviewer: water-nobake-reviewer
- model: claude-opus-5-6
- day: 2027-01-02
- sha: 7122af11ca
- verdict: land
- check: frame_shore_smoke
- source: independent subagent aac00df5b166413c5, read-only, 2027-01-02
- recorded_by: unregistered
