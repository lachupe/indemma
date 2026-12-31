---
id: "MAPEDIT.1847"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "House Kit Grey Havens"
requests: ["FIX.2471"]
verification: {"visual": "Behind each of the six street fronts stands a whole house, and the front is its own wall"}
topic_plan: "self"
fast_check: "python -m unittest tests.test_street_rows"
deep_check: "street_row_smoke and street level after scheduled bake"
implementers: ["01a2ba48-15a0-7892-b09f-ea0ded9eaa7f", "House Kit Grey Havens"]
stage: "in-progress"
branch: "feat/havens-four-plots-0101"
worktree: "mume3d-havens-four-0101"
assignment: {"session": "01a2ba48-15a0-7892-b09f-ea0ded9eaa7f", "name": "House Kit Grey Havens", "machine": "archalpha", "worktree": "mume3d-havens-four-0101", "branch": "feat/havens-four-plots-0101", "started": "2026-12-31T22:41:33Z"}
---

# MAPEDIT.1847 — Grey Havens: planned houses behind six street fronts that stand without one

## Request

Request: the town check of the Grey Havens, 2026-12-31, under the user's rule that a wall belongs to a house or is a fence, palisade or city wall. The words of six sides name houses, but no room or planned house stands behind the front. FIX.2471 left them out: "Not in it: planned houses behind the street fronts".
Rooms / stable keys: 1616 west and 1637 west (Small Cobblestone Street), 1642 north (Valinor Street), 1669 south (Osse's Well), 1680 west (Central Street), 1685 east (Crab Lane).
Expected result: each front belongs to a house planned behind it, or, where no house fits, the side becomes a fence, railing or garden wall.

## Acceptance

- 1637 west: "to the west you see a white building with large pillars of stone standing beside the entrance".
- 1616 west: "off to the west is a dense collection of homes almost like a miniature village inside harlond".
- 1642 north: "the old, ornamented buildings are well-maintained".
- 1669 south: "a narrow square surrounded by old buildings, a multitude of shops, restaurants, bars, ateliers".
- 1680 west: "the street continues north and south, running between buildings of all shapes and sizes".
- 1685 east: "the surrounding houses are old, some plain, some ornamented".
- No planned house covers a room, a way or another house; a side whose ground is too small gets a fence, railing or garden wall and is named here.
- The six entries that name this ticket leave `kept` and `kept_past_house` in `tests/house_walls_ratchet.json`.

## Validation

`python3 -m unittest tests.test_wall_owners tests.test_havens_closed_sides_1231`
Capture rooms: 1616 1637 1642 1669 1680 1685

## Edit and acceptance

Fact and owner: planned houses are rows of `data/house_kit/street_plots.json`, which serves Tharbad only today; the Grey Havens need the same with elven house models.
Dependencies / unresolved choices: FIX.2472 (one source for the width of a planned house); the design of the houses.

## Result and handoff

Status / next action / blockers: not begun. First measure the free ground behind each front.

## Note 2026-12-31

Codex architectural decision 31 Dec under “Take over more style designing please. Do some design, architecture and well, building blocks design instead of opus please”. Four candidate residual footprints for six frontages, no overlapping room rectangles on storeys -1 to +2. All six sides have ways. Protect all exits. See indemma-knowledge study/havens-four-plots-1231 @ e4e83e3 studies/grey-havens-2026-12-28/four-plots/ for plot plan, frontage design and execution.md. Plot B first, assigned on board 6794d04d6e6e. Ground, proxy geometry and roof fit subject to verification.
