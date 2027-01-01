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
branch: "fix/walls-tharbad-1231@eac84605a5"
worktree: "mume3d-hk-tharbad"
stage_note: "Review points 1-6 done; Python tests and ruff only, no gate, no bake, no Godot run by order"
assignment: {"session": "b5bb35e7-977c-51c0-8307-92df59a21192", "name": "House Kit New", "machine": "archalpha", "worktree": "mume3d-hk-tharbad", "branch": "fix/walls-tharbad-1231@eac84605a5", "started": "2026-12-31T15:15:02Z"}
---

# FIX.2470 — Tharbad: field walls stand before planned houses, and a planned house can vanish without a word
## Goal and scope

Request: the user, 2026-12-31, House kit track: "So, how do we fix all of this? [...] b) properly assigning walls? c) fixing the 5 cities?"; on closed sides: "some humaine side blocking entrance visually, if ther eis none". This ticket is the city Tharbad.
Outcome: where a planned house stands on a closed side of a Tharbad street, no low field wall is laid in front of it; a planned house whose lot is lost says so in the log. The town wall runs behind the planned houses at 11499 east, 11523 west and 11527 east.
Not here: the crown of the inn 11532 and 11533 (bake/layout_py/map_buildings.py describe()); the wall owner rule (FIX.2463, FIX.2468).
Depends on: none
Constraints: `held_by` "house" of data/overlays/sides_hand.json (FIX.1632): the side stays closed, only the drawing goes.

Fact and owner: planned houses are data/house_kit/street_plots.json; no row in docs/contracts/facts.json.

## Acceptance

- After a bake, 11520 south, 11517 west and 11507 north carry no low wall piece and stay closed.
- The town wall runs behind the planned houses at 11499 east, 11523 west and 11527 east, and has no new gap.
- Besides these, only the neighbour pieces named under Decisions change, and no way is closed.
- A planned house that is not built gives a warning with room, side and reason.
- A test fails when a room or a way takes the lot of a planned house.

## Validation

- tests/test_street_plots.py: the lot, storeys and ways of every planned house, from committed data.
- tests/test_side_houses_held.py: the held sides of block E.
- Visual: after a bake each room shows the house and no field wall in front of it.

- tests/test_city_ring.py: one case per planned house on the ring, and the shift applied once.

Capture rooms: 11520, 11517, 11507, 11499, 11523, 11527

- Open: ground and water of a lot are only known in the game; a game smoke over the ten plots would cover them.

## Decisions and evidence

- Side by side decisions: storage/topics/bree-check-1231/tharbad/DECISIONS.tsv.
- In memory with the bake's own side pass (side_frames.lay): only the three sides changed of 242, no failures.
- Town wall, laid in memory before and after for Tharbad, Fornost, the Grey Havens, Bree and Rivendell: changes only in Tharbad. 11499 east moves out one cell in line with its neighbours; 11523 west runs on the north side of the lot; 11527 east keeps place and pieces, the double shift there was latent.
- Followers: 11522 north gets its own house wall back; the ring pieces of the old notch at 11497 south, 11501 north and 11556 east drop, their house walls stay; 11556 north is spaced anew; 11530 west is 2.2 m shorter beside its gate.
- The quay house of the old ring list at 11527 east drops out; the planned house of data/house_kit/street_plots.json stands alone on the lot.
- The houses are drawn 13.6 m wide on 16 m, so 1.2 m stays free at each end, as at the blocks held before.

## Handoff / resume

Updated: 2026-12-31
Commit: fix/walls-tharbad-1231 @ 0f3dc61816e0b2eb4c796f979138a2bbb6dbfac7
Implemented: hand line tharbad-house-fills-block-e, warning in street_plot(), tests/test_street_plots.py; the ring reads planned houses in bake/side_pieces/city_ring.py
Validation: Python tests, ruff and gdlint; 8 of 820 tests fail in this worktree, which lacks the model files; no bake, no Godot run, test_bake_recipe not run
Next action: gate and bake, then look at the six rooms
Blockers / unverified: the warning and the picture in the game

## After the review 2026-12-31

Branch fix/walls-tharbad-1231 @ eac84605a5. House ends closed at 11506, 11507, 11515 and 11520 (fill); 11507 north asserted; the empty ring_houses table is gone; an edit of street_plots.json lays only the storeys it touches; tests/test_tharbad_ring_baked.py lays the real ring and checks 11499, 11523, 11527 and 11556; 11578 west becomes a house wall by its words. Correction: 11522 north changes from town wall pieces to its own house wall. Not run: gate, bake, Godot (two smoke tests were changed), test_house_drawers_ratchet.

## Note 2027-01-01

2027-01-01: 11578 west (Chapman's Lane) goes back to the low wall it has today (947751aaf6 in integration/shared-bake-0101). No house fits its lot, which the Humble Workshop 11580 stands over, and the old panel would be refused outside the list of old places. A real house wall there needs a new plan, for a later bake. Supersedes '11578 west becomes a house wall by its words'.
