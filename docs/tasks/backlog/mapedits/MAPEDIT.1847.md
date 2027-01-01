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
review: {"reviewer": "freshplots", "model": "Codex", "day": "2027-01-01", "sha": "ac3acf8531", "verdict": "land", "check": ["test_street_rows.py", "street_row_smoke"], "remaining": "Scheduled bake, staged miniature and wall checks, then street-level views in storage/readings/havens-replace/review-1231/after-bake.txt", "source": "storage/readings/havens-replace/review-1231/second4.md and storage/jobs/havens-four-0101-runtime.log", "topic": {}, "recorded_by": "01a2ba48-15a0-7892-b09f-ea0ded9eaa7f"}
implementers: ["01a2ba48-15a0-7892-b09f-ea0ded9eaa7f", "House Kit Grey Havens"]
stage: "handed-over"
branch: "feat/havens-plots-join-0101@ac3acf8531"
worktree: "mume3d-havens-four-0101"
stage_note: "Pushed and reviewed. Godot street_row_smoke passed 29 checks on ac3acf8531. Targeted Python passed 37. Integration request bfb7a642b174 for joined gate and bake, verify post-bake views. No standalone bake."
assignment: {"session": "01a2ba48-15a0-7892-b09f-ea0ded9eaa7f", "name": "House Kit Grey Havens", "machine": "archalpha", "worktree": "mume3d-havens-four-0101", "branch": "feat/havens-plots-join-0101@ac3acf8531", "started": "2027-01-01T00:03:08Z"}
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

## Note 2026-12-31

Delivery feat/havens-plots-clean-0101 @ cb0ed92228 on 9b57bb71c9. Four plots and eight owned faces including two long sides. Buildings stay inside their footprints. At the narrow Valinor return I chose a single pointed light because the inner wall measures 1.44 m. The well shutter is recessed and the two 8 m sections meet at a tile line. No new door or changed way. Evidence storage/readings/havens-replace/review-1231/plate.png, compared, second4.md. A+B+C+D and Forlond board tests pass. Same 12 unrelated wall census discrepancies as the base on 0.6.3 data. Godot queued. Post-bake verify 1616, 1637, 1642, 1669, 1670, 1680, 1685, 1688. Look at back corner posts and stair clearance.

## Independent review 2027-01-01 · ac3acf8531 · freshplots

- reviewer: freshplots
- model: Codex
- day: 2027-01-01
- sha: ac3acf8531
- verdict: land
- check: test_street_rows.py, street_row_smoke
- remaining: Scheduled bake, staged miniature and wall checks, then street-level views in storage/readings/havens-replace/review-1231/after-bake.txt
- source: storage/readings/havens-replace/review-1231/second4.md and storage/jobs/havens-four-0101-runtime.log
- recorded_by: 01a2ba48-15a0-7892-b09f-ea0ded9eaa7f

## Note 2027-01-01

Verified merge 254144e30b into integration/shared-bake-no-caverns-0101 on 1 January. This includes ac3acf8531. Main still 7905a77fa8. Before closing, check the matching staged miniature land and wall census, and compare the street-level captures in storage/readings/havens-replace/review-1231/after-bake.txt with storage/topics/havens-1810/landed-7905a77fa8/pics/.
