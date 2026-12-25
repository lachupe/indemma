---
id: "FIX.1589"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Pictures of 96472 and 37879 after a bake show level floors, a straight ramp in the lower room and no slit under the walls"}
topic_plan: "self"
fast_check: "tests/test_built_floor.py"
deep_check: "built_floor_smoke, terrain_smoke, drawn_height_smoke, native_bands_smoke"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
landed: "5f9e243109de 2026-12-24"
track: "House kit track"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1589 — Built floors bend like rubber: a hall's or paved road's tiled floor swings up and down in waves between rooms of different height (Moria 96472)
## Goal and scope

Request: the user's words and the pictures below.
Outcome: a built floor is level over its room; the lower room of a pair carries the height in a straight ramp before the way; a wall's foot stands on the floor drawn under it. Natural ground keeps its soft shape. Not here: treads in the opening (FIX.1590), the gates' height (FIX.1566).
Constraints: ADR 0499 (an exit is walkable), ADR 0190 (one hall, one floor).

Fact and owner: new: floor.built, bake/layout_py/built_floor.py:built

Capture rooms: 96472, 37879

## Acceptance

- A built room's floor stands at its own height up to the foot of its walls, whatever its neighbours' and corners' heights.
- The lower built room rises in a straight ramp of at most 5 units before a joined way.
- Two rooms give one height at each point of the line they share, one of them built or both.
- Land, streets under the sky and natural caves keep their curve among themselves.

## Validation

tests/test_built_floor.py, built_floor_smoke, terrain_smoke, drawn_height_smoke, native_bands_smoke. Pictures of the capture rooms after a bake.

## Decisions and evidence

Cause, rule, counts and the chosen steepness: storage/topics/feat-633/review-43/claude-1221/fix-1585-1589.md. The steepness (1 in 2 to a gap of 2.5, at most 5 units long) is the worker's choice; no ADR states one.

## Handoff / resume

Next action: bake, then pictures of the capture rooms.

## The user's words 2026-12-23

On <storage>/topics/feat-633/review-43/claude-1221/pictures-bake2/third/gate96472-top.png: "the \"roads\" and \"halls\" should not twist like this, as this sinus wave like \"road\" with rubber tiles". Outcome: a built floor (hall, paved road indoors, made of slabs or tiles) is flat over its room; the height between two rooms is taken by a straight stair or a straight ramp with clear edges at the side, never by a curve over the whole room. Natural ground (caves, land, trails) keeps its soft shape. FIX.1585 (the slit under the walls) is the same floor seen at the wall.

## Note 2026-12-24

The user, 2026-12-24: all Moria tickets belong to the House kit session.

## Parked 2026-12-24

Parked (status unchanged, in verification). On main and in the bake of 24 Dec; after-bake-1224/m96472-play.png shows 96472 flat. Missing: the wall's foot at 96472 north from inside, a gentle ramp (34387 west or 37883 east), an independent review. FIX.1585 is the same cure and closes with it. Stage 1a. Head ticket: FEAT.451 (hand-over for a fresh agent; plan and readings in the knowledge repo, readings/moria-hall-or-cavern-2026-12-24/plan/).

## Closing review 2026-12-25

Held (narrow). Same gap as FIX.1585: the straight ramp in a real lower room is not shown. One proof closes both: a floor-level side view along the ramp in 34387 west or 37883 east, or the calculated height from the nb1224c layout.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
