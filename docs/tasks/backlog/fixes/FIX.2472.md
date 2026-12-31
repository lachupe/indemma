---
id: "FIX.2472"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "A changed house width in the game turns a check red or reaches the wall owner rule by itself"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_wall_owners"
deep_check: "headless smoke that measures the planned house's width through RoomTown"
---

# FIX.2472 — The width of a planned house has one source for the game and the wall owner rule
## Goal and scope

Request: the lead, 31 December 2026, after the independent review of FIX.2468 (finding 2, <storage>/reviews-1230/review-2468-wall-classes.md).
Outcome: the wall owner rule and the game cannot disagree unnoticed about the width of a house planned in data/house_kit/street_plots.json. Today `LOT_HOUSE` (0.85) and the inset sum in `house_planned()` of bake/side_pieces/wall_owners.py repeat `adjoining_lot()` and `street_plot()` of src/runtime/rooms/room_town.gd; a change in the game code leaves the Python tests green and the report wrong.
Two ways, choose one at pickup:
1. The share stands in data that both sides read, so there is no copy of it (the review's preference). The inset sum still needs a check.
2. One example file (inset, fill, expected width), read by the Python test and by a headless smoke that measures what the game code gives, like the pairs `*_parity_smoke.gd` / `test_*_parity.py`.
Not here: how wide the planned houses are drawn, and which walls stand; both stay as they are.
Depends on: FIX.2468
Constraints: tests do not read source text.

Fact and owner: side.house_wall_owner, bake/side_pieces/wall_owners.py:WallOwners; the drawn width is decided in src/runtime/rooms/room_town.gd

## Acceptance

- Changing the share or the inset sum on one side only turns a check red, or is impossible because both read one value.
- Plots with an inset, with `fill` and with neither are covered: 13.6 m plain, 10.2 m with 2 m inset, 16 m filled.
- The house walls census gives the same classes before and after, and no piece the bake lays changes.

## Validation

tests/test_wall_owners.py, and a headless smoke for the game's side.

## Decisions and evidence

The number feeds a report only, so FIX.2468 may land first (review and lead, 31 December 2026).

## Handoff / resume

Updated: 2026-12-31
Implemented: nothing yet
Next action: choose way 1 or 2 and build it after FIX.2468 has landed
Blockers / unverified: none
