---
id: "BAKE.172"
kind: "bake"
status: "needs-verification"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "a room no window solved stops the step by its name"}
topic_plan: "self"
fast_check: "tests/test_solve_regions.py"
deep_check: "next normal bake"
implementers: ["ff77d8ed-d1ad-58d4-92e5-1f90847e2494"]
landed: "2d412c348099 2027-01-02"
review: {"reviewer": "fresh-reviewer-1230", "model": "Claude Opus", "day": "2026-12-30", "sha": "92a259760f", "verdict": "land", "check": ["test_solve_regions.py"], "source": "<storage>/bake-improve-1230/review/VERDICT-KEPT.md", "topic": {}, "recorded_by": "ff77d8ed-d1ad-58d4-92e5-1f90847e2494", "landed": "2d412c348099 2027-01-02"}
stage: "live"
stage_note: "Missing to close: a review of what landed (43 commit(s) with changes after the judged 92a259760f) \u00b7 planned: scenario \u00b7 a room no window solved stops the step by its name"
---

# BAKE.172 — A house room moved with its front into another block gets no height, silently: it must stop the bake by name
## Goal and scope

Request: the Bake session, 2026-12-22, board message 0eacb1a03ef6, on the reading of the night merge 2586ee1724: "Please file (4) yourself as a BAKE ticket: outcome is that such a room stops the bake by name instead of having no height silently."
Outcome: a room that no height window solved stops step 5 by its name.
Depends on: none. BAKE.156 changes the same functions and keeps the fault; whoever lands second takes the other in.
Constraints: rule 1.8 of `docs/contracts/bake-rules.md` (never an empty result in the place of a missing one). No height of today's map changes.

Fact and owner: none changes.

## Acceptance

- A room of the solve whose own block's window never solved it stops the step, and the message names the room and the block.
- Today's map passes with every height as it is.

## Validation

Fast: `tests/test_solve_regions.py`, a made-up house whose front moved past the halo into another block. Deeper: the next normal bake.

## Decisions and evidence

By reading at 2586ee1724, never seen happening.

- `bake/land/solve_regions.py` cuts the windows (blocks of 128 cells, halo 64) by the rooms' places BEFORE `house_solve.held()` moves the rooms of a marked house with their front (`follow_front()`, new in the 13:00 package).
- `_per_room()` afterwards takes each room from the block of its place AFTER the move. If that block's window did not hold the old place, no payload of the owner has the room, the others are passed over, and the room is missing from the heights without a word.
- It needs a front moved by more than the halo of 64 cells across a block's border. On 2026-12-22: 101 marked houses, 4 with a moved front, at most 27 cells, all in their block. So nothing is wrong today.

## Handoff / resume

Updated: 2026-12-22 (Europe/Berlin)
Commit: none
Implemented: nothing
Validation: none
Next action: a small worker after BAKE.156 has landed
Blockers / unverified: none

## Independent review 2026-12-30 · 92a259760f · fresh-reviewer-1230

- reviewer: fresh-reviewer-1230
- model: Claude Opus
- day: 2026-12-30
- sha: 92a259760f
- verdict: land
- check: test_solve_regions.py
- source: <storage>/bake-improve-1230/review/VERDICT-KEPT.md
- recorded_by: ff77d8ed-d1ad-58d4-92e5-1f90847e2494
