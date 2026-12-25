---
id: "FIX.1401"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Every nested space both layouts hold has the same frame, scale and centre in the layout the ways and sides were decided on and in the drawn one; the garden mume:13286071 stands at [178, -69, 0] in every step"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_layout_layers tests.test_layout_seat tests.test_layout_as_drawn"
deep_check: "After the bake: checks/spaces_two_places2.py prints 0 differing spaces and the release check layout_pieces 0; pictures of the eleven places"
implementers: ["2745cdd2-aab8-5221-8987-7075e448bfa1", "Bake"]
landed: "c431bd3cc362 2026-12-22"
landed_work: "c431bd3cc362"
review: {"reviewer": "a fresh review agent (REVIEW-1401)", "day": "2026-12-22", "sha": "c431bd3cc3", "verdict": "land", "check": ["test_layout_layers.py", "test_layout_seat.py", "test_layout_as_drawn.py", "test_specs_apply.py", "test_bake_recipe.py"], "remaining": "after the bake: spaces_two_places2.py prints 0, and the eleven places are looked at in the game", "source": "<storage>/bake-review-1221/checks/review/REVIEW-1401.md", "topic": {}, "recorded_by": "2745cdd2-aab8-5221-8987-7075e448bfa1", "landed": "c431bd3cc362 2026-12-22"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1401 — Eleven nested spaces stand in the game where the bake did not decide their ways: step 8 lays the map out by other rules than 8s
## Goal and scope

Request: the user, 2026-12-21, on the study of every bake step: "Code spaghetti and rewrites, bugs - what do we have to fix?"
Outcome: one place for each nested space. Today the ways and sides are decided for one spot (3l, 6e, 6w, 8s) and the game draws the space at another
(step 8). Eleven of the 1,430 spaces both layouts hold differ:

| Space | 8s (ways, sides) | 8 (the game) |
|---|---|---|
| damp-ledge | scale 0.25 | scale 1.0 |
| a-hobbit-hole | scale 0.25, cell [176, -69, -1] | scale 0.5, cell [178, -69, 0] |
| muddy-entrance | portal, scale 0.67 | miniature, scale 1.0 |
| the-cellar | miniature, scale 1.0 | portal, scale 0.67 |
| rocky-cavern-2 | centre [3377.2, 1711.7] | centre [3370.4, 1707.5] |
| escape-passage-2 | centre [6752.9, 848.8] | centre [6746.4, 843.5] |
| the-lorien-surroundings-2 | centre [6815.3, 2799.0] | centre [6810.4, 2795.5] |
| a-precarious-ledge, a-space-in-the-ancient-broken-road-1, deep-beneath-the-earth | 1.4 to 2.5 units beside it | |
| glacier-ice-cave | moves with its parent | |

Causes, from the code:
1. `PlacedWays.records()` (`bake/ways/placed_ways.py`) writes no record for a front room without that exit (`if direction not in exits: continue`).
   3l to 8s ask the rules and seat the space over its way; step 8 reads the records alone, finds none and seats it at the default spot
   (`bake/layout_py/storeys.py`, `"outside" in ways and bool(ways["outside"])`). Seven one-way spaces, and three more follow them.
2. Only step 8 merges the editor's layer `data/world_overlay.json` (`bake/layout_py/found_tool.py game_layers()`): a-hobbit-hole, and room 119480.
3. The check that should see it skips every room inside a nested space (`bake/tools/layout_pieces.py differences()`), so step 10 reports 0 differences.

Depends on: none. Related: BAKE.119 (one Python layout for 3l, 6w, 8s and 8), which must not carry these differences over.
Constraints: ADR 0266 (the game lays nothing out); the spot 8s decided is the one the ways and sides stand on.

Fact and owner: way.vertical, `bake/ways/placed_ways.py:records`.

## Acceptance

- Every nested space both layouts hold has the same frame, fit, display and centre in `seat.baked_space` and `baked_space`.
- All layout runs of a bake read the same list of layers.
- The release check compares rooms inside nested spaces too and fails on a made-up difference there.
- The eleven spaces are looked at in the game before and after: the way leads into the space, nothing floats or is buried.

## Validation

Fast: a Python test over a small made-up map with a one-way space, laid out by both paths. Deeper: `checks/spaces_two_places2.py` in
`<storage>/bake-review-1221/` prints the differing spaces of the store and must print 0 after the bake. Pictures of the eleven places.

## Decisions and evidence

Measured on the store of 2026-12-21 (after rt030) with `checks/spaces_two_places2.py`; found independently by two readers (`steps/3l.md`, `steps/8.md`).
What a player sees at the eleven places has not been looked at.

Two ways to bring cause 1 to one place, both open:
- **Bake follows the release** (tried, `steps/3l.md` part 12): two lines in `bake/layout_rooms/seat_vertical.py`, `vertical_ways()` answers nothing where the
  front room has no such exit. On a layout of 1,451 rooms with three of these spaces exactly the three changed, and they came out as in the release. Nothing
  drawn moves for the nine spaces of cause 1; their ways, sides and doors come to the released places.
- **Release follows the bake**: a record also for the one-way space. The spaces move in the game, six by 3 to 11 units (a cell is 16), and three change
  scale or kind (damp-ledge, the-cellar, muddy-entrance).
Of 396 spaces entered up or down exactly seven lack the exit in their front room, and exactly these seven lose their seat; the-cellar and muddy-entrance follow
from the-lorien-surroundings-2, which takes a cell the cellar needs.
Cause 2, a-hobbit-hole: room 119480 is the user's own edit in the editor. Ask before it moves to a layer all layouts read.

## Handoff / resume

Updated: 2026-12-21 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: none
Next action: refine, then fix; a fresh reviewer checks the record first (ADR 0371)
Blockers / unverified: see the evidence

## The user's word 2026-12-22, and both open calls decided

The user, told that the hobbit hole's garden stands two cells beside the place its ways were decided for: "So, i moved it in the layour editor? WHy isn't this move applied where all other moves are?? This should have been the case right after! This is the idea!" The move is rooms mume:13286071 (A Pretty Garden) in data/world_overlay.json, there since 2026-09-26 (47ae04118b), made in the game's old editor. Every other hand move stands in data/overlays/layout_hand.json, which all layout runs read; the browser layout editor (FEAT.562) exports there too. ADR 0010 already says the edited file is last, for every reader. Decided (Bake session, from the user's words): one function gives every layout run of a bake (3l, 6e, 6w, 8s, 8 and its search and check runs) the same list, the edited file last; the second list is deleted; the file's room and space lines are inputs of those steps line by line like any other layer's, so a saved move counts everywhere in the next bake. Decided for cause 1: the ways follow the place the release draws (steps/3l.md part 12), so nothing drawn moves for the one-way spaces. The release check's exception for nested spaces goes in the same branch (agreed with the Tests session).

## Correction 2026-12-22

The note before says the edited file's lines become inputs line by line. Not needed: ADR 0460 keeps data/world_overlay.json a table of the layout rows, so a step that opens it holds its sum and wakes when it changes. The rest of the note stands. In work on fix/1401-one-layer-list-1222 (a subsession of Bake).

## One hand file 2026-12-22

Replaces the plan of the two notes before (the edited file last, for every reader; it stays a table). Decided by the Bake session after checking who reads and writes the file, ADR 0529: one hand file. The layout editor that wrote data/world_overlay.json was retired on 2026-11-27 (FEAT.364), nothing in the game can write the file since ADR 0183, and 15 of its 16 rooms stand in data/overlays/layout_hand.json already. Only two things stand nowhere else: the garden mume:13286071 at [178, -69, 0] and two tree sizes of a terrain. So the garden goes to the hand layer through a spec (tools/place_by_hand/), the tree sizes to data/overlays/regions.json, and no step of the bake names or opens the old file. Rejected, although built and proven on the branch: reading the old file last in every step. Its lines would win over later map edits of the same rooms, and the first new line in it would stop the bake, because found.json is made without it. Stays from the first build: a front room without that exit has no way there (cause 1), and the check compares rooms inside nested spaces (cause 3). The old file itself is not emptied; that needs the user's word. With the next branch that redraws the far view anyway, its name goes from overlay_schema.gd too.

## Independent review 2026-12-22 · c431bd3cc3 · a fresh review agent (REVIEW-1401)

- reviewer: a fresh review agent (REVIEW-1401)
- day: 2026-12-22
- sha: c431bd3cc3
- verdict: land
- check: test_layout_layers.py, test_layout_seat.py, test_layout_as_drawn.py, test_specs_apply.py, test_bake_recipe.py
- remaining: after the bake: spaces_two_places2.py prints 0, and the eleven places are looked at in the game
- source: <storage>/bake-review-1221/checks/review/REVIEW-1401.md
- recorded_by: 2745cdd2-aab8-5221-8987-7075e448bfa1

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
