---
id: "FIX.2470"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House Kit New"
track: "House kit"
verification: {"visual": "11520, 11517 and 11507 after a bake show the house and no field wall in front of it", "scenario": "a planned house on a taken lot gives the warning with room, side and reason"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_street_plots tests.test_side_houses_held"
deep_check: "bake of the side pieces step, then a look at 11520, 11517 and 11507"
implementers: ["House Kit New", "b5bb35e7-977c-51c0-8307-92df59a21192"]
stage: "handed-over"
branch: "fix/walls-tharbad-1231@f339fb5d93d2906e2bc006f8aa2d40e05f6c17ed"
worktree: "mume3d-hk-tharbad"
stage_note: "No gate, no bake and no Godot run by order; Python tests, ruff and gdlint only"
assignment: {"session": "b5bb35e7-977c-51c0-8307-92df59a21192", "name": "House Kit New", "machine": "archalpha", "worktree": "mume3d-hk-tharbad", "branch": "fix/walls-tharbad-1231@f339fb5d93d2906e2bc006f8aa2d40e05f6c17ed", "started": "2026-12-31T13:45:35Z"}
---

# FIX.2470 — Tharbad: field walls stand before planned houses, and a planned house can vanish without a word
## Goal and scope

Request: the user, 2026-12-31, House kit track: "So, how do we fix all of this? [...] b) properly assigning walls? c) fixing the 5 cities?"; on closed sides: "some humaine side blocking entrance visually, if ther eis none". This ticket is the city Tharbad.
Outcome: where a planned house stands on a closed side of a Tharbad street, no low field wall is laid in front of it; a planned house whose lot is lost says so in the log.
Not here: the town wall on the planned houses at 11499 east, 11523 west and 11527 east (bake/side_pieces/city_ring.py); the crown of the inn 11532 and 11533 (bake/layout_py/map_buildings.py describe()); the wall owner rule (FIX.2463, FIX.2468).
Depends on: none
Constraints: `held_by` "house" of data/overlays/sides_hand.json (FIX.1632): the side stays closed, only the drawing goes.

Fact and owner: planned houses are data/house_kit/street_plots.json; no row in docs/contracts/facts.json.

## Acceptance

- After a bake, 11520 south, 11517 west and 11507 north carry no low wall piece and stay closed.
- No other side of Tharbad changes and no way is closed.
- A planned house that is not built gives a warning with room, side and reason.
- A test fails when a room or a way takes the lot of a planned house.

## Validation

- tests/test_street_plots.py: the lot, storeys and ways of every planned house, from committed data.
- tests/test_side_houses_held.py: the held sides of block E.
- Visual: after a bake each room shows the house and no field wall in front of it.

Capture rooms: 11520, 11517, 11507

- Open: ground and water of a lot are only known in the game; a game smoke over the ten plots would cover them.

## Decisions and evidence

- Side by side decisions: storage/topics/bree-check-1231/tharbad/DECISIONS.tsv.
- In memory with the bake's own side pass (side_frames.lay): only the three sides changed of 242, no failures.
- The houses are drawn 13.6 m wide on 16 m, so 1.2 m stays free at each end, as at the blocks held before.

## Handoff / resume

Updated: 2026-12-31
Commit: fix/walls-tharbad-1231 @ f339fb5d93d2906e2bc006f8aa2d40e05f6c17ed
Implemented: hand line tharbad-house-fills-block-e, warning in street_plot(), tests/test_street_plots.py
Validation: Python tests, ruff and gdlint; no bake, no Godot run
Next action: gate and bake, then look at the three rooms
Blockers / unverified: the warning and the picture in the game
